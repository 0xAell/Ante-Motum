import * as T from 'three';
import { bench, heart, jumpGate, printer, returnGate } from './course.js';
import {
  clockFace,
  drawingTexture,
  face,
  hoop,
  Kit,
  labelTexture,
  makeHand,
  texture,
} from './foundry-art.js';

const copper = '#b47751',
  black = '#1e2a2c',
  cream = '#d3cbb2',
  steel = '#536462',
  mint = '#99e9d7',
  red = '#ae503a';
function room(bg, sky, floor) {
  const scene = new T.Scene();
  scene.background = new T.Color(bg);
  scene.fog = new T.FogExp2(bg, 0.022);
  const hemi = new T.HemisphereLight(sky, floor, 1.8);
  const side = new T.DirectionalLight('#ffc69a', 2.1);
  side.position.set(-4, 8, 5);
  scene.add(hemi, side);
  return scene;
}
function localLight(scene, x, y, z, color, power, distance) {
  const l = new T.PointLight(color, power, distance, 2);
  l.position.set(x, y, z);
  scene.add(l);
  return l;
}
let shadowMap;
function contactShadow(scene, x, z, width, depth) {
  shadowMap ??= texture(128, 128, (c, w, h) => {
    const fade = c.createRadialGradient(w / 2, h / 2, 9, w / 2, h / 2, 64);
    fade.addColorStop(0, 'rgba(12,19,18,.70)');
    fade.addColorStop(0.55, 'rgba(12,19,18,.42)');
    fade.addColorStop(1, 'rgba(12,19,18,0)');
    c.fillStyle = fade;
    c.fillRect(0, 0, w, h);
  });
  const shadow = new T.Mesh(
    new T.PlaneGeometry(width, depth),
    new T.MeshBasicMaterial({
      map: shadowMap,
      transparent: true,
      depthWrite: false,
      toneMapped: false,
    }),
  );
  shadow.rotation.x = -Math.PI / 2;
  shadow.position.set(x, 0.027, z);
  scene.add(shadow);
}
function portal(scene, point, label, scale = 1) {
  const root = new T.Group();
  root.position.set(point.x, 1.77, point.z);
  root.scale.setScalar(scale);
  scene.add(root);
  const k = new Kit(root);
  hoop(root, 0, 0, 0, 1.78, 0.17, black);
  hoop(root, 0, 0, 0.09, 1.68, 0.07, copper);
  const rim = hoop(root, 0, 0, 0.14, 1.56, 0.033, mint, true);
  const rotors = new T.Group();
  root.add(rotors);
  const moving = new Kit(rotors);
  for (let i = 0; i < 20; i++) {
    const a = (i * Math.PI) / 10,
      x = Math.sin(a),
      y = Math.cos(a);
    k.box(x * 1.83, y * 1.83, 0, 0.19, 0.34, 0.42, i % 5 ? steel : copper, false, [0, 0, -a]);
    moving.box(x * 1.52, y * 1.52, 0.15, 0.04, i % 5 === 0 ? 0.21 : 0.082, 0.04, '#e3bb85', true, [
      0,
      0,
      -a,
    ]);
  }
  for (const x of [-1.9, 1.9]) {
    k.box(x, -0.02, 0, 0.19, 3.65, 0.55, black);
    k.box(x, -0.15, 0.3, 0.065, 2.05, 0.035, copper);
  }
  k.box(0, 2.26, 0.01, 3.13, 0.67, 0.4, black);
  face(
    root,
    0,
    2.26,
    0.22,
    2.99,
    0.56,
    labelTexture('NACRE / TRANSIT', label, 'STAND INSIDE THE RING', mint),
  );
  k.finish();
  moving.finish();
  return { root, rotors, rim };
}

