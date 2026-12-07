import * as T from 'three';
import { roofs, obstacles, relay, uplink, spools, signs, fans, rails } from './course.js';
import { drawingTexture, face, Kit } from './foundry-art.js';

const color = {
  iron: '#29303d',
  graphite: '#353447',
  black: '#191e2a',
  copper: '#996348',
  brass: '#c49a69',
  ivory: '#e5c5a0',
  rust: '#b45130',
  orange: '#ff763d',
  light: '#ffd1a0',
  mint: '#87f7e5',
  oxide: '#416c70',
};
const base = import.meta.env.BASE_URL;
const boxGeo = new T.BoxGeometry(1, 1, 1);
const rodGeo = new T.CylinderGeometry(1, 1, 1, 12);
const panelMat = new T.MeshStandardMaterial({ roughness: 0.79, metalness: 0.22 });
const luminous = new T.MeshBasicMaterial({ toneMapped: false });
const tmp = new T.Object3D(),
  tint = new T.Color();

function maker(scene) {
  const batches = new Map();
  function add(geo, mat, x, y, z, w, h, d, c, rx = 0, ry = 0, rz = 0) {
    const key = geo.uuid + mat.uuid;
    if (!batches.has(key)) batches.set(key, { geo, mat, items: [] });
    tmp.position.set(x, y, z);
    tmp.rotation.set(rx, ry, rz);
    tmp.scale.set(w, h, d);
    tmp.updateMatrix();
    batches.get(key).items.push([tmp.matrix.clone(), c]);
  }
  return {
    box: (x, y, z, w, h, d, c, glow = false, rx = 0, ry = 0, rz = 0) =>
      add(boxGeo, glow ? luminous : panelMat, x, y, z, w, h, d, c, rx, ry, rz),
    rod: (x, y, z, r, len, c, rx = 0, ry = 0, rz = 0, glow = false) =>
      add(rodGeo, glow ? luminous : panelMat, x, y, z, r, len, r, c, rx, ry, rz),
    pipe(a, b, r, c, glow = false) {
      const av = new T.Vector3(...a),
        bv = new T.Vector3(...b),
        mid = av.clone().lerp(bv, 0.5),
        delta = bv.sub(av);
      const rot = new T.Euler().setFromQuaternion(
        new T.Quaternion().setFromUnitVectors(new T.Vector3(0, 1, 0), delta.clone().normalize()),
      );
      add(
        rodGeo,
        glow ? luminous : panelMat,
        mid.x,
        mid.y,
        mid.z,
        r,
        delta.length(),
        r,
        c,
        rot.x,
        rot.y,
        rot.z,
      );
    },
    finish() {
      for (const { geo, mat, items } of batches.values()) {
        const mesh = new T.InstancedMesh(geo, mat, items.length);
        items.forEach(([matrix, c], i) => {
          mesh.setMatrixAt(i, matrix);
          mesh.setColorAt(i, tint.set(c));
        });
        mesh.computeBoundingSphere();
        mesh.castShadow = mat === panelMat;
        mesh.receiveShadow = mat === panelMat;
        scene.add(mesh);
      }
    },
  };
}
function canvasTex(width, height, paint) {
  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  paint(canvas.getContext('2d'), width, height);
  const tex = new T.CanvasTexture(canvas);
  tex.colorSpace = T.SRGBColorSpace;
  tex.anisotropy = 4;
  return tex;
}
let seed = 1771;
function random() {
  seed = (1664525 * seed + 1013904223) >>> 0;
  return seed / 4294967296;
}
function roofMaterial() {
  const tex = canvasTex(512, 512, (ctx, w, h) => {
    ctx.fillStyle = '#65606a';
    ctx.fillRect(0, 0, w, h);
    for (let i = 0; i < 24000; i++) {
      const c = random() > 0.49 ? '230,211,180' : '24,29,45';
      ctx.fillStyle = 'rgba(' + c + ',' + random() * 0.13 + ')';
      ctx.fillRect(random() * w, random() * h, random() * 2 + 0.4, random() * 2.9 + 0.4);
    }
    for (let y = 0; y < 512; y += 128) {
      const stagger = y % 256 ? 116 : 0;
      ctx.fillStyle = '#454450';
      ctx.fillRect(0, y, w, 2.3);
      ctx.fillStyle = '#77717a';
      ctx.fillRect(0, y + 2.5, w, 1);
      for (let x = stagger; x < 512; x += 256) {
        ctx.fillStyle = '#4a4955';
        ctx.fillRect(x, y, 2, 128);
        for (const k of [7, 120]) {
          ctx.fillStyle = '#3c3e48';
          ctx.fillRect(x + 6, y + k, 3, 3);
        }
      }
    }
    for (let i = 0; i < 65; i++) {
      ctx.fillStyle = 'rgba(170,143,145,0.10)';
      ctx.fillRect(random() * 510, random() * 500, 1 + random() * 6, 9 + random() * 38);
    }
  });
  tex.wrapS = tex.wrapT = T.RepeatWrapping;
  const mat = new T.MeshStandardMaterial({
    map: tex,
    color: '#c3c0cc',
    roughness: 0.68,
    metalness: 0.25,
  });
  // Patchy standing water reflects the broadcast signs and the crescent above the avenue.
  // Sample in world space so adjacent modular roof sections share a continuous reflection.
  mat.onBeforeCompile = (shader) => {
    shader.vertexShader = 'varying vec3 roofWorld;\n' + shader.vertexShader;
    shader.vertexShader = shader.vertexShader.replace(
      '#include <worldpos_vertex>',
      '#include <worldpos_vertex>\n roofWorld = (modelMatrix * vec4(transformed,1.)).xyz;',
    );
    shader.fragmentShader = shader.fragmentShader.replace(
      '#include <common>',
      `#include <common>
      varying vec3 roofWorld;
      float rainHash(vec2 v){return fract(sin(dot(v,vec2(17.13,91.71)))*30612.137);}
      float rainNoise(vec2 p) {
        vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
        return mix(mix(rainHash(i),rainHash(i+vec2(1,0)),f.x),mix(rainHash(i+vec2(0,1)),rainHash(i+vec2(1)),f.x),f.y);
      }`,
    );
    shader.fragmentShader = shader.fragmentShader.replace(
      '#include <color_fragment>',
      `#include <color_fragment>
      vec2 grid=roofWorld.xz;
      float pool=smoothstep(.48,.70,rainNoise(grid*vec2(.82,.31))*.68+rainNoise(grid*vec2(1.9,.64))*.32);
      diffuseColor.rgb*=mix(vec3(1.),vec3(.52,.61,.76),pool*.85);`,
    );
    shader.fragmentShader = shader.fragmentShader.replace(
      '#include <roughnessmap_fragment>',
      '#include <roughnessmap_fragment>\n roughnessFactor=mix(roughnessFactor,.21,pool);',
    );
    shader.fragmentShader = shader.fragmentShader.replace(
      '#include <opaque_fragment>',
      `
      vec3 eyeRay=normalize(roofWorld-cameraPosition);
      vec3 reflection=reflect(eyeRay,vec3(0.,1.,0.));
      vec3 sunRay=normalize(vec3(.285,.174,-1.));
      float smear=rainNoise(grid*vec2(.9,13.))*.53+.38;
      float gloss=pow(1.-max(0.,-eyeRay.y),2.5)*pool;
      float sunGlint=exp(-20.*abs(reflection.x-sunRay.x)-7.*abs(reflection.y-sunRay.y));
      float banks=pow(abs(reflection.x),.7)*(1.-smoothstep(.1,.75,0.74-reflection.y));
      outgoingLight+=gloss*smear*(vec3(.085,.11,.15)+sunGlint*vec3(1.12,.40,.13)+banks*vec3(.08,.26,.25));
      #include <opaque_fragment>`,
    );
  };
  return mat;
}
function placard(scene, { x, y, z, w, h, headline, code, accent = '#ff9b63', angle = 0, deck = false }) {
  const texture = canvasTex(768, 256, (c, W, H) => {
    c.fillStyle = '#18222c';
    c.fillRect(0, 0, W, H);
    c.fillStyle = accent;
    c.fillRect(0, 0, 14, H);
    c.fillStyle = '#617174';
    c.fillRect(28, 28, W - 56, 2);
    c.fillRect(28, H - 28, W - 56, 2);
    c.fillStyle = accent;
    c.font = 'bold 27px monospace';
    c.fillText(code, 36, 70);
    c.fillStyle = '#f6dcc0';
    c.font = 'bold 73px sans-serif';
    c.fillText(headline, 32, 165, 694);
    c.fillStyle = accent;
    for (let i = 0; i < 25; i++) if (i % 4 !== 1) c.fillRect(36 + i * 7, 193, 2 + (i % 3), 16);
    c.fillRect(602, 200, 114, 4);
  });
  const m = new T.Mesh(
    new T.PlaneGeometry(w, h),
    new T.MeshBasicMaterial({ map: texture, side: T.DoubleSide, toneMapped: false }),
  );
  m.position.set(x, y, z);
  m.rotation.y = angle;
  if (deck) m.rotation.x = -Math.PI / 2;
  scene.add(m);
}
function wallPoster(scene, kit, x, y, z, w, h, rotation = 0) {
  const loader = new T.TextureLoader();
  const tex = loader.load(base + 'art/relay-poster.png');
  tex.magFilter = T.NearestFilter;
  tex.colorSpace = T.SRGBColorSpace;
  const frame = new T.Group();
  frame.position.set(x, y, z);
  frame.rotation.y = rotation;
  scene.add(frame);
  const bg = new T.Mesh(boxGeo, new T.MeshStandardMaterial({ color: color.copper, roughness: 0.77 }));
  bg.scale.set(w + 0.22, h + 0.22, 0.12);
  frame.add(bg);
  const im = new T.Mesh(
    new T.PlaneGeometry(w, h),
    new T.MeshBasicMaterial({ map: tex, toneMapped: false }),
  );
  im.position.z = 0.068;
  frame.add(im);
  kit.box(x, y + h * 0.5 + 0.15, z, w + 0.32, 0.12, 0.22, color.orange, true, 0, rotation);
}
function fan(kit, x, y, z, scale = 1) {
  kit.box(x, y + 0.38 * scale, z, 2.8 * scale, 0.76 * scale, 2.0 * scale, color.iron);
  kit.rod(x, y + 0.81 * scale, z, 0.88 * scale, 0.16 * scale, color.copper);
  kit.rod(x, y + 0.93 * scale, z, 0.73 * scale, 0.12 * scale, color.black);
  for (let i = 0; i < 7; i++)
    kit.box(
      x,
      y + 1.02 * scale,
      z,
      0.11 * scale,
      0.045 * scale,
      1.34 * scale,
      color.oxide,
      false,
      0,
      (i * Math.PI) / 7,
    );
  kit.rod(x, y + 1.08 * scale, z, 0.17 * scale, 0.09 * scale, color.brass);
}
function pipes(kit, x, y, z, len) {
  for (let i = 0; i < 3; i++) {
    const dx = x + i * 0.24;
    kit.rod(dx, y + 0.15, z, 0.09, len, i === 1 ? color.copper : color.iron, Math.PI / 2);
    for (let k = -len / 2 + 0.3; k < len / 2; k += 2.3)
      kit.rod(dx, y + 0.15, z + k, 0.118, 0.09, color.brass, Math.PI / 2);
  }
}
function rail(kit, x, y, z1, z2) {
  for (let z = z1; z <= z2; z += 3.3) {
    kit.box(x, y + 0.51, z, 0.12, 1.02, 0.14, color.iron);
    kit.box(x, y + 1.04, z, 0.18, 0.065, 0.2, color.brass);
  }
  kit.rod(x, y + 0.94, (z1 + z2) / 2, 0.05, z2 - z1, color.brass, Math.PI / 2);
  kit.rod(x, y + 0.48, (z1 + z2) / 2, 0.027, z2 - z1, color.oxide, Math.PI / 2);
}
function chevron(kit, x, y, z, scale = 1, c = color.orange) {
  for (const dir of [-1, 1])
    kit.box(x + dir * 0.33 * scale, y, z, 0.16 * scale, 0.014, 0.99 * scale, c, true, 0, dir * 0.75);
}
function stationReadout(header, status, footer, ink) {
  const texture = canvasTex(384, 192, (c, w, h) => {
    c.fillStyle = '#0c1c21';
    c.fillRect(0, 0, w, h);
    c.fillStyle = ink;
    c.textBaseline = 'middle';
    c.font = 'bold 25px monospace';
    c.fillText(header, 17, 30, 350);
    c.fillRect(17, 51, 350, 2);
    c.font = 'bold 49px monospace';
    c.fillText(status, 15, 98, 354);
    c.font = 'bold 23px monospace';
    c.fillText(footer, 17, 156, 350);
    c.fillStyle = 'rgba(5, 14, 16, .15)';
    for (let i = 1; i < h; i += 4) c.fillRect(0, i, w, 1);
  });
  return new T.MeshBasicMaterial({ map: texture, toneMapped: false });
}
export function makeStation(point, final) {
  const g = new T.Group(),
    parts = maker(g);
  const z = 0;
  parts.box(0, -0.76, z, 1.24, 1.05, 0.81, color.iron);
  parts.box(0, -0.32, z + 0.13, 1.39, 0.2, 0.94, color.copper);
  parts.box(0, -0.16, z + 0.09, 0.93, 0.12, 0.65, color.black);
  for (const s of [-1, 1]) {
    parts.rod(s * 0.5, 0.36, z, 0.06, 1.48, color.brass);
    parts.rod(s * 0.5, 1.0, z, 0.09, 0.15, color.orange, true);
  }
  parts.box(0, 0.23, z - 0.04, 1.03, 0.65, 0.15, color.oxide);
  parts.finish();
  g.position.set(point.x, point.y, point.z);
  const active = stationReadout(
    'HEIR / 2189 → 2026',
    final ? '02 OPTIC' : '01 HAND',
    'TAP OUTGOING PLATE',
    '#ffc18c',
  );
  const winding = stationReadout('NACRE / COUPLED', 'WIND BACK', 'RETRACT THE DRAWING', '#9fecdb');
  const complete = final
    ? stationReadout('OPTICAL ARRAY VOID', 'LIFT OPEN', 'DESCEND TO THE CORE', '#aebbb5')
    : stationReadout('LEFT HAND VOID', 'ORDER CUT', '2026 / PART WITHDRAWN', '#9fecdb');
  const display = new T.Mesh(new T.PlaneGeometry(0.92, 0.48), active);
  display.name = final ? 'Aerial readout' : 'Relay readout';
  display.position.set(0, 0.24, 0.042);
  g.add(display);
  const ring = new T.Mesh(
    new T.TorusGeometry(0.43, 0.035, 6, 28),
    new T.MeshBasicMaterial({ color: color.mint, toneMapped: false }),
  );
  ring.position.y = 1.24;
  g.add(ring);
  const core = new T.Mesh(
    new T.OctahedronGeometry(final ? 0.28 : 0.21),
    new T.MeshBasicMaterial({ color: '#ffd096', wireframe: true }),
  );
  core.position.y = 1.24;
  g.add(core);
  const paper = face(
    g,
    0,
    1.23,
    0.08,
    0.55,
    0.72,
    drawingTexture(final ? 'eye' : 'hand'),
    [0, -0.08, 0.08],
  );
  paper.name = final ? 'Optic transfer sheet' : 'Hand transfer sheet';
  return { g, ring, core, display, paper, active, winding, complete };
}

