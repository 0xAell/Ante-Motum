/*
 * The rooftops of Vesper. All silhouettes, sign art, atmosphere and vehicles
 * are built at load time. The city has no runtime asset requests.
 */

const skyVertex = /* glsl */ `
varying vec3 vDirection;
void main() {
  vDirection = position;
  vec4 clip = projectionMatrix * vec4(mat3(viewMatrix) * position, 1.);
  gl_Position = clip.xyww;
}
`;

const skyFragment = /* glsl */ `
uniform float uTime;
varying vec3 vDirection;

float hash21(vec2 p) {
  vec3 q = fract(p.xyx * vec3(.1031, .1030, .0973));
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}
float noise21(vec2 p) {
  vec2 ip = floor(p), f = fract(p);
  f = f * f * (3. - 2. * f);
  return mix(mix(hash21(ip), hash21(ip + vec2(1., 0.)), f.x),
             mix(hash21(ip + vec2(0., 1.)), hash21(ip + vec2(1., 1.)), f.x), f.y);
}
float smog(vec2 p) {
  return noise21(p) * .58 + noise21(p * 2.07 + 8.2) * .28 + noise21(p * 4.15 + 5.4) * .14;
}
float ring(float radius, float target, float width, float aa) {
  return 1. - smoothstep(width, width + aa, abs(radius - target));
}
void main() {
  vec3 ray = normalize(vDirection);
  float h = ray.y;
  float angle = atan(ray.x, -ray.z);
  vec3 sun = normalize(vec3(.285, .174, -1.));
  float facing = max(0., dot(ray, sun));
  float aura = pow(facing, 11.);
  vec3 horizon = mix(vec3(.73,.39,.40), vec3(.99,.61,.365), aura);
  vec3 rose = mix(vec3(.425,.298,.425), vec3(.72,.397,.435), aura);
  vec3 high = vec3(.143,.147,.254);
  vec3 sky = mix(horizon, rose, smoothstep(-.015,.26,h));
  sky = mix(sky, high, smoothstep(.135,.57,h));
  sky = mix(sky, vec3(.071,.079,.148), smoothstep(.49,1.,h));
  sky = mix(sky, vec3(.255,.233,.351), 1.-smoothstep(-.31,-.012,h));
  sky += vec3(.078,.042,.014) * pow(facing, 54.);

  vec3 right = normalize(cross(sun, vec3(0.,1.,0.)));
  vec3 up = cross(right, sun);
  vec2 p = vec2(dot(ray,right), dot(ray,up));
  float d = length(p);
  float aa = clamp(fwidth(d) * 1.28, .00025, .003);
  if (facing > .78) {
    sky += vec3(.11,.045,.009) * exp(-max(0.,d-.103)*23.);
    sky += vec3(.15,.11,.059) * ring(d,.137,.00048,aa);
    sky += vec3(.065,.045,.029) * ring(d,.143,.00028,aa);
    vec3 disk = mix(vec3(1.,.685,.354),vec3(1.,.906,.652),smoothstep(-.115,.075,p.y));
    float solar = 1. - smoothstep(.101-aa,.101+aa,d);
    sky = mix(sky,disk,solar);
    float moonD = length(p - vec2(-.029,.020));
    vec3 moon = mix(vec3(.54,.333,.384),vec3(.305,.239,.344),smoothstep(-.10,.1,p.y));
    float shadow = 1. - smoothstep(.081-aa,.081+aa,moonD);
    sky = mix(sky,moon,shadow * .96);
    sky += vec3(.095,.062,.044) * ring(moonD,.081,.00030,aa) * solar;
  }

  // Long, wind-stretched layers of copper smoke cross the moonscape.
  vec2 cp = vec2(angle * 5.5 + uTime * .0035, h * 44.);
  float cloud = smog(cp + vec2(sin(h*15.)*.75, 9.13));
  float layer = smoothstep(.50,.70,cloud) * smoothstep(-.035,.055,h) * (1.-smoothstep(.33,.54,h));
  vec3 smoke = mix(vec3(.25,.244,.368),vec3(.58,.37,.411),aura);
  sky = mix(sky,smoke,layer * .52);
  float edge = smoothstep(.45,.57,cloud) * (1.-smoothstep(.57,.66,cloud));
  sky += vec3(.053,.025,.008) * edge * aura * smoothstep(0.,.07,h) * (1.-smoothstep(.23,.46,h));

  float ridge = -.016 + .033*noise21(vec2(angle*6.3,8.)) + .012*noise21(vec2(angle*27.,5.));
  sky = mix(sky,vec3(.545,.362,.432), (1.-smoothstep(ridge-.004,ridge+.003,h)) * .62);
  vec2 grainCell = mod(floor(gl_FragCoord.xy), 1024.);
  sky += (hash21(grainCell)-.5)*.010;
  gl_FragColor = vec4(sky,1.);
}
`;

const cityVertex = /* glsl */ `
attribute float aLight;
varying vec3 vPaint;
varying vec3 vWorld;
varying float vLight;
varying vec3 vFace;
void main() {
  vec3 n = normalize(mat3(modelMatrix) * normal);
  float key = max(0., dot(n,normalize(vec3(.55,.75,-.66))));
  float plane = .78 + key*.34 + max(0.,n.y)*.09;
  vPaint = color * mix(plane,1.,aLight);
  vFace=abs(n);
  vLight = aLight;
  vec4 world = modelMatrix * vec4(position,1.);
  vWorld = world.xyz;
  gl_Position = projectionMatrix * viewMatrix * world;
}
`;

