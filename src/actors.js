import * as T from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { fitFlowDial } from './flow-dial.js';

const ink = new T.MeshStandardMaterial({
  color: '#252834',
  metalness: 0.57,
  roughness: 0.62,
  flatShading: true,
});
const enamel = new T.MeshStandardMaterial({
  color: '#62464c',
  metalness: 0.4,
  roughness: 0.57,
  flatShading: true,
});
const brass = new T.MeshStandardMaterial({
  color: '#d39456',
  metalness: 0.44,
  roughness: 0.47,
  flatShading: true,
});
const bright = new T.MeshBasicMaterial({ color: '#ffc989', toneMapped: false });
const optic = new T.MeshBasicMaterial({ color: '#ff7259', toneMapped: false });
const cyan = new T.MeshBasicMaterial({ color: '#8df6de', toneMapped: false });
const bone = new T.MeshStandardMaterial({
  color: '#d2aa85',
  roughness: 0.62,
  metalness: 0.32,
  flatShading: true,
});
const rubber = new T.MeshStandardMaterial({ color: '#32313b', roughness: 0.88, flatShading: true });
const unitBox = new T.BoxGeometry(1, 1, 1),
  unitBall = new T.IcosahedronGeometry(1, 1);
function part(parent, geo, mat, pos, size = [1, 1, 1], rot = [0, 0, 0]) {
  const m = new T.Mesh(geo, mat);
  m.position.set(...pos);
  m.scale.set(...size);
  m.rotation.set(...rot);
  parent.add(m);
  return m;
}
const cub = (g, m, p, s, r) => part(g, unitBox, m, p, s, r);
const orb = (g, m, p, s) => part(g, unitBall, m, p, s);
const circle = (r, w, count = 32, arc = Math.PI * 2) => new T.TorusGeometry(r, w, 6, count, arc);
let glowTexture;
function glow(g, color, x, y, z, w, h, opacity) {
  if (!glowTexture) {
    const c = document.createElement('canvas');
    c.width = c.height = 64;
    const ctx = c.getContext('2d'),
      grad = ctx.createRadialGradient(32, 32, 0, 32, 32, 32);
    grad.addColorStop(0, 'white');
    grad.addColorStop(0.21, 'rgba(255,255,255,.68)');
    grad.addColorStop(0.6, 'rgba(255,255,255,.12)');
    grad.addColorStop(1, 'rgba(255,255,255,0)');
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, 64, 64);
    glowTexture = new T.CanvasTexture(c);
  }
  const m = new T.Sprite(
    new T.SpriteMaterial({
      map: glowTexture,
      color,
      transparent: true,
      opacity,
      depthWrite: false,
      blending: T.AdditiveBlending,
    }),
  );
  m.position.set(x, y, z);
  m.scale.set(w, h, 1);
  g.add(m);
  return m;
}
function strut(g, m, a, b, r) {
  const start = new T.Vector3(...a),
    end = new T.Vector3(...b),
    d = end.clone().sub(start);
  const ob = part(g, new T.CylinderGeometry(r, r, d.length(), 7), m, start.lerp(end, 0.5).toArray());
  ob.quaternion.setFromUnitVectors(new T.Vector3(0, 1, 0), d.normalize());
  return ob;
}
// Rigid metal fittings share one draw per material. Keep articulated parts independent.
function batchFittings(group, moving = []) {
  const buckets = new Map();
  for (const mesh of [...group.children]) {
    if (!mesh.isMesh || moving.includes(mesh)) continue;
    mesh.updateMatrix();
    const geo = mesh.geometry.index ? mesh.geometry.toNonIndexed() : mesh.geometry.clone();
    geo.applyMatrix4(mesh.matrix);
    if (!buckets.has(mesh.material)) buckets.set(mesh.material, []);
    buckets.get(mesh.material).push(geo);
    group.remove(mesh);
  }
  for (const [mat, geos] of buckets) {
    const merged = mergeGeometries(geos, false);
    const m = new T.Mesh(merged, mat);
    group.add(m);
    geos.forEach((g) => g.dispose());
  }
}
export function makeSentry(heavy = false) {
  const root = new T.Group(),
    attitude = new T.Group();
  root.add(attitude);
  const shell = heavy ? bone : enamel;
  orb(attitude, shell, [0, 0.04, 0], [0.67, 0.49, 0.59]);
  orb(attitude, ink, [0, 0.045, 0.292], [0.6, 0.43, 0.37]);
  part(attitude, circle(0.373, 0.076), brass, [0, 0.055, 0.49]);
  part(attitude, circle(0.264, 0.029), bright, [0, 0.055, 0.577]);
  const lens = orb(attitude, optic, [0, 0.052, 0.582], [0.247, 0.247, 0.129]);
  orb(attitude, ink, [0, 0.052, 0.695], [0.086, 0.145, 0.018]);
  orb(attitude, bright, [0, 0.052, 0.712], [0.033, 0.112, 0.013]);
  orb(attitude, bright, [-0.08, 0.118, 0.689], [0.046, 0.04, 0.012]);
  glow(attitude, '#ff8952', 0, 0.05, 0.68, 1.26, 1.26, 0.4);
  glow(attitude, '#ff9b61', 0, 0.05, 0.69, 1.72, 0.11, 0.44);
  for (let i = 0; i < 12; i++) {
    const a = (i * Math.PI) / 6,
      r = 0.322;
    const ix = Math.cos(a) * r,
      iy = 0.055 + Math.sin(a) * r;
    cub(attitude, i % 3 ? ink : bright, [ix, iy, 0.552], [0.023, 0.064, 0.022], [0, 0, a - Math.PI / 2]);
  }
  const rim = new T.Group();
  attitude.add(rim);
  for (let k = 0; k < 3; k++)
    part(
      rim,
      circle(0.694, 0.041, 20, 1.58),
      brass,
      [0, 0.035, 0.06],
      [1, 1, 1],
      [0.16, 0, (k * Math.PI * 2) / 3],
    );
  cub(attitude, ink, [0, 0.52, -0.05], [0.25, 0.12, 0.33]);
  strut(attitude, brass, [-0.1, 0.52, 0], [-0.21, 0.85, -0.14], 0.025);
  orb(attitude, cyan, [-0.21, 0.85, -0.14], [0.048, 0.048, 0.048]);
  for (const side of [-1, 1]) {
    cub(
      attitude,
      shell,
      [side * 0.78, 0.106, -0.03],
      [0.67, 0.12, 0.46],
      [0, -side * 0.21, side * 0.14],
    );
    cub(
      attitude,
      brass,
      [side * 0.81, 0.17, 0.14],
      [0.65, 0.044, 0.065],
      [0, -side * 0.21, side * 0.14],
    );
    part(
      attitude,
      new T.CylinderGeometry(0.185, 0.25, 0.46, 10),
      ink,
      [side * 1.03, 0.0, -0.07],
      [1, 1, 1],
      [Math.PI / 2, 0, 0],
    );
    part(attitude, circle(0.172, 0.035, 16), brass, [side * 1.03, 0.0, 0.17]);
    orb(attitude, bright, [side * 1.03, 0, 0.175], [0.1, 0.1, 0.034]);
    strut(attitude, ink, [side * 0.43, -0.18, -0.11], [side * 0.61, -0.68, 0.02], 0.047);
    strut(attitude, brass, [side * 0.61, -0.68, 0.02], [side * 0.74, -0.72, 0.17], 0.03);
    cub(attitude, ink, [side * 0.33, 0.16, -0.62], [0.12, 0.3, 0.63], [0.24, side * 0.25, 0]);
    for (let j = 0; j < 3; j++)
      cub(
        attitude,
        bone,
        [side * (0.6 + j * 0.13), 0.195, -0.04],
        [0.052, 0.027, 0.28],
        [0, -side * 0.21, side * 0.14],
      );
  }
  if (heavy) {
    part(attitude, circle(0.85, 0.043), bone, [0, 0.035, -0.08], [1, 1, 1], [0, 0.3, 0.15]);
    root.scale.setScalar(1.15);
  }
  // The translucent optical halo is the sentry's firing tell.
  const warn = new T.MeshBasicMaterial({
    color: '#ff8b63',
    transparent: true,
    opacity: 0,
    toneMapped: false,
    depthWrite: false,
  });
  const tell = part(attitude, circle(0.52, 0.022), warn, [0, 0.055, 0.64]);
  batchFittings(rim);
  batchFittings(attitude, [lens, tell]);
  root.traverse((o) => {
    if (o.isMesh && o.material.isMeshStandardMaterial) {
      o.castShadow = true;
      o.receiveShadow = true;
    }
  });
  return { root, attitude, rim, lens, tell, warn };
}
export function makeGauntlets() {
  const arms = new T.Group(),
    right = new T.Group(),
    left = new T.Group();
  arms.add(right, left);
  const sleeve = new T.MeshStandardMaterial({ color: '#58454e', roughness: 0.93, flatShading: true });
  const plate = new T.MeshStandardMaterial({
    color: '#b87546',
    metalness: 0.5,
    roughness: 0.49,
    flatShading: true,
  });
  function glove(hand, side) {
    orb(hand, sleeve, [0, -0.032, 0.18], [0.128, 0.11, 0.26]);
    part(
      hand,
      new T.CylinderGeometry(0.095, 0.12, 0.14, 10),
      rubber,
      [0, 0, -0.025],
      [1, 1, 1],
      [Math.PI / 2, 0, 0],
    );
    part(
      hand,
      new T.CylinderGeometry(0.104, 0.108, 0.046, 10),
      brass,
      [0, 0.002, -0.03],
      [1, 1, 1],
      [Math.PI / 2, 0, 0],
    );
    orb(hand, rubber, [0, 0.004, -0.14], [0.103, 0.077, 0.13]);
    for (let i = 0; i < 4; i++) {
      const x = side * (-0.06 + i * 0.037),
        reach = i === 0 || i === 3 ? 0.085 : 0.111;
      cub(hand, ink, [x, 0.02, -0.228], [0.031, 0.05, reach], [-0.38, 0, 0]);
      cub(hand, plate, [x, 0.046, -0.207], [0.027, 0.014, 0.045]);
    }
    orb(hand, rubber, [-side * 0.081, -0.015, -0.144], [0.041, 0.044, 0.081]);
  }

  function buildIssueEmitter(hand) {
    cub(hand, ink, [0, 0.075, -0.113], [0.152, 0.094, 0.31], [-0.06, 0, 0]);
    for (const x of [-0.067, 0.067]) {
      cub(hand, plate, [x, 0.116, -0.15], [0.046, 0.05, 0.266]);
      cub(hand, cyan, [x, 0.144, -0.187], [0.013, 0.007, 0.116]);
    }
    cub(hand, plate, [0, 0.126, -0.053], [0.112, 0.04, 0.112]);
    part(hand, new T.CylinderGeometry(0.049, 0.052, 0.016, 16), ink, [0, 0.15, -0.045]);
    part(hand, circle(0.04, 0.005, 16), brass, [0, 0.159, -0.045], [1, 1, 1], [Math.PI / 2, 0, 0]);
    for (let i = 0; i < 9; i++) {
      const a = (-0.85 + i * 0.215) * Math.PI;
      cub(
        hand,
        i > 6 ? optic : bone,
        [Math.sin(a) * 0.03, 0.159, -0.045 + Math.cos(a) * 0.03],
        [0.0023, 0.002, 0.008],
        [0, a, 0],
      );
    }
    cub(hand, bright, [0, 0.163, -0.05], [0.006, 0.007, 0.051], [0, 0.66, 0]);
    orb(hand, brass, [0, 0.165, -0.045], [0.008, 0.004, 0.008]);
    for (const x of [-0.057, 0.057])
      for (const z of [-0.26, -0.13, -0.062]) orb(hand, ink, [x, 0.15, z], [0.008, 0.005, 0.008]);
    for (let i = 0; i < 4; i++)
      cub(hand, rubber, [0, 0.071, 0.096 + i * 0.033], [0.181, 0.018, 0.014], [-0.1, 0, -0.07]);
    part(
      hand,
      new T.CylinderGeometry(0.045, 0.057, 0.108, 12),
      brass,
      [0, 0.1, -0.284],
      [1, 1, 1],
      [Math.PI / 2, 0, 0],
    );
    orb(hand, cyan, [0, 0.1, -0.341], [0.032, 0.03, 0.012]);
    for (let i = 0; i < 3; i++) cub(hand, brass, [0.087, 0.021, 0.049 + i * 0.033], [0.022, 0.1, 0.012]);
  }
  glove(right, 1);
  glove(left, -1);
  // Leather saddle and the two copper clamps carry the weight of the receiver on the glove.
  cub(right, rubber, [0, 0.043, -0.126], [0.153, 0.052, 0.284]);
  for (const z of [-0.024, -0.171]) {
    part(
      right,
      new T.CylinderGeometry(0.104, 0.105, 0.043, 12),
      rubber,
      [0, -0.007, z],
      [1, 1, 0.92],
      [Math.PI / 2, 0, 0],
    );
    for (const side of [-1, 1]) {
      cub(right, brass, [side * 0.087, 0.038, z], [0.013, 0.059, 0.026], [0, 0, -side * 0.21]);
    }
  }
  const issueEmitter = new T.Group();
  issueEmitter.name = 'Standard field emitter';
  buildIssueEmitter(issueEmitter);
  batchFittings(issueEmitter);
  right.add(issueEmitter);
  batchFittings(right);
  batchFittings(left);
  const aperture = new T.Group();
  aperture.name = 'Quartz aperture';
  aperture.position.set(0, 0.1, -0.343);
  right.add(aperture);
  const corona = glow(aperture, '#98ffe1', 0, 0, 0, 0.09, 0.09, 0);
  const luminousSurfaces = [];
  let modelRequest, updateDial;

  const rail = new T.Group();
  rail.name = 'Nacre induction railgun';
  right.add(rail);
  cub(rail, ink, [0, 0.062, -0.435], [0.156, 0.12, 0.32]);
  cub(rail, enamel, [0, 0.015, -0.443], [0.18, 0.055, 0.28], [0.045, 0, 0]);
  for (const side of [-1, 1]) {
    cub(rail, plate, [side * 0.073, 0.091, -0.585], [0.048, 0.074, 0.46]);
    cub(rail, ink, [side * 0.076, 0.135, -0.613], [0.044, 0.026, 0.405]);
    cub(rail, cyan, [side * 0.052, 0.141, -0.616], [0.012, 0.012, 0.399]);
    cub(rail, brass, [side * 0.071, 0.102, -0.812], [0.056, 0.079, 0.044]);
    for (let i = 0; i < 4; i++)
      cub(
        rail,
        brass,
        [side * 0.093, 0.092, -0.387 - i * 0.049],
        [0.028, 0.09, 0.015],
        [0, 0, side * 0.13],
      );
  }
  cub(rail, rubber, [0, 0.029, -0.722], [0.138, 0.042, 0.039]);
  batchFittings(rail);
  const indicators = Array.from({ length: 5 }, (_, i) =>
    cub(rail, cyan, [0.079, 0.148, -0.35 - i * 0.036], [0.024, 0.009, 0.019]),
  );
  const railMuzzle = new T.Group();
  railMuzzle.name = 'Railgun muzzle';
  railMuzzle.position.set(0, 0.113, -0.828);
  rail.add(railMuzzle);
  const railFlash = glow(railMuzzle, '#b4fff4', 0, 0, 0, 0.22, 0.22, 0);
  const field = new T.Group();
  field.name = 'Wrist shield projector';
  field.position.set(0, 0.11, -0.19);
  field.rotation.x = -0.25;
  left.add(field);
  const fieldPaint = new T.MeshBasicMaterial({
    color: '#86e6ed',
    transparent: true,
    opacity: 0.82,
    depthWrite: false,
    toneMapped: false,
  });
  for (let i = 0; i < 3; i++)
    part(field, circle(0.145, 0.004, 28, 1.63), fieldPaint, [0, 0, 0], [1, 1, 1], [0, 0, i * 2.094]);
  part(field, circle(0.065, 0.006), fieldPaint, [0, 0, -0.018]);
  field.visible = rail.visible = false;

  function fitReceiver() {
    if (modelRequest) return;
    // Begin the run immediately with the standard emitter. Swap only after the GLB and all
    // its embedded textures have decoded; a subsequent run can retry a transient failure.
    modelRequest = import('three/addons/loaders/GLTFLoader.js')
      .then(({ GLTFLoader }) =>
        new GLTFLoader().loadAsync(new URL('./assets/vesper-receiver.glb', import.meta.url).href),
      )
      .then(({ scene }) => {
        scene.name = 'Vesper phase receiver';
        scene.traverse((part) => {
          if (part.isMesh && part.material.emissiveMap) luminousSurfaces.push(part.material);
        });
        updateDial = fitFlowDial(scene);
        right.add(scene);
        aperture.position.set(0.0015, 0.138, -0.31);
        issueEmitter.visible = false;
      })
      .catch((error) => {
        modelRequest = null;
        console.warn('Standard emitter active while the receiver is unavailable.', error);
      });
  }

  function illuminate(charged, recoil, t, flow, dt) {
    updateDial?.(flow, dt);
    const breathing = 0.5 + 0.5 * Math.sin(t * 4.9);
    for (const material of luminousSurfaces) {
      material.emissiveIntensity = 0.4 + (charged ? 1.36 + breathing * 0.55 : 0) + recoil * 1.15;
    }
    corona.material.opacity = (charged ? 0.24 + breathing * 0.17 : 0) + recoil * 0.56;
    corona.visible = corona.material.opacity > 0.015;
  }

  function showLoadout(combat, ready, guarding, parrying, recoil, t) {
    rail.visible = combat;
    for (let i = 0; i < indicators.length; i++)
      indicators[i].material = ready >= (i + 1) / indicators.length ? cyan : ink;
    railFlash.material.opacity = recoil * 0.88;
    railFlash.visible = recoil > 0.02;
    field.visible = combat && (guarding || parrying);
    if (field.visible) {
      field.rotation.z = t * 0.48;
      field.scale.setScalar(parrying ? 1.35 : 1);
      fieldPaint.color.set(parrying ? '#ffdeb1' : '#82ede5');
    }
  }
  return { arms, right, left, aperture, railMuzzle, fitReceiver, illuminate, showLoadout };
}