export function createArchitecture(scene) {
  const kit = maker(scene),
    topMat = roofMaterial(),
    gate = new T.Group(),
    gateKit = maker(gate);
  const tx = new T.Vector3();
  const span = new T.Group();
  span.name = 'Counterweight span';
  span.position.set(0, 0.76, -73.69);
  const deck = new Kit(span);
  for (const x of [-1.53, 1.53]) {
    deck.box(x, -0.2, -5.7, 0.19, 0.38, 11.45, '#495355');
    deck.box(x, -0.018, -5.69, 0.08, 0.033, 11.42, '#8ed8bd', true);
  }
  for (let i = 0; i < 24; i++) {
    deck.box(0, -0.088, -0.22 - i * 0.48, 3.2, 0.17, 0.45, i % 5 ? '#6d7470' : '#b98759');
    for (const x of [-1.2, 1.2]) deck.box(x, 0.003, -0.22 - i * 0.48, 0.09, 0.015, 0.19, '#dbc395');
  }
  deck.finish();
  scene.add(span);
  function roofPart(p) {
    const w = p.r - p.l,
      d = p.s - p.n,
      cx = (p.l + p.r) / 2,
      cz = (p.n + p.s) / 2,
      h = p.h;
    const geo = new T.PlaneGeometry(w, d).rotateX(-Math.PI / 2),
      uv = geo.attributes.uv;
    for (let i = 0; i < uv.count; i++) uv.setXY(i, (uv.getX(i) * w) / 6, (uv.getY(i) * d) / 6);
    const mesh = new T.Mesh(geo, topMat);
    mesh.position.set(cx, h + 0.005, cz);
    mesh.receiveShadow = true;
    scene.add(mesh);
    if (!p.bridge) {
      kit.box(cx, h - 11.05, cz, w, 22, d, color.graphite);
      for (const y of [-0.2, -1.08, -4.5, -8.1])
        kit.box(
          cx,
          h + y,
          cz,
          w + 0.22,
          y === -0.2 ? 0.26 : 0.16,
          d + 0.2,
          y === -0.2 ? color.copper : color.iron,
        );
      for (let x = p.l + 0.66; x < p.r - 0.2; x += 1.55) {
        for (let y = h - 1.9, k = 0; y > h - 15; y -= 2.35, k++) {
          kit.box(
            x,
            y,
            p.s + 0.01,
            0.66,
            0.72,
            0.075,
            random() > 0.4 ? (random() > 0.68 ? '#d99e6a' : '#777781') : '#3a3548',
            true,
          );
          if (k % 2 === 0) kit.box(x, y - 0.01, p.n - 0.02, 0.38, 0.7, 0.08, '#968986', true);
        }
      }
      for (const side of [p.l - 0.045, p.r + 0.045]) {
        for (let z = p.n + 1; z < p.s - 1; z += 3.25) {
          kit.box(side, h - 4.0, z, 0.18, 7.5, 0.16, color.iron);
          kit.box(side, h - 1.5, z + 0.56, 0.16, 0.55, 0.71, '#7a8c91', true);
        }
      }
    } else {
      kit.box(cx, h - 0.24, cz, w, 0.45, d, color.iron);
      for (let z = p.n + 0.28; z < p.s; z += 0.38)
        kit.box(cx, h + 0.017, z, w - 0.15, 0.025, 0.085, color.oxide);
    }
    if (!p.bridge) {
      for (const x of [p.l + 0.17, p.r - 0.17]) {
        kit.box(x, h + 0.024, cz, 0.13, 0.026, d - 0.24, color.brass);
        for (let z = p.n + 0.85; z < p.s - 0.5; z += 2.55) {
          kit.box(x, h + 0.045, z, 0.16, 0.026, 1.09, '#c27748', true);
          if (z - p.n > 3 && p.s - z > 2)
            kit.box(x + Math.sign(cx - x) * 0.18, h + 0.033, z, 0.052, 0.02, 0.32, color.ivory);
        }
      }
      if (['depot', 'exchange'].includes(p.id)) {
        kit.box(cx, h + 0.028, p.n + 0.22, w - 0.32, 0.028, 0.22, color.orange, true);
        for (let x = p.l + 0.38; x < p.r - 0.25; x += 0.8)
          kit.box(x, h + 0.052, p.n + 0.23, 0.22, 0.02, 0.39, color.iron, false, 0, 0.5);
      }
    }
  }
  roofs.forEach(roofPart);
  rails.forEach((v) => rail(kit, ...v));
  for (const b of obstacles) {
    const x = (b.l + b.r) / 2,
      y = (b.b + b.t) / 2,
      z = (b.n + b.s) / 2,
      w = b.r - b.l,
      h = b.t - b.b,
      d = b.s - b.n;
    if (b.type === 'cover') {
      kit.box(x, y, z, w, h, d, color.iron);
      kit.box(x, b.t + 0.018, z, w + 0.07, 0.095, d + 0.07, color.copper);
      for (let i = b.l + 0.2; i < b.r - 0.1; i += 0.29)
        kit.box(i, y, b.s + 0.045, 0.12, h * 0.62, 0.06, color.oxide);
      kit.box(x, y - 0.25, b.s + 0.075, w * 0.7, 0.07, 0.04, color.orange, true);
      pipes(kit, b.l + 0.45, b.t + 0.025, z, d - 0.16);
    } else if (b.type === 'overhead') {
      for (const q of [-0.31, 0.31]) {
        kit.rod(x, y, z + q, 0.295, w, color.copper, 0, 0, Math.PI / 2);
        for (let i = b.l + 0.22; i < b.r; i += 1.15)
          kit.rod(i, y, z + q, 0.341, 0.16, color.brass, 0, 0, Math.PI / 2);
      }
      placard(scene, {
        x: -0.5,
        y: b.t + 0.28,
        z: b.s + 0.28,
        w: 2.16,
        h: 0.68,
        headline: 'DUCK',
        code: 'MAIN  /  04',
      });
    } else if (b.type === 'vault') {
      kit.box(x, y, z, w, h, d, color.rust);
      kit.box(x, b.t + 0.015, z, w + 0.02, 0.075, d + 0.06, color.brass);
      for (let i = b.l + 0.18; i < b.r - 0.15; i += 0.85)
        kit.box(i, y, b.s + 0.02, 0.16, h * 0.84, 0.05, color.iron, false, 0, 0, -0.48);
      kit.box(x, b.t - 0.09, b.s + 0.05, w, 0.07, 0.055, color.orange, true);
    } else if (b.type === 'wall') {
      kit.box(x, y, z, w, h, d, color.graphite);
      for (let i = b.n + 0.45; i < b.s; i += 1.15) {
        kit.box(b.l - 0.03, y, i, 0.09, h - 0.18, 0.045, color.copper);
        kit.box(b.l - 0.1, b.b + 2.36, i, 0.095, 0.14, 0.76, color.orange, true);
        kit.box(b.l - 0.09, b.b + 4.79, i, 0.095, 0.06, 1.05, color.brass);
      }
      kit.box(b.l - 0.04, 2.26, z, 0.08, 0.17, d - 0.2, color.orange, true);
    } else if (b.type === 'gate') {
      for (const xx of [b.l + 0.28, b.r - 0.28]) kit.box(xx, b.b + 2.0, z, 0.4, 4, 0.61, color.copper);
      kit.box(x, b.b + 4.22, z, w + 0.24, 0.27, 0.42, color.graphite);
      for (let yy = 0.98; yy < 4.85; yy += 0.43) gateKit.box(x, yy, z, w, 0.035, 0.085, '#ff815e', true);
      gateKit.box(x, 2.15, z, w, 0.032, 0.09, '#ffce83', true);
    } else kit.box(x, y, z, w, h, d, color.iron);
  }
  gateKit.finish();
  scene.add(gate);
  for (const [x, y, z] of [
    [0, 0.03, -1],
    [0, 0.03, -10],
    [0.1, 0.31, -22.8],
    [0.1, 0.31, -26.2],
    [0.2, 0.63, -42.5],
    [5.3, 0.63, -69.3],
    [6.55, 0.63, -72.4],
    [2.0, 1.13, -100.8],
    [1.3, 1.13, -104.4],
    [-1.2, 1.38, -133],
    [-1.2, 1.58, -154.6],
  ])
    chevron(kit, x, y, z);
  for (const [x, y, z] of fans) {
    fan(kit, x, y, z, 0.81);
    pipes(kit, x - 0.3, y, z - 2.9, 3.9);
  }
  for (let z = -3; z > -155; z -= 21) {
    const x = z % 2 === 0 ? 12 : -11.2;
    kit.rod(x, -2, z, 0.6, 11, color.iron);
    kit.rod(x, 2.85, z, 0.64, 1.45, color.copper);
    for (let y = 0.15; y < 3.6; y += 0.6) kit.rod(x, y, z, 0.68, 0.092, color.brass);
    kit.rod(x, 3.64, z, 0.7, 0.12, color.black);
  }
  function signStand(x, y, z, w, h, headline, code) {
    kit.box(x, y, z, w + 0.13, h + 0.15, 0.18, color.copper);
    for (const n of [-1, 1]) kit.box(x + n * w * 0.36, y - h * 0.76, z, 0.1, h * 1.52, 0.13, color.iron);
    placard(scene, { x, y, z: z + 0.101, w, h, headline, code });
  }
  signs.forEach((v) => signStand(...v));
  signStand(2.64, 2.1, -72.2, 2.28, 0.81, 'REWIND SPAN', 'NACRE / COUNTERWEIGHT');
  wallPoster(scene, kit, 6.1, 2.84, -8.9, 2.15, 2.87, -0.18);
  wallPoster(scene, kit, -6.85, 3.25, -54.6, 1.6, 2.13, 0.24);
  // The uplink is a split ring aerial with a suspended copper spindle.
  const aerialLights = new T.Group();
  aerialLights.name = 'Spindle Nine carrier lamps';
  const lamps = maker(aerialLights);
  for (const side of [-1, 1]) {
    const xx = uplink.x + side * 3.65;
    kit.box(xx, 4.9, -161.9, 0.65, 6.6, 0.74, color.iron);
    kit.pipe([xx, 7.9, -161.9], [uplink.x + side * 2.35, 10.65, -161.9], 0.21, color.brass);
    lamps.pipe(
      [uplink.x + side * 2.35, 10.65, -161.9],
      [uplink.x + side * 0.75, 11.26, -161.9],
      0.14,
      color.mint,
      true,
    );
    lamps.box(xx, 5.5, -161.48, 0.16, 4.2, 0.1, color.mint, true);
  }
  for (let i = 0; i < 3; i++) {
    const ring = new T.Mesh(
      new T.TorusGeometry(1.0 + i * 0.32, 0.07, 6, 36),
      new T.MeshStandardMaterial({ color: color.brass }),
    );
    ring.rotation.x = Math.PI / 2;
    ring.position.set(uplink.x, 8.8 + i * 0.47, -161.9);
    scene.add(ring);
  }
  kit.rod(uplink.x, 8.83, -161.9, 0.15, 8.8, color.copper);
  lamps.rod(uplink.x, 13.2, -161.9, 0.072, 1.4, color.mint, 0, 0, 0, true);
  lamps.finish();
  scene.add(aerialLights);
  kit.finish();
  const relayUnit = makeStation(relay, false),
    finalUnit = makeStation(uplink, true);
  scene.add(relayUnit.g, finalUnit.g);
  const tapes = spools.map((p) => {
    const obj = new T.Group();
    const dark = new T.Mesh(
      new T.BoxGeometry(0.56, 0.36, 0.18),
      new T.MeshStandardMaterial({ color: color.iron, emissive: '#17675c', emissiveIntensity: 0.4 }),
    );
    obj.add(dark);
    for (const x of [-0.14, 0.14]) {
      const reel = new T.Mesh(
        new T.TorusGeometry(0.09, 0.024, 5, 14),
        new T.MeshBasicMaterial({ color: color.mint }),
      );
      reel.position.set(x, 0.02, 0.102);
      obj.add(reel);
    }
    const halo = new T.Mesh(
      new T.TorusGeometry(0.47, 0.014, 5, 4),
      new T.MeshBasicMaterial({ color: color.mint, transparent: true, opacity: 0.82 }),
    );
    obj.add(halo);
    obj.position.copy(tx.set(p.x, p.y, p.z));
    scene.add(obj);
    return obj;
  });
  const broadcast = new T.Group();
  broadcast.name = 'Carrier discharge';
  scene.add(broadcast);
  const waveGeometry = new T.TorusGeometry(1, 0.009, 5, 88);
  const waves = Array.from({ length: 5 }, (_, i) => {
    const m = new T.Mesh(
      waveGeometry,
      new T.MeshBasicMaterial({
        color: i % 2 ? '#ffba78' : '#8ffbdf',
        transparent: true,
        opacity: 0,
        blending: T.AdditiveBlending,
        depthWrite: false,
        toneMapped: false,
      }),
    );
    m.position.set(uplink.x, 8.8 + i * 0.17, -161.9);
    m.rotation.x = Math.PI * 0.5 - 0.12;
    m.rotation.z = i * 0.08;
    broadcast.add(m);
    return m;
  });
  let t = 0,
    broadcastTime = 0;
  return {
    update(dt, run) {
      t += dt;
      gate.visible = !run.unlocked;
      span.rotation.x = -0.5 * Math.PI * (1 - run.spanLift);
      const severed = run.plates === 2;
      aerialLights.visible = finalUnit.core.visible = finalUnit.ring.visible = !severed;
      broadcastTime = severed ? broadcastTime + Math.abs(dt) : 0;
      broadcast.visible = severed && broadcastTime < 3.8;
      if (broadcast.visible)
        waves.forEach((m, i) => {
          const age = broadcastTime - i * 0.25;
          m.visible = age > 0 && age < 2.8;
          if (m.visible) {
            const u = age / 2.8;
            m.scale.setScalar(0.5 + u * 27);
            m.material.opacity = (1 - u) * (1 - u) * 0.92;
          }
        });
      for (const [i, u] of [relayUnit, finalUnit].entries()) {
        const tapped = i === run.plates && !!run.transfer;
        u.display.material = run.plates > i ? u.complete : tapped ? u.winding : u.active;
        u.paper.visible = run.plates <= i;
        const travel = tapped ? run.transfer.progress : (((t * 0.29) % 1) + 1) % 1;
        u.paper.position.set(-0.47 + travel * 0.94, 0.96 + travel * 0.68, 0.15);
        u.paper.rotation.z = 0.16 - travel * 0.27;
        u.ring.rotation.y = t * 0.63 + i;
        u.core.rotation.y = -t * 1.3;
        u.core.rotation.z = t * 0.48;
        u.core.position.y = 1.24 + Math.sin(t * 1.6) * 0.08;
      }
      tapes.forEach((m, i) => {
        m.visible = !run.collected[i];
        m.rotation.y = Math.sin(t * 0.74 + i) * 0.78;
        m.position.y = spools[i].y + Math.sin(t * 1.9 + i) * 0.13;
      });
    },
  };
}