const cityFragment = /* glsl */ `
varying vec3 vPaint;
varying vec3 vWorld;
varying float vLight;
varying vec3 vFace;
void main() {
  vec3 delta = vWorld - cameraPosition;
  float dist = length(delta);
  float facingSun = dot(delta/max(1.,dist),normalize(vec3(.285,.17,-1.)))*.5+.5;
  vec3 mist = mix(vec3(.374,.302,.413),vec3(.69,.421,.434),pow(facingSun,3.));
  mist += vec3(.032,.014,0.) * smoothstep(-12.,48.,vWorld.y);
  float haze = 1.-exp(-dist*.00365);
  // Rain-stained panels and their lap joints stay legible at close range.
  float u=mix(vWorld.x,vWorld.z,step(vFace.z,vFace.x));
  vec2 tile=vec2(u*.211,vWorld.y*.294);
  vec2 edge=min(fract(tile),1.-fract(tile));
  vec2 aa=max(vec2(.001),fwidth(tile));
  vec2 seam=(1.-smoothstep(vec2(.003),vec2(.011)+aa,edge))*(1.-smoothstep(vec2(.008),vec2(.19),aa));
  vec2 cell=floor(tile);
  float fleck=fract(sin(dot(cell,vec2(39.346,11.135)))*3857.314);
  float rain=fract(sin(floor(u*2.65)*7.051)*8913.147);
  float side=(1.-smoothstep(.32,.8,vFace.y))*(1.-vLight)*(1.-smoothstep(70.,230.,dist));
  float patina=(fleck-.6)*.11+(rain-.65)*.039-max(seam.x,seam.y)*.22;
  vec3 metal=vPaint*(1.+side*patina);
  vec3 colorOut = mix(metal, mist, min(.87,haze) * (1.-vLight*.19));
  gl_FragColor = vec4(colorOut,1.);
}
`;

function randomSource(seed) {
  let state = seed >>> 0;
  return () => {
    state = (1664525 * state + 1013904223) >>> 0;
    return state / 4294967296;
  };
}

const paintCache = new Map();
function paint(hex) {
  if (!paintCache.has(hex)) {
    const n = parseInt(hex.replace('#', ''), 16);
    paintCache.set(hex, [(n >>> 16) / 255, ((n >> 8) & 255) / 255, (n & 255) / 255]);
  }
  return paintCache.get(hex);
}

// One indexed mesh holds the opaque city, neon, windows, girders and pipes.
class GeometryBatch {
  constructor(THREE) {
    this.THREE = THREE;
    this.positions = [];
    this.normals = [];
    this.colors = [];
    this.lights = [];
    this.indices = [];
  }

  face(points, hex, glow = 0) {
    const [a, b, c] = points;
    const ux = b[0] - a[0],
      uy = b[1] - a[1],
      uz = b[2] - a[2];
    const vx = c[0] - a[0],
      vy = c[1] - a[1],
      vz = c[2] - a[2];
    const nx = uy * vz - uz * vy,
      ny = uz * vx - ux * vz,
      nz = ux * vy - uy * vx;
    const len = Math.hypot(nx, ny, nz) || 1;
    const shade = paint(hex);
    const base = this.lights.length;
    for (const p of points) {
      this.positions.push(...p);
      this.normals.push(nx / len, ny / len, nz / len);
      this.colors.push(...shade);
      this.lights.push(glow);
    }
    for (let i = 1; i < points.length - 1; i++) this.indices.push(base, base + i, base + i + 1);
  }

  box(x, y, z, w, h, d, hex, glow = 0) {
    const xl = x - w / 2,
      xr = x + w / 2,
      zb = z - d / 2,
      zf = z + d / 2,
      hi = y + h;
    this.face(
      [
        [xl, y, zf],
        [xr, y, zf],
        [xr, hi, zf],
        [xl, hi, zf],
      ],
      hex,
      glow,
    );
    this.face(
      [
        [xr, y, zb],
        [xl, y, zb],
        [xl, hi, zb],
        [xr, hi, zb],
      ],
      hex,
      glow,
    );
    this.face(
      [
        [xr, y, zf],
        [xr, y, zb],
        [xr, hi, zb],
        [xr, hi, zf],
      ],
      hex,
      glow,
    );
    this.face(
      [
        [xl, y, zb],
        [xl, y, zf],
        [xl, hi, zf],
        [xl, hi, zb],
      ],
      hex,
      glow,
    );
    this.face(
      [
        [xl, hi, zf],
        [xr, hi, zf],
        [xr, hi, zb],
        [xl, hi, zb],
      ],
      hex,
      glow,
    );
    this.face(
      [
        [xl, y, zb],
        [xr, y, zb],
        [xr, y, zf],
        [xl, y, zf],
      ],
      hex,
      glow,
    );
  }

  // A capped, optionally tapered beam with its axis between arbitrary endpoints.
  pipe(a, b, r1, r2, hex, sides = 7, glow = 0) {
    const axis = new this.THREE.Vector3(b[0] - a[0], b[1] - a[1], b[2] - a[2]).normalize();
    const helper =
      Math.abs(axis.y) < 0.92 ? new this.THREE.Vector3(0, 1, 0) : new this.THREE.Vector3(0, 0, 1);
    const u = new this.THREE.Vector3().crossVectors(helper, axis).normalize();
    const v = new this.THREE.Vector3().crossVectors(axis, u);
    const ringA = [],
      ringB = [];
    for (let i = 0; i < sides; i++) {
      const theta = (Math.PI * 2 * i) / sides;
      const t = u.clone().multiplyScalar(Math.cos(theta)).addScaledVector(v, Math.sin(theta));
      ringA.push([a[0] + r1 * t.x, a[1] + r1 * t.y, a[2] + r1 * t.z]);
      ringB.push([b[0] + r2 * t.x, b[1] + r2 * t.y, b[2] + r2 * t.z]);
    }
    for (let i = 0; i < sides; i++) {
      const j = (i + 1) % sides;
      this.face([ringA[i], ringA[j], ringB[j], ringB[i]], hex, glow);
    }
    this.face([...ringA].reverse(), hex, glow);
    this.face(ringB, hex, glow);
  }