export function createFoundry() {
  const scene = room('#455653', '#e3f1da', '#554d41'),
    k = new Kit(scene);
  const W = 7.4,
    back = -10,
    front = 9;
  k.box(0, -0.19, -0.5, W * 2, 0.34, 19, '#717970');
  for (let x = -7; x < 8; x += 1.5) k.box(x, 0.004, -0.5, 0.018, 0.008, 19, '#444f4d');
  for (let z = -9.5; z < 9; z += 1.5) k.box(0, 0.004, z, W * 2, 0.009, 0.018, '#475452');
  for (const x of [-1.35, 1.35])
    for (let z = 6.7; z > -7.4; z -= 1.05) k.box(x, 0.013, z, 0.07, 0.012, 0.63, '#d3ac68');
  for (const side of [-1, 1]) {
    k.box(side * W, 2.85, -0.5, 0.25, 5.7, 19, '#87978d');
    k.box(side * (W - 0.15), 0.78, -0.5, 0.07, 1.55, 19, '#445852');
    k.box(side * (W - 0.2), 1.61, -0.5, 0.07, 0.085, 19, copper);
    for (let z = -8.6; z < 9; z += 2.65) {
      k.box(side * (W - 0.2), 3.35, z, 0.25, 4.8, 0.17, steel);
      k.box(side * (W - 0.35), 4.8, z, 0.4, 0.6, 0.6, black);
    }
  }
  for (const z of [back, front]) {
    k.box(0, 2.85, z, 15, 5.7, 0.25, '#82928a');
    k.box(0, 0.76, z + (z === back ? 0.14 : -0.14), 15, 1.5, 0.1, '#415951');
  }
  k.box(0, 5.85, -0.5, 15, 0.28, 19, '#637470');
  for (let z = -8.5; z < 9; z += 3.2) {
    k.box(0, 5.47, z, 14.8, 0.22, 0.24, steel);
    for (const x of [-3.8, 3.8]) {
      k.box(x, 5.28, z, 3.4, 0.15, 0.41, black);
      k.box(x, 5.18, z, 3.12, 0.055, 0.24, '#d2ece0', true);
    }
  }
  for (const x of [6.0, 6.3, 6.6]) k.pipe([x, 5.13, -9.6], [x, 5.13, 8.6], 0.09, copper);
  // Late-shift office windows. Each light is an occupied floor across the yard.
  const windowMap = texture(768, 320, (c, w, h) => {
    const grad = c.createLinearGradient(0, 0, 0, h);
    grad.addColorStop(0, '#31434a');
    grad.addColorStop(1, '#d9a87e');
    c.fillStyle = grad;
    c.fillRect(0, 0, w, h);
    for (let i = 0; i < 20; i++) {
      const x = i * 42,
        top = 48 + Math.abs(Math.sin(i * 4.2)) * 132;
      c.fillStyle = i % 2 ? '#465154' : '#535b59';
      c.fillRect(x, top, 39, h - top);
      c.fillStyle = '#b6d2ba';
      for (let y = top + 9; y < h; y += 14)
        for (let j = 0; j < 3; j++)
          if ((i + j + Math.floor(y)) % 4 === 0) c.fillRect(x + 3 + j * 11, y, 6, 3);
    }
  });
  for (const z of [-5.2, 2.1]) {
    face(scene, 7.23, 3.05, z, 5.4, 2.0, windowMap, [0, -Math.PI / 2, 0]);
    for (let i = -2; i <= 2; i++) k.box(7.15, 3.05, z + i * 1.28, 0.1, 2.05, 0.07, steel);
    k.box(7.12, 3.04, z, 0.1, 0.065, 5.5, steel);
  }
  const documents = drawingTexture(),
    voided = drawingTexture('void');
  k.box(-4.33, 3.26, -9.77, 4.9, 2.52, 0.2, black);
  const dispatch = face(
    scene,
    -4.33,
    3.26,
    -9.64,
    4.64,
    2.28,
    labelTexture('NACRE INDUSTRIES / 2026', 'RECEIVING', 'LATE SHIFT  /  DRAWING OFFICE', '#d2ebd4'),
  );
  const releaseSign = labelTexture(
    'NACRE INDUSTRIES / 2026',
    'DAY SHIFT',
    'WORK ORDER CLOSED',
    '#d2ebd4',
  );
  const incomingSign = dispatch.material.map;
  // The night-shift exit and archives stay put when the courier returns to this room.
  k.box(4.77, 1.62, -9.79, 2.22, 3.24, 0.24, black);
  k.box(4.77, 1.53, -9.62, 1.92, 3.03, 0.1, '#536a61');
  k.box(4.77, 2.3, -9.55, 1.26, 0.59, 0.045, '#283d3c');
  for (let i = 0; i < 6; i++) k.box(4.21 + i * 0.22, 2.3, -9.51, 0.035, 0.59, 0.035, steel);
  k.box(4.12, 1.2, -9.47, 0.28, 0.06, 0.1, copper);
  const wallClock = clockFace(0.5);
  wallClock.position.set(4.77, 3.99, -9.6);
  scene.add(wallClock);
  hoop(scene, 4.77, 3.99, -9.6, 0.52, 0.054, black);
  const secondHand = new T.Group();
  secondHand.position.set(4.77, 3.99, -9.54);
  scene.add(secondHand);
  const handKit = new Kit(secondHand);
  handKit.box(0, 0.17, 0, 0.031, 0.48, 0.025, '#4d332a', true);
  handKit.rod(0, 0, 0.025, 0.041, 0.032, copper, [Math.PI / 2, 0, 0]);
  handKit.finish();
  k.box(4.9, 4.05, -9.55, 0.26, 0.034, 0.018, black, false, [0, 0, 0.4]);
  // Copper mail trunks carry signed orders into Receiving above the player's head.
  for (const [y, r] of [
    [3.94, 0.1],
    [4.22, 0.065],
  ]) {
    k.pipe([-7.02, y, 8.8], [-7.02, y, -8.94], r, copper);
    for (let z = -8.2; z < 8.5; z += 1.47)
      k.rod(-7.02, y, z, r * 1.32, 0.085, black, [Math.PI / 2, 0, 0]);
    k.pipe([-7.02, y, -8.94], [-4.9, y, -8.94], r, copper);
  }
  for (let i = 0; i < 5; i++) {
    const x = -3.37 + i * 0.55;
    k.box(x, 1.4, -9.63, 0.53, 2.7, 0.32, steel);
    for (let j = 0; j < 5; j++) {
      k.box(x, 0.39 + j * 0.49, -9.442, 0.46, 0.43, 0.049, j % 2 ? '#52665d' : '#596e68');
      k.box(x, 0.43 + j * 0.49, -9.405, 0.13, 0.035, 0.042, copper);
      k.box(x, 0.32 + j * 0.49, -9.413, 0.13, 0.047, 0.025, cream);
    }
  }
  // A miniature on the assembly bed makes the changed state of 2026 visible on return.
  const model = makeHand();
  model.root.scale.setScalar(0.65);
  model.root.rotation.z = Math.PI;
  model.root.position.set(-5.66, 2.02, -6.95);
  scene.add(model.root);
  const optic = new T.Group();
  optic.position.set(-4.92, 1.52, -6.23);
  scene.add(optic);
  const lensKit = new Kit(optic);
  lensKit.rod(0, 0, 0, 0.23, 0.23, black, [Math.PI / 2, 0, 0]);
  lensKit.rod(0, 0, 0.13, 0.16, 0.032, '#77b4ac', [Math.PI / 2, 0, 0], true);
  lensKit.finish();
  hoop(optic, 0, 0, 0.14, 0.2, 0.034, copper);
  k.box(-5.66, 0.59, -7, 2.55, 1.16, 2.94, steel);
  k.box(-5.66, 1.23, -7, 2.65, 0.15, 3.0, black);
  for (const dx of [-1.12, 1.12])
    for (const dz of [-1.25, 1.25]) k.box(-5.66 + dx, 2.37, -7 + dz, 0.08, 2.25, 0.08, copper);
  k.box(-5.66, 3.54, -7, 2.53, 0.16, 2.86, black);
  k.box(-5.66, 3.44, -7, 1.5, 0.07, 1.45, '#efc18e', true);
  face(
    scene,
    -5.66,
    0.8,
    -5.51,
    2.26,
    0.51,
    labelTexture('ASSEMBLY BED', 'H–01', 'PROTOTYPE / LEFT HAND'),
  );
  function desk(p) {
    k.box(p.x, 1.03, p.z, 2.95, 0.18, 1.37, '#c1beaa');
    k.box(p.x, 0.92, p.z, 2.83, 0.11, 1.24, black);
    for (const x of [-1.2, 1.2])
      for (const z of [-0.52, 0.52]) k.box(p.x + x, 0.49, p.z + z, 0.1, 0.98, 0.1, steel);
    contactShadow(scene, p.x, p.z, 4.3, 2.45);
  }
  contactShadow(scene, -5.66, -7, 3.65, 4.05);
  desk(printer);
  desk(bench);
  const px = printer.x,
    pz = printer.z;
  k.box(px, 1.37, pz, 1.7, 0.5, 0.84, cream);
  k.box(px, 1.6, pz - 0.1, 1.64, 0.21, 0.62, '#79847a');
  k.box(px, 1.66, pz + 0.17, 1.13, 0.065, 0.13, black);
  // A fanfold stack and its green and red feed lamps flank the moving carriage.
  for (let i = 0; i < 7; i++)
    k.box(px + 1.03, 1.15 + i * 0.016, pz + 0.03, 0.36, 0.013, 0.57, i % 2 ? '#d4c9a0' : '#b6b091');
  k.box(px + 0.635, 1.59, pz + 0.263, 0.08, 0.038, 0.028, '#8cdbac', true);
  k.box(px + 0.749, 1.59, pz + 0.263, 0.057, 0.038, 0.028, '#bb6948', true);
  for (let i = 0; i < 7; i++) k.box(px - 0.64 + i * 0.18, 1.43, pz + 0.429, 0.11, 0.04, 0.015, steel);
  const carriage = new T.Group();
  carriage.position.set(px, 1.65, pz + 0.13);
  scene.add(carriage);
  const ck = new Kit(carriage);
  ck.box(0, 0.05, 0, 0.22, 0.15, 0.19, black);
  ck.finish();
  const sheet = face(scene, px, 1.92, pz - 0.02, 0.96, 0.93, documents, [-0.28, 0, 0]);
  sheet.name = 'Foundry printer sheet';
  face(
    scene,
    px,
    0.78,
    pz + 0.71,
    2.23,
    0.46,
    labelTexture('NACRE / DRAWING OFFICE', 'LINE PRINTER', 'EXTERNAL ORDERS'),
  );
  const cradle = new T.Group();
  cradle.position.set(bench.x, 1.18, bench.z);
  scene.add(cradle);
  const wk = new Kit(cradle);
  wk.box(0, 0.05, 0, 1.05, 0.11, 0.75, black);
  wk.box(0, 0.18, 0, 0.56, 0.25, 0.44, red);
  wk.rod(0, 0.34, 0.035, 0.21, 0.1, copper);
  wk.rod(0, 0.4, 0.035, 0.17, 0.028, cream);
  wk.box(0.034, 0.42, 0.04, 0.03, 0.015, 0.23, black, false, [0, 0.34, 0]);
  wk.rod(0, 0.22, -0.29, 0.08, 0.35, mint, [Math.PI / 2, 0, 0], true);
  wk.finish();
  face(
    scene,
    bench.x,
    0.78,
    bench.z + 0.71,
    2.25,
    0.46,
    labelTexture('TEMPORAL LAB', 'TIMEPIECE', 'FIELD ISSUE / 01', mint),
  );
  const gate = portal(scene, jumpGate, '2189');
  const warm = localLight(scene, -4, 3.3, -2.5, '#ffad6c', 47, 11);
  localLight(scene, 3, 3, -5, '#a6dfd2', 38, 12);
  k.finish();
  return {
    scene,
    update(run, t) {
      const home = run.zone === 'return';
      model.root.visible = optic.visible = !home;
      cradle.visible = !run.equipped;
      secondHand.rotation.z = (-Math.floor(t) * Math.PI) / 30;
      sheet.material.map = home ? voided : documents;
      dispatch.material.map = home ? releaseSign : incomingSign;
      const printing = !home && run.introStep === 0;
      sheet.position.y = 1.96 + (printing ? Math.floor((t * 5) % 7) * 0.028 : 0.17);
      carriage.position.x = px + (printing ? Math.sin(t * 12) * 0.47 : 0);
      gate.rotors.rotation.z = run.equipped && !home ? t * 0.55 : 0;
      gate.rim.material.color.set(home ? '#6c8179' : run.equipped ? '#9dffe0' : '#725846');
      warm.color.set(home ? '#ffe9b0' : '#ffab70');
      warm.intensity = home ? 94 : 47;
    },
  };
}