export function createActors(scene) {
  const actors = Array.from({ length: 5 }, (_, i) => makeSentry(i === 4));
  actors.forEach((a, i) => {
    a.root.name = 'Patrol sentry ' + (i + 1);
    scene.add(a.root);
  });
  const rays = [],
    fragments = [],
    projectiles = new Map();
  const beamMat = new T.MeshBasicMaterial({ color: '#a7ffeb', toneMapped: false });
  const glowMat = new T.MeshBasicMaterial({ color: '#e55447', toneMapped: false });
  const trailMat = new T.MeshBasicMaterial({ color: '#ff714d', toneMapped: false });
  const boltGeo = new T.SphereGeometry(0.13, 8, 6),
    boltTrail = new T.CylinderGeometry(0.039, 0.012, 1.45, 6);
  const rayGeo = new T.CylinderGeometry(1, 1, 1, 6),
    shardGeo = new T.TetrahedronGeometry(0.13);
  const axis = new T.Vector3(0, 1, 0);
  const rocketShape = new T.Group();
  rocketShape.name = 'Homing rocket';
  part(rocketShape, new T.CylinderGeometry(0.075, 0.091, 0.54, 8), bone, [0, 0, 0]);
  part(rocketShape, new T.ConeGeometry(0.078, 0.23, 8), brass, [0, 0.37, 0]);
  for (const a of [0, Math.PI / 2]) cub(rocketShape, ink, [0, -0.18, 0], [0.29, 0.15, 0.032], [0, a, 0]);
  const flame = new T.MeshBasicMaterial({ color: '#ff9a51', toneMapped: false });
  orb(rocketShape, flame, [0, -0.56, 0], [0.073, 0.36, 0.073]);
  glow(rocketShape, '#ff914b', 0, -0.38, 0, 0.58, 0.58, 0.75);
  const beamHalo = new T.MeshBasicMaterial({
    color: '#36b8ad',
    transparent: true,
    opacity: 0.32,
    depthWrite: false,
    blending: T.AdditiveBlending,
  });
  const boltRing = circle(0.2, 0.019, 12),
    clockBand = circle(0.3, 0.032, 24),
    clockRim = circle(0.24, 0.025, 24);
  function ray(a, b, width, mat, time) {
    const d = b.clone().sub(a);
    if (d.lengthSq() < 0.0001) return;
    const m = new T.Mesh(rayGeo, mat);
    m.name = 'Railgun tracer';
    m.position.copy(a).lerp(b, 0.5);
    m.scale.set(width, d.length(), width);
    m.quaternion.setFromUnitVectors(axis, d.normalize());
    scene.add(m);
    rays.push({ m, t: time, total: time, width });
  }
  function burst(p, n, power) {
    for (let i = 0; i < n; i++) {
      const m = new T.Mesh(shardGeo, [brass, bright, ink, cyan, optic][i % 5]);
      m.position.copy(p);
      m.scale.setScalar(0.24 + Math.random() * (power ? 2.2 : 0.87));
      m.rotation.set(Math.random() * 3, Math.random() * 3, Math.random() * 3);
      scene.add(m);
      fragments.push({
        m,
        v: new T.Vector3((Math.random() - 0.5) * 9, Math.random() * 5 - 1, (Math.random() - 0.5) * 9),
        t: 0.9 + Math.random() * 0.7,
      });
    }
  }
  return {
    trigger(kind, arg, muzzle) {
      if (kind === 'shot') {
        ray(
          muzzle,
          arg.end,
          arg.charged || arg.onBeat ? 0.063 : 0.041,
          arg.charged || arg.onBeat ? bright : beamMat,
          0.2,
        );
        ray(muzzle, arg.end, arg.charged ? 0.15 : 0.11, beamHalo, 0.29);
        for (const impact of arg.impacts) burst(impact, 6, false);
      } else if (kind === 'break') burst(arg.pos, 22, true);
      else if (kind === 'rocketImpact') burst(arg, 13, false);
      else if (kind === 'catch') burst(arg, 8, false);
      else if (kind === 'coreBreak') burst(arg, 46, true);
      else if (kind === 'restart' || kind === 'start' || kind === 'zone') {
        for (const r of [...rays, ...fragments]) scene.remove(r.m);
        for (const mesh of projectiles.values()) scene.remove(mesh);
        projectiles.clear();
        rays.length = 0;
        fragments.length = 0;
      }
    },
    update(dt, wd, run, cam, t) {
      actors.forEach((a, i) => {
        const e = run.enemies[i];
        a.root.visible = run.zone === 'roofs' && e.health > 0;
        if (!a.root.visible) return;
        a.root.position.copy(e.pos);
        a.root.lookAt(cam.position);
        a.attitude.rotation.z = Math.sin(e.clock * 1.4 + i) * 0.1;
        a.rim.rotation.z = e.clock * 1.06 + i;
        const telegraph = e.aggro && e.timer < 0.94;
        a.warn.opacity = telegraph ? 0.52 + (1 - e.timer / 0.94) * 0.44 : 0;
        a.tell.scale.setScalar(telegraph ? 0.6 + e.timer * 0.9 : 1);
        a.lens.material = e.flash > 0 ? cyan : telegraph ? bright : optic;
      });
      const active = new Set();
      for (const b of run.bolts) {
        active.add(b.id);
        let group = projectiles.get(b.id);
        if (!group) {
          group = new T.Group();
          group.name = b.core ? 'Heir clock pulse' : 'Hostile pulse';
          part(group, boltGeo, bright, [0, 0, 0]);
          part(group, boltTrail, trailMat, [0, -0.7, 0]);
          part(group, boltRing, glowMat, [0, -0.11, 0], [1, 1, 1], [Math.PI / 2, 0, 0]);
          if (b.core || b.overload) {
            part(group, clockBand, brass, [0, 0, 0], [1, 1, 1], [Math.PI / 2, 0, 0]);
            part(group, clockRim, bright, [0, 0, 0]);
            if (b.overload)
              part(group, clockBand, bright, [0, 0, 0], [1.5, 1.5, 1.5], [0.7, 0.3, 0]).name =
                'Overload halo';
            group.scale.setScalar(b.overload ? 1.85 : 1.35);
          }
          group.quaternion.setFromUnitVectors(axis, b.dir);
          projectiles.set(b.id, group);
          scene.add(group);
        }
        group.position.copy(b.pos);
      }
      for (const rocket of run.rockets) {
        active.add(rocket.id);
        let mesh = projectiles.get(rocket.id);
        if (!mesh) {
          mesh = rocketShape.clone();
          projectiles.set(rocket.id, mesh);
          scene.add(mesh);
        }
        mesh.position.copy(rocket.pos);
        mesh.quaternion.setFromUnitVectors(axis, rocket.dir);
      }
      for (const [id, g] of projectiles)
        if (!active.has(id)) {
          scene.remove(g);
          projectiles.delete(id);
        }
      for (let i = rays.length - 1; i >= 0; i--) {
        const v = rays[i];
        v.t -= dt;
        v.m.scale.x = v.m.scale.z = v.width * Math.max(0.02, v.t / v.total);
        if (v.t <= 0) {
          scene.remove(v.m);
          rays.splice(i, 1);
        }
      }
      for (let i = fragments.length - 1; i >= 0; i--) {
        const v = fragments[i];
        v.t -= Math.abs(wd);
        v.v.y -= 8.8 * Math.abs(wd);
        v.m.position.addScaledVector(v.v, Math.abs(wd));
        v.m.rotation.x += wd * 3;
        v.m.rotation.z += wd * 2.9;
        if (v.t <= 0) {
          scene.remove(v.m);
          fragments.splice(i, 1);
        }
      }
    },
  };
}