  stack(x, y, z, height, lower, upper, hex, sides = 8, glow = 0) {
    this.pipe([x, y, z], [x, y + height, z], lower, upper, hex, sides, glow);
  }

  geometry() {
    const T = this.THREE;
    const geometry = new T.BufferGeometry();
    geometry.setAttribute('position', new T.Float32BufferAttribute(this.positions, 3));
    geometry.setAttribute('normal', new T.Float32BufferAttribute(this.normals, 3));
    geometry.setAttribute('color', new T.Float32BufferAttribute(this.colors, 3));
    geometry.setAttribute('aLight', new T.Float32BufferAttribute(this.lights, 1));
    geometry.setIndex(this.indices);
    geometry.computeBoundingSphere();
    return geometry;
  }
}

function buildCity(T, batch, random, steam) {
  const colors = ['#403b50', '#383a50', '#484052', '#4e424f', '#404253', '#37394b', '#51444e'];
  const tops = ['#584753', '#595162', '#66505a', '#51495b'];
  const metal = '#373645',
    panel = '#5f4d57',
    copper = '#885f5b';
  const lamps = ['#e89b69', '#f3bb88', '#71aaa9', '#7c98a5'];
  const choose = (arr) => arr[Math.floor(random() * arr.length)];
  const rr = (lo, hi) => lo + (hi - lo) * random();
  const box = (...a) => batch.box(...a);
  const tube = (...a) => batch.pipe(...a);
  const stack = (...a) => batch.stack(...a);

  function windowFront(x, y, z, w, h, color) {
    batch.face(
      [
        [x - w / 2, y, z],
        [x + w / 2, y, z],
        [x + w / 2, y + h, z],
        [x - w / 2, y + h, z],
      ],
      color,
      1,
    );
  }
  function windowSide(x, y, z, w, h, color, side) {
    const p = [
      [x, y, z - w / 2],
      [x, y, z + w / 2],
      [x, y + h, z + w / 2],
      [x, y + h, z - w / 2],
    ];
    batch.face(side < 0 ? p : p.reverse(), color, 1);
  }
  function mast(x, y, z, h, rad = 1.4) {
    const top = y + h * 0.72;
    for (const dx of [-1, 1])
      for (const dz of [-1, 1]) {
        tube([x + rad * dx, y, z + rad * dz], [x + 0.22 * dx, top, z + 0.22 * dz], 0.12, 0.07, metal, 4);
      }
    for (let i = 0; i < 3; i++) {
      const a = i / 3,
        b = (i + 1) / 3;
      const wa = rad * (1 - a) + a * 0.22,
        wb = rad * (1 - b) + b * 0.22;
      tube(
        [x - wa, y + a * (top - y), z + wa],
        [x + wb, y + b * (top - y), z + wb],
        0.105,
        0.075,
        panel,
        4,
      );
      tube(
        [x + wa, y + a * (top - y), z + wa],
        [x - wb, y + b * (top - y), z + wb],
        0.105,
        0.075,
        panel,
        4,
      );
    }
    stack(x, top, z, h * 0.28, 0.15, 0.075, metal, 6);
    stack(x, y + h - 0.1, z, 0.26, 0.18, 0.18, '#ff9457', 6, 1);
  }
  function chimney(x, y, z, h, r, active = false) {
    stack(x, y, z, h, r * 1.3, r * 0.84, copper, 10);
    for (const f of [0.16, 0.67, 0.92])
      stack(x, y + h * f, z, 0.44, r * (1.33 - f * 0.38), r * (1.33 - f * 0.38), panel, 10);
    stack(x, y + h - 0.14, z, 0.28, r * 0.89, r * 0.89, '#b38468', 10);
    stack(x, y + h + 0.1, z, 0.07, r * 0.69, r * 0.69, metal, 10);
    if (active) steam.push({ x, y: y + h + 0.1, z, r, seed: random() });
  }

  function facade(x, y, z, w, h, d, near) {
    const side = x < 0 ? 1 : -1;
    const floors = Math.min(near ? 18 : 10, Math.max(2, Math.floor(h / 3.6)));
    const windowRow = random() < 0.53;
    const light = choose(lamps);
    const cols = Math.max(3, Math.min(9, Math.floor(w / 2.4)));
    for (let f = 0; f < floors; f++) {
      const level = y + h - 2.0 - f * (near ? 3.2 : 4.7);
      if (level < y + 2) continue;
      const litRow = random() > 0.41;
      if (windowRow && litRow) {
        const band = rr(0.16, 0.62) * w;
        const offset = rr(-(w - band) * 0.34, (w - band) * 0.34);
        windowFront(
          x + offset,
          level,
          z + d / 2 + 0.015,
          band,
          near ? 0.26 : 0.47,
          random() > 0.32 ? light : '#86757b',
        );
      } else {
        for (let c = 0; c < cols; c++) {
          if (random() > (near ? 0.36 : 0.23)) continue;
          const px = x + (((c + 0.5 - cols / 2) * w) / cols) * 0.85;
          windowFront(
            px,
            level,
            z + d / 2 + 0.015,
            (w / cols) * 0.46,
            near ? 0.57 : 0.7,
            random() > 0.32 ? light : '#82767e',
          );
        }
      }
      if (near && litRow) {
        const group = f % 3 === 0 || windowRow;
        if (group) {
          const shift = Math.sin(f * 0.57 + x) * d * 0.13;
          windowSide(
            x + side * (w / 2 + 0.022),
            level,
            z + shift,
            d * (f % 3 === 0 ? 0.59 : 0.28),
            0.32,
            light,
            side,
          );
        } else {
          for (let c = 0; c < 4; c++) {
            if ((c + f) % 3 === 0) continue;
            windowSide(
              x + side * (w / 2 + 0.022),
              level,
              z + (c - 1.5) * d * 0.18,
              d * 0.071,
              0.54,
              light,
              side,
            );
          }
        }
      }
    }
    if (near) {
      const shade = choose(tops);
      for (let c = 0; c < 3; c++) box(x + (c - 1) * w * 0.31, y, z + d / 2 + 0.14, 0.3, h, 0.36, shade);
      box(x, y + h - 1.8, z, w + 0.55, 0.6, d + 0.48, shade);
      // External louvres, service landings and a wet strip along the parapet.
      for (let k = 0; k < 5; k++)
        box(
          x + side * (w * 0.5 + 0.18),
          y + h - 3.8 - k * 0.55,
          z + d * 0.25,
          0.48,
          0.18,
          d * 0.26,
          shade,
        );
      box(x + side * (w * 0.5 + 0.07), y + h - 2.17, z, 0.24, 0.17, d * 0.81, '#847579');
      box(x + side * (w * 0.5 + 0.27), y + h - 9, z - d * 0.18, 0.64, 0.38, d * 0.42, metal);
    }
  }

  function building(x, z, top, w, d, near = false) {
    const foundation = -65,
      shade = choose(colors),
      type = Math.floor(random() * 6);
    const step = rr(3.0, 7.1),
      mid = top - step;
    box(x, foundation, z, w, mid - foundation, d, shade);
    const crown = choose(tops);
    if (type === 0) {
      box(x, mid, z, w * 0.84, step, d * 0.9, crown);
      box(x, top, z, w * 0.49, rr(1.4, 3.3), d * 0.57, shade);
      if (near) chimney(x + w * 0.23, top, z, rr(3.4, 6.8), 0.7, true);
    } else if (type === 1) {
      box(x, mid, z, w * 0.9, step, d * 0.96, shade);
      for (let i = 0; i < 3; i++)
        box(x + (i - 1) * w * 0.275, mid + 1, z, w * 0.15, step + 0.9, d * 0.83, crown);
    } else if (type === 2) {
      const r = Math.min(w, d) * 0.43;
      stack(x, mid, z, step * 0.65, r * 1.04, r, shade, 12);
      stack(x, mid + step * 0.65, z, step * 0.4, r, r * 0.73, crown, 12);
      if (near) stack(x, top, z, 1.0, r * 0.69, r * 0.69, metal, 12);
    } else if (type === 3) {
      box(x, mid, z, w * 0.91, step * 0.74, d * 0.9, crown);
      const cx = x + w * 0.16;
      box(cx, mid + step * 0.74, z, w * 0.47, step * 0.59, d * 0.61, shade);
      if (random() > 0.45) mast(cx, mid + step * 1.33, z, rr(5.2, 10), 0.85);
    } else if (type === 4) {
      box(x, mid, z, w * 0.91, step * 0.75, d * 0.91, crown);
      const sy = mid + step * 0.75;
      for (let i = 0; i < 2; i++)
        chimney(x + w * (i - 0.5) * 0.45, sy, z, step * 0.76 + i * 0.6, Math.min(w, d) * 0.072, near);
    } else {
      box(x, mid, z, w, step, d, shade);
      const finH = Math.min(5.5, step * 0.82);
      for (let i = 0; i < 4; i++)
        box(x + (i - 1.5) * w * 0.22, top, z, w * 0.075, finH * (0.55 + i * 0.15), d * 0.74, crown);
    }
    facade(x, foundation, z, w, mid - foundation, d, near);
    if (near && random() > 0.46) {
      const side = x < 0 ? 1 : -1;
      for (let j = 0; j < 2; j++)
        stack(x + side * (w / 2 + 0.23), mid - 16, z + (j - 0.5) * 1.2, 15.7, 0.22, 0.22, copper, 6);
    }
  }

  // Flanking blocks leave enough negative space around the elevated route.
  for (const side of [-1, 1]) {
    for (let row = 0; row < 3; row++) {
      let z = 48 + rr(-5, 5);
      while (z > -230) {
        const d = rr(9 + row * 2, 19 + row * 3),
          w = rr(8 + row * 2, 15 + row * 3);
        const x = side * (26 + w / 2 + row * (33 + row * 4) + rr(0, row ? 17 : 6));
        const near = row === 0,
          silhouette = 6 * Math.sin(z * 0.048 + side * 2.5);
        let top = rr(-11 + row * 2, 7 + row * 10) + silhouette;
        // The initial sightline frames the eclipse between the near terraces.
        if (side > 0 && z < -55 && Math.abs(x - (9 - z) * 0.285) < 18) top = Math.min(top, 3 + row * 3);
        building(x, z, top, w, d, near);
        z -= d + rr(3, 11);
      }
    }
  }
  for (let row = 0; row < 3; row++) {
    let x = -219;
    while (x < 226) {
      const w = rr(9, 21 + row * 3),
        d = rr(13, 28);
      let top = rr(2, 18 + row * 8) + 7 * Math.sin(0.049 * x + row * 0.71);
      if (x > 34 && x < 115) top = Math.min(top, 12 + 3 * row);
      building(x, -216 - row * 49 - rr(0, 16), top, w, d);
      x += w + rr(2, 9);
    }
  }
  // A ring behind the departure roof keeps mouse-look views fully dressed.
  for (let x = -180; x < 183; x += 24) building(x, 70 + rr(0, 17), rr(2, 24), rr(10, 20), rr(12, 21));

  // Tide Exchange: a stepped transmission cathedral and suspended induction crown.
  const lx = -27,
    lz = -236;
  box(lx, -52, lz, 22, 75, 22, '#494457');
  box(lx, 23, lz, 17, 9.7, 18, '#53495b');
  box(lx, 32.7, lz, 11.2, 6.6, 13, '#534955');
  for (const side of [-1, 1]) {
    box(lx + side * 8, 12, lz, 3.5, 21.2, 16, '#5c505e');
    box(lx + side * 7.15, 25, lz + 7.45, 0.28, 9, 0.33, '#9bd1c6', 1);
    tube([lx + side * 6, 36, lz], [lx + side * 3.3, 48, lz], 0.73, 0.41, metal, 7);
  }
  stack(lx, 45.7, lz, 1.8, 7, 6.5, copper, 16);
  stack(lx, 46.3, lz, 0.3, 7.15, 7.15, '#eea877', 16, 1);
  stack(lx, 39.3, lz, 8.4, 2.6, 1.7, '#544953', 10);
  mast(lx, 47.7, lz, 14, 1.65);

  // A cast-iron induction wheel cuts a distinct silhouette over the western bank.
  const wheel = [-58, 29, -171];
  const [wx, wy, wz] = wheel,
    wr = 6.9;
  box(wx, -49, wz, 10, 69, 12, '#414052');
  tube([wx - 4.1, 20, wz], [wx, wy, wz], 0.9, 0.55, metal, 7);
  tube([wx + 4.1, 20, wz], [wx, wy, wz], 0.9, 0.55, metal, 7);
  for (let i = 0; i < 18; i++) {
    const a = (i * 2 * Math.PI) / 18,
      b = ((i + 1) * 2 * Math.PI) / 18;
    const va = [wx + wr * Math.cos(a), wy + wr * Math.sin(a), wz + 1.2 * Math.cos(a)];
    const vb = [wx + wr * Math.cos(b), wy + wr * Math.sin(b), wz + 1.2 * Math.cos(b)];
    tube(va, vb, 0.4, 0.4, i < 6 ? '#b18172' : copper, 6);
    if (i % 3 === 0) tube([wx, wy, wz], va, 0.14, 0.1, metal, 5);
  }

  // Boiler terraces with copper chimneys, feed lines and vapor release valves.
  for (const [x, z, top] of [
    [-33, -45, 5.8],
    [32, -37, 4.3],
    [-35, -139, 10.1],
    [39, -160, 5.65],
  ]) {
    box(x, -53, z, 11.3, top + 53, 14.4, '#383c4b');
    for (let i = 0; i < 3; i++) {
      const r = 1.07 + (i === 1 ? 0.25 : 0);
      chimney(x + (i - 1) * 2.65, top, z + 0.59 * (i % 2), 6.4 + i * 1.85, r, true);
    }
    box(x, top - 0.53, z, 11.8, 0.56, 14.8, '#66525a');
    for (let k = 0; k < 3; k++) {
      const by = top - 2.9 - k * 1.1;
      tube([x - 4.9, by, z + 7.35], [x + 4.9, by, z + 7.35], 0.24, 0.24, copper, 6);
    }
  }

  // Two leaning receiver horns, faceted and deliberately unlike a generic spire.
  function receiver(x, z, base, side) {
    box(x, -48, z, 8.6, base + 48, 9.2, '#444253');
    stack(x, base, z, 3.9, 2.8, 1.5, copper, 10);
    const foot = [x, base + 3.3, z],
      neck = [x + side * 1.6, base + 8.5, z - 0.44];
    tube(foot, neck, 1.05, 0.62, metal, 8);
    const axis = new T.Vector3(side * 0.5, 0.67, 0.32).normalize();
    const near = new T.Vector3(...neck),
      end = near.clone().addScaledVector(axis, 1.56);
    tube(near.toArray(), end.toArray(), 1.0, 4.65, copper, 16);
    const lens = end.clone().addScaledVector(axis, 0.09);
    tube(end.toArray(), lens.toArray(), 4.67, 4.57, '#9a7774', 16);
    const inner = lens.clone().addScaledVector(axis, 0.06);
    tube(lens.toArray(), inner.toArray(), 4.15, 4.15, '#504959', 16);
    const probe = lens.clone().addScaledVector(axis, 3.45);
    tube(inner.toArray(), probe.toArray(), 0.16, 0.09, metal, 5);
    stack(probe.x, probe.y, probe.z, 0.22, 0.2, 0.14, '#e9ad82', 5, 1);
  }
  receiver(-32, -84, 13.4, -1);
  receiver(35, -128, 9.4, 1);

  // The nearest relay signs hang off the works on pairs of cast brackets.
  for (const [x, y, z, w, h] of [
    [25.6, 1.8, -42, 3.05, 11.65],
    [-25.7, 3.3, -54, 2.78, 10.7],
  ]) {
    const side = Math.sign(x);
    const anchor = x + side * 6.8;
    box(x, y - 0.21, z - 0.45, w + 0.37, h + 0.4, 0.72, metal);
    box(x - w * 0.5 - 0.15, y - 0.12, z - 0.08, 0.16, h + 0.25, 0.18, copper);
    stack(anchor, -23, z - 0.7, 23 + y + h - 0.92, 0.47, 0.37, metal, 8);
    stack(anchor, y + h - 1.44, z - 0.7, 0.45, 0.49, 0.49, copper, 8);
    for (const level of [y + 1.3, y + h - 1.2]) {
      tube([x, level, z - 0.48], [anchor, level, z - 0.7], 0.2, 0.22, metal, 6);
      tube([x, level, z - 0.48], [anchor, level - 1.5, z - 0.7], 0.12, 0.16, copper, 5);
    }
  }

  // Transmission cables sag continuously between service towers on either side.
  for (const side of [-1, 1]) {
    for (const z of [-22, -99, -171]) {
      const x = side * 36;
      for (let k = 0; k < 2; k++) {
        const start = [x + k * 0.43, 8.2, z],
          end = [x + side * 2.8 + k * 0.43, 6.7, z - 34];
        let prev = start;
        for (let s = 1; s <= 10; s++) {
          const t = s / 10;
          const p = [
            start[0] + (end[0] - start[0]) * t,
            start[1] + (end[1] - start[1]) * t - 3.5 * Math.sin(Math.PI * t),
            z - 34 * t,
          ];
          tube(prev, p, 0.07, 0.07, metal, 4);
          prev = p;
        }
      }
    }
  }

  // Receding elevated pipe viaducts at street level.
  for (const side of [-1, 1]) {
    const x = side * 24;
    box(x, -20.5, -84, 3.3, 1.5, 245, metal);
    for (let i = 0; i < 3; i++)
      tube(
        [x + (i - 1) * 0.87, -18.9, 37],
        [x + (i - 1) * 0.87, -18.9, -206],
        0.39,
        0.39,
        i === 1 ? copper : panel,
        8,
      );
    for (let z = 34; z > -208; z -= 12) {
      box(x, -55, z, 1.4, 34.5, 2.4, metal);
      box(x, -20.2, z, 3.6, 1.1, 0.66, '#745d63');
      box(x - side * 1.68, -19.44, z, 0.08, 0.27, 0.66, '#f4b47c', 1);
    }
  }
  box(0, -65, -67, 560, 1, 620, '#342d41');
}