export function createChamber() {
  const scene = room('#171e25', '#9cbcc0', '#453026'),
    k = new Kit(scene);
  k.box(0, -0.21, 0, 18.8, 0.42, 22, '#303d40');
  for (let z = -10; z < 11; z += 1.12) {
    k.box(0, 0.012, z, 18.7, 0.02, 0.04, black);
    for (const x of [-3.1, 3.1]) k.box(x, 0.025, z, 0.08, 0.025, 0.58, '#9bcbbc', true);
  }
  for (const side of [-1, 1]) {
    k.box(side * 9.4, 6.7, 0, 0.45, 13.4, 22, '#253238');
    for (let z = -9.6; z < 11; z += 3.2) {
      k.box(side * 8.95, 4.2, z, 0.84, 8.4, 0.84, steel);
      k.pipe([side * 9, 7.8, z], [side * 5.9, 11.0, z], 0.26, black);
      k.box(side * 8.47, 3.7, z, 0.06, 4.7, 0.18, '#d58a53', true);
    }
    for (let i = 0; i < 5; i++)
      k.pipe(
        [side * (8.24 + i * 0.16), 0.55 + i * 0.095, -10.7],
        [side * (8.24 + i * 0.16), 0.55 + i * 0.095, 10.7],
        0.085,
        copper,
      );
  }
  for (const z of [-11, 11]) k.box(0, 6.6, z, 19, 13.2, 0.34, '#263039');
  k.box(0, 12.7, 0, 19, 0.5, 22, '#253039');
  for (let i = -4; i <= 4; i++) {
    k.box(i * 1.77, 5.2, -10.7, 0.88, 10, 0.39, black);
    for (let y = 1; y < 10; y += 1.12)
      k.box(i * 1.77, y, -10.45, 0.51, 0.09, 0.07, i % 2 ? '#d08055' : '#72b5b1', true);
  }
  for (const x of [-3.7, 3.7]) {
    k.rod(x, 4.1, -7.8, 0.35, 8.2, black);
    for (let y = 0.4; y < 8; y += 0.6) k.rod(x, y, -7.8, 0.39, 0.08, copper);
    k.pipe([x, 8.1, -7.8], [Math.sign(x) * 0.7, 9.2, -7.7], 0.19, steel);
  }
  k.box(0, 0.33, -7.2, 5.3, 0.68, 3.65, black);
  k.box(0, 0.74, -7.2, 5.3, 0.12, 3.65, copper);
  const machine = makeHand();
  machine.root.name = 'Heir clock hand';
  machine.root.scale.setScalar(1.75);
  scene.add(machine.root);
  for (let i = -3; i <= 3; i++) {
    const dx = i * 0.17;
    k.pipe([dx, 6.62, -7.3], [i * 0.24, 9.35, -7.48], 0.06, i % 2 ? copper : black);
    k.pipe([i * 0.24, 9.35, -7.48], [i * 0.65, 12.5, -8.7], 0.07, black);
  }
  const seals = Array.from({ length: 3 }, (_, i) => {
    const ring = hoop(
      scene,
      heart.x,
      heart.y,
      -7.36 - i * 0.22,
      2.3 + i * 0.69,
      0.052 + i * 0.012,
      i === 1 ? '#f3c386' : '#e77c45',
      true,
    );
    ring.name = 'Clock seal ' + (i + 1);
    return ring;
  });
  const sign = face(
    scene,
    -4.25,
    3.4,
    -10.19,
    3.5,
    1.12,
    labelTexture('VESPER / BELOW THE EXCHANGE', 'CLOCK ROOM', 'HEIR / LOCAL MASTER'),
  );
  sign.rotation.y = 0.12;
  const gate = portal(scene, returnGate, '2026', 0.85);
  const heat = localLight(scene, 0, 4.5, -4.8, '#ff8957', 125, 15);
  localLight(scene, 4.9, 3, -2.8, '#8edbc9', 48, 13);
  k.finish();
  return {
    scene,
    update(run, t) {
      const dead = run.coreDestroyed;
      machine.root.position.set(0, heart.y - 0.15 + (dead ? -0.58 : Math.sin(t * 0.85) * 0.065), -7.2);
      machine.root.rotation.z = Math.PI + (dead ? -0.13 : Math.sin(t * 0.29) * 0.018);
      machine.needle.rotation.z = dead ? -0.94 : -t * 2.3;
      machine.eye.material.color.set(dead ? '#4a4941' : run.seals ? '#ffebc4' : '#b1ffe7');
      heat.intensity = dead ? 10 : run.seals ? 108 + 12 * Math.sin(t * 3) : 135;
      seals.forEach((r, i) => {
        r.visible = i < run.seals && !dead;
        r.rotation.set(0.11 * Math.sin(t * 0.42 + i), 0.16 * Math.cos(t * 0.5 + i), t * 0.12);
      });
      gate.rim.material.color.set(dead ? '#abffe0' : '#695b51');
      gate.rotors.rotation.z = dead ? t * 0.65 : 0;
    },
  };
}