const steamVertex = /* glsl */ `
uniform float uTime;
attribute vec3 aOrigin;
attribute vec3 aPuff;
varying vec2 vUv;
varying float vFade;
varying float vSeed;
void main() {
  float t = fract(aPuff.x+uTime * (.062 + aPuff.y*.010));
  vec3 p = aOrigin + vec3(t*t*4.8, t*(8.+2.4*aPuff.z), t*t*.95);
  p.x += sin(t*3.9 + aPuff.y*15.)*.39*t;
  vec4 mv=viewMatrix*vec4(p,1.);
  float size=(.9+2.55*t)*aPuff.z;
  mv.xy += position.xy*size;
  vUv=uv;
  vSeed=aPuff.y;
  vFade=smoothstep(0.,.11,t) * (1.-smoothstep(.47,1.,t));
  gl_Position=projectionMatrix*mv;
}
`;

const steamFragment = /* glsl */ `
varying vec2 vUv;
varying float vFade;
varying float vSeed;
void main() {
  vec2 p=vUv*2.-1.;
  p.x+= .10*sin(p.y*6.5+vSeed*26.) + .05*sin(p.y*12.-vSeed*8.);
  float d=dot(p,p);
  float a=(1.-smoothstep(.04,1.,d))*vFade*.17;
  gl_FragColor=vec4(mix(vec3(.53,.48,.55),vec3(.81,.63,.58),vSeed),a);
}
`;

function vapor(T, sources, clock) {
  const positions = [],
    uv = [],
    origins = [],
    phases = [],
    idx = [];
  const random = randomSource(0x993ac);
  for (const { x, y, z, r, seed } of sources) {
    for (let i = 0; i < 4; i++) {
      const base = positions.length / 3;
      const offset = (i + seed) / 4,
        detail = random(),
        scale = Math.max(0.72, r);
      for (const [a, b] of [
        [-1, -1],
        [1, -1],
        [1, 1],
        [-1, 1],
      ]) {
        positions.push(a, b, 0);
        uv.push((a + 1) * 0.5, (b + 1) * 0.5);
        origins.push(x, y, z);
        phases.push(offset, detail, scale);
      }
      idx.push(base, base + 1, base + 2, base, base + 2, base + 3);
    }
  }
  const g = new T.BufferGeometry();
  for (const [key, data, n] of [
    ['position', positions, 3],
    ['uv', uv, 2],
    ['aOrigin', origins, 3],
    ['aPuff', phases, 3],
  ])
    g.setAttribute(key, new T.Float32BufferAttribute(data, n));
  g.setIndex(idx);
  const m = new T.ShaderMaterial({
    vertexShader: steamVertex,
    fragmentShader: steamFragment,
    uniforms: { uTime: clock },
    transparent: true,
    depthWrite: false,
    toneMapped: false,
  });
  const mesh = new T.Mesh(g, m);
  mesh.frustumCulled = false;
  mesh.renderOrder = 2;
  return mesh;
}

function airship(T, material) {
  // Faceted pressure envelope with exposed brass hoops, ventral cab and tail vanes.
  const geo = new GeometryBatch(T);
  const hull = '#393849',
    lower = '#564858',
    rib = '#796266';
  const profile = [
    [-5.7, 0.12],
    [-5.1, 0.58],
    [-4, 1.14],
    [-2.35, 1.44],
    [0.0, 1.54],
    [2.55, 1.37],
    [4.2, 1.01],
    [5.28, 0.56],
    [5.73, 0.1],
  ];
  const yS = 0.92;
  for (let i = 0; i < profile.length - 1; i++) {
    const [x0, r0] = profile[i],
      [x1, r1] = profile[i + 1];
    geo.pipe([x0, 0, 0], [x1, 0, 0], r0 * yS, r1 * yS, i < 2 ? lower : hull, 12);
    if (i > 1 && i < 7)
      geo.pipe([x0 - 0.06, 0, 0], [x0 + 0.07, 0, 0], r0 * yS + 0.037, r0 * yS + 0.037, rib, 12);
  }
  geo.box(0.48, -2.12, 0, 3.4, 0.79, 1.24, lower);
  for (let w = 0; w < 5; w++) geo.box(-0.7 + w * 0.55, -1.75, 0.628, 0.36, 0.26, 0.045, '#efb686', 1);
  for (const side of [-1, 1]) {
    geo.face(
      [
        [-4.3, 0.1, 0.35 * side],
        [-6.1, 1.08, 1.75 * side],
        [-5.7, -0.2, 1.56 * side],
        [-3.8, -0.32, 0.39 * side],
      ],
      lower,
    );
  }
  geo.face(
    [
      [-4.6, 0.61, 0],
      [-6.25, 2.3, 0],
      [-5.1, 2.26, 0],
      [-3.25, 0.9, 0],
    ],
    rib,
  );
  geo.box(4.89, -0.26, 0.49, 0.42, 0.17, 0.13, '#fed8a3', 1);
  return new T.Mesh(geo.geometry(), material);
}

function artSigns(T) {
  if (typeof document === 'undefined') return null;
  const canvas = document.createElement('canvas');
  canvas.width = 1024;
  canvas.height = 1280;
  const ctx = canvas.getContext('2d');
  if (!ctx) return null;
  const signs = [
    { name: 'NACRE', sub: 'INDUSTRIES  /  VESPER WORKS', c: '#8ed5cd', bg: '#242a3b' },
    { name: 'TIDE', sub: 'COPPER WORKS', c: '#e5a17c', bg: '#3b2e39' },
    { name: 'LOOM', sub: 'PUBLIC BAND', c: '#95b6bb', bg: '#272c3e' },
  ];
  signs.forEach(({ name, sub, c, bg }, i) => {
    const top = i * 256;
    ctx.fillStyle = bg;
    ctx.fillRect(0, top, 1024, 256);
    ctx.fillStyle = c;
    ctx.fillRect(13, top + 12, 9, 231);
    ctx.fillRect(32, top + 14, 968, 3);
    ctx.strokeStyle = c;
    ctx.lineWidth = 13;
    ctx.save();
    ctx.translate(112, top + 128);
    if (i === 0) {
      for (let k = 0; k < 3; k++) {
        ctx.beginPath();
        ctx.ellipse((k - 1) * 21, 0, 27, 57, -0.24, 0, Math.PI * 2);
        ctx.stroke();
      }
    } else if (i === 1) {
      for (let k = 0; k < 3; k++) {
        ctx.beginPath();
        ctx.moveTo(-53, 22 * k - 20);
        ctx.lineTo(-7, 22 * k - 44);
        ctx.lineTo(43, 22 * k - 19);
        ctx.stroke();
      }
    } else {
      for (let k = -2; k <= 2; k++) {
        ctx.fillRect(k * 18 - 4, -(55 - Math.abs(k) * 14), 9, 2 * (55 - Math.abs(k) * 14));
      }
    }
    ctx.restore();
    ctx.font = '900 132px Helvetica, Arial, sans-serif';
    ctx.textBaseline = 'alphabetic';
    ctx.fillText(name, 205, top + 159);
    ctx.font = 'bold 31px monospace';
    ctx.fillText(sub, 214, top + 209);
    ctx.fillRect(986, top + 40, 11, 139);
    for (let k = 0; k < 6; k++) ctx.fillRect(986 - k * 43, top + 229, 31, 7);
  });
  // The tall signs share the same texture atlas as the wall-mounted nameplates.
  [
    { word: 'KEY', hue: '#9af5eb', ink: '#345657' },
    { word: 'AIR', hue: '#ffba83', ink: '#62423e' },
  ].forEach(({ word, hue, ink }, i) => {
    const top = (i + 3) * 256;
    ctx.save();
    ctx.translate(1024, top);
    ctx.rotate(Math.PI * 0.5);
    ctx.fillStyle = '#202330';
    ctx.fillRect(0, 0, 256, 1024);
    ctx.strokeStyle = ink;
    ctx.lineWidth = 9;
    ctx.strokeRect(11, 11, 234, 1002);
    ctx.fillStyle = hue;
    ctx.shadowColor = hue;
    ctx.shadowBlur = 7;
    ctx.fillRect(20, 59, 6, 904);
    ctx.fillRect(229, 59, 4, 904);
    ctx.strokeStyle = hue;
    ctx.lineWidth = 9;
    ctx.beginPath();
    if (i === 0) {
      ctx.arc(126, 101, 44, Math.PI * 0.2, Math.PI * 1.81);
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(125, 101);
      ctx.lineTo(177, 101);
      ctx.lineTo(177, 120);
      ctx.stroke();
    } else {
      ctx.moveTo(68, 127);
      ctx.lineTo(127, 66);
      ctx.lineTo(188, 127);
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(85, 142);
      ctx.lineTo(127, 100);
      ctx.lineTo(169, 142);
      ctx.stroke();
    }
    ctx.textAlign = 'center';
    ctx.font = 'bold 167px monospace';
    [...word].forEach((ch, k) => ctx.fillText(ch, 128, 365 + 209 * k));
    ctx.shadowBlur = 0;
    for (let x = 0; x < 7; x++)
      for (let row = 0; row < 3; row++) {
        ctx.fillStyle = (x + 3 * row + i) % 4 === 0 ? ink : hue;
        ctx.fillRect(52 + x * 23, 909 + row * 12, 16, 7);
      }
    ctx.restore();
  });
  const texture = new T.CanvasTexture(canvas);
  texture.colorSpace = T.SRGBColorSpace;
  texture.anisotropy = 4;
  const pos = [],
    uv = [],
    ids = [];
  const sign = (x, y, z, w, h, id, angle, vertical = false) => {
    const dx = Math.cos(angle) * w * 0.5,
      dz = Math.sin(angle) * w * 0.5,
      i = pos.length / 3;
    pos.push(x - dx, y, z - dz, x + dx, y, z + dz, x + dx, y + h, z + dz, x - dx, y + h, z - dz);
    const low = 1 - (id + 1) / 5,
      high = 1 - id / 5;
    uv.push(...(vertical ? [0, high, 0, low, 1, low, 1, high] : [0, low, 1, low, 1, high, 0, high]));
    ids.push(i, i + 1, i + 2, i, i + 2, i + 3);
  };
  sign(-32, 4.5, -37.68, 9.0, 2.25, 1, 0);
  sign(31.7, -0.15, -29.65, 9.5, 2.38, 0, 0);
  sign(-31.98, 6, -76.73, 8.0, 2, 2, 0.13);
  sign(39, 1.6, -152.65, 9.0, 2.25, 1, 0);
  sign(-27, 18, -224.65, 17.0, 4.25, 0, 0);
  sign(25.6, 1.8, -42, 3.05, 11.65, 3, 0, true);
  sign(-25.7, 3.3, -54, 2.78, 10.7, 4, 0, true);
  const g = new T.BufferGeometry();
  g.setAttribute('position', new T.Float32BufferAttribute(pos, 3));
  g.setAttribute('uv', new T.Float32BufferAttribute(uv, 2));
  g.setIndex(ids);
  const m = new T.MeshBasicMaterial({
    map: texture,
    side: T.DoubleSide,
    fog: false,
    toneMapped: false,
    color: 0xf6e9e5,
  });
  return new T.Mesh(g, m);
}

/**
 * Adds a deterministic broadcast city around a route running in the -Z direction.
 * update() accepts real and local-world delta time in seconds. The running world
 * clock controls traffic, vapor and smog. No external lighting or fog is required.
 */
export function createSkyline(THREE, scene) {
  const T = THREE;
  const group = new T.Group();
  group.name = 'Vesper broadcast district';
  scene.add(group);
  const clock = { value: 0 };
  const sky = new T.Mesh(
    new T.SphereGeometry(1, 30, 18),
    new T.ShaderMaterial({
      vertexShader: skyVertex,
      fragmentShader: skyFragment,
      uniforms: { uTime: clock },
      side: T.BackSide,
      depthWrite: false,
      depthTest: false,
      toneMapped: false,
    }),
  );
  sky.name = 'Eclipse and smog';
  sky.frustumCulled = false;
  sky.renderOrder = -1000;
  group.add(sky);
  const material = new T.ShaderMaterial({
    vertexColors: true,
    vertexShader: cityVertex,
    fragmentShader: cityFragment,
    side: T.DoubleSide,
    toneMapped: false,
  });
  const opaque = new GeometryBatch(T),
    sources = [];
  buildCity(T, opaque, randomSource(0x816925), sources);
  const streets = new T.Mesh(opaque.geometry(), material);
  streets.name = 'Roofs, boiler works and exchange';
  group.add(streets);
  const billboard = artSigns(T);
  if (billboard) group.add(billboard);
  group.add(vapor(T, sources, clock));
  const ship = airship(T, material);
  const routes = [
    { x: 47, y: 19.8, z: -123, scale: 1.31, range: 18, rate: 0.023, phase: 0.72 },
    { x: -48, y: 27.6, z: -168, scale: 0.86, range: 16, rate: 0.034, phase: -1.28 },
    { x: 87, y: 31.7, z: -263, scale: 0.84, range: 26, rate: 0.021, phase: 2.65 },
  ];
  const ships = routes.map((r, i) => {
    const obj = i === 0 ? ship : ship.clone();
    obj.name = 'Copper airship ' + (i + 1);
    obj.scale.setScalar(r.scale);
    group.add(obj);
    return obj;
  });
  function update(_realDt, worldDt, _camera) {
    if (Number.isFinite(worldDt)) clock.value += Math.max(0, Math.min(worldDt, 0.5));
    routes.forEach((r, i) => {
      const t = clock.value * r.rate + r.phase,
        ship = ships[i];
      ship.position.set(
        r.x + Math.sin(t) * r.range,
        r.y + 0.32 * Math.sin(t * 2 + i),
        r.z + Math.cos(t) * 2.6,
      );
      ship.rotation.y = Math.cos(t) * 0.28 + (i === 1 ? Math.PI : 0);
      ship.rotation.z = 0.019 * Math.sin(t + 0.4);
    });
  }
  update(0, 0, null);
  return {
    update,
    dispose() {
      scene.remove(group);
      const geoms = new Set(),
        mats = new Set();
      group.traverse((o) => {
        if (o.geometry) geoms.add(o.geometry);
        if (o.material) mats.add(o.material);
      });
      for (const g of geoms) g.dispose();
      for (const m of mats) {
        if (m.map) m.map.dispose();
        m.dispose();
      }
    },
  };
}
