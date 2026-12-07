import * as T from 'three';

const cube = new T.BoxGeometry(1, 1, 1);
const roll = new T.CylinderGeometry(0.5, 0.5, 1, 24);
const paint = new T.MeshStandardMaterial({ roughness: 0.59, metalness: 0.38 });
const lamp = new T.MeshBasicMaterial({ toneMapped: false });
const whiteMetal = '#ccc7ab',
  brass = '#bd8450',
  iron = '#29353a',
  rust = '#9e5135';
const axis = new T.Vector3(0, 1, 0);

// One instance batch per shape and finish, including the fingers and the factory fixtures.
export class Kit {
  constructor(group) {
    this.group = group;
    this.batches = new Map();
  }
  piece(geometry, position, scale, color, glow = false, rotation = [0, 0, 0]) {
    const material = glow ? lamp : paint,
      key = geometry.uuid + material.uuid;
    if (!this.batches.has(key)) this.batches.set(key, { geometry, material, items: [] });
    const quaternion = rotation.isQuaternion
      ? rotation
      : new T.Quaternion().setFromEuler(new T.Euler(...rotation));
    const matrix = new T.Matrix4().compose(
      new T.Vector3(...position),
      quaternion,
      new T.Vector3(...scale),
    );
    this.batches.get(key).items.push([matrix, new T.Color(color)]);
  }
  box(x, y, z, w, h, d, c, glow = false, rot) {
    this.piece(cube, [x, y, z], [w, h, d], c, glow, rot);
  }
  rod(x, y, z, radius, height, c, rot, glow = false) {
    this.piece(roll, [x, y, z], [radius * 2, height, radius * 2], c, glow, rot);
  }
  pipe(a, b, radius, color, glow = false) {
    const from = new T.Vector3(...a),
      to = new T.Vector3(...b),
      d = to.clone().sub(from);
    this.piece(
      roll,
      from.lerp(to, 0.5).toArray(),
      [radius * 2, d.length(), radius * 2],
      color,
      glow,
      new T.Quaternion().setFromUnitVectors(axis, d.normalize()),
    );
  }
  finish() {
    for (const { geometry, material, items } of this.batches.values()) {
      const mesh = new T.InstancedMesh(geometry, material, items.length);
      items.forEach(([m, c], i) => {
        mesh.setMatrixAt(i, m);
        mesh.setColorAt(i, c);
      });
      mesh.computeBoundingSphere();
      this.group.add(mesh);
    }
  }
}

export function texture(w, h, draw) {
  const canvas = document.createElement('canvas');
  canvas.width = w;
  canvas.height = h;
  draw(canvas.getContext('2d'), w, h);
  const tex = new T.CanvasTexture(canvas);
  tex.colorSpace = T.SRGBColorSpace;
  tex.anisotropy = 4;
  return tex;
}
export function face(group, x, y, z, width, height, map, rot = [0, 0, 0]) {
  const m = new T.Mesh(
    new T.PlaneGeometry(width, height),
    new T.MeshBasicMaterial({ map, side: T.DoubleSide, toneMapped: false }),
  );
  m.position.set(x, y, z);
  m.rotation.set(...rot);
  group.add(m);
  return m;
}
export function labelTexture(top, main, foot, tint = '#ffb986', dark = '#15232a') {
  return texture(768, 256, (g, w, h) => {
    g.fillStyle = dark;
    g.fillRect(0, 0, w, h);
    g.fillStyle = tint;
    g.fillRect(0, 0, 12, h);
    g.fillRect(31, 72, w - 62, 2);
    g.font = 'bold 34px monospace';
    g.fillText(top, 34, 52, w - 70);
    g.font = 'bold 78px sans-serif';
    g.fillText(main, 28, 162, w - 60);
    g.font = 'bold 30px monospace';
    g.fillText(foot, 34, 220, w - 70);
  });
}
export function hoop(group, x, y, z, radius, tube, color, emissive = false) {
  const material = emissive
    ? new T.MeshBasicMaterial({ color, toneMapped: false })
    : new T.MeshStandardMaterial({ color, roughness: 0.37, metalness: 0.68 });
  const m = new T.Mesh(new T.TorusGeometry(radius, tube, 8, 64), material);
  m.position.set(x, y, z);
  group.add(m);
  return m;
}

let enamel;
export function clockFace(radius) {
  // The same stamped face sits above the office door and in the machine it will build.
  enamel ??= texture(512, 512, (c, w, h) => {
    c.translate(w / 2, h / 2);
    const patina = c.createRadialGradient(-58, -80, 15, 0, 0, 257);
    patina.addColorStop(0, '#fff1c8');
    patina.addColorStop(0.83, '#e7c28a');
    patina.addColorStop(1, '#957448');
    c.fillStyle = patina;
    c.fillRect(-256, -256, w, h);
    c.strokeStyle = '#60513c';
    c.lineWidth = 3;
    for (const r of [186, 238]) {
      c.beginPath();
      c.arc(0, 0, r, 0, Math.PI * 2);
      c.stroke();
    }
    c.textAlign = 'center';
    c.textBaseline = 'middle';
    for (let i = 0; i < 60; i++) {
      const a = (i * Math.PI) / 30,
        x = Math.sin(a),
        y = -Math.cos(a),
        hour = i % 5 === 0;
      c.beginPath();
      c.moveTo(x * (hour ? 193 : 213), y * (hour ? 193 : 213));
      c.lineTo(x * 230, y * 230);
      c.lineWidth = hour ? 8 : 3;
      c.stroke();
      if (hour) {
        c.font = 'bold 42px Georgia,serif';
        c.fillStyle = '#403325';
        c.fillText(String(i / 5 || 12), x * 159, y * 159);
      }
    }
    c.font = 'bold 20px monospace';
    c.fillStyle = '#7d5136';
    c.fillText('NACRE', 0, 72);
    c.font = '14px monospace';
    c.fillText('MASTER CLOCK', 0, 94);
  });
  return new T.Mesh(
    new T.CircleGeometry(radius, 64),
    new T.MeshBasicMaterial({ map: enamel, toneMapped: false }),
  );
}

// Joint centres in the plane of the palm. Both the engineering sheet and the machine use them.
const digits = [
  [
    [-0.64, -0.11],
    [-1.03, -0.4],
    [-1.29, -0.78],
    [-1.46, -0.96],
  ],
  [
    [-0.49, -0.6],
    [-0.55, -1.18],
    [-0.56, -1.64],
    [-0.5, -1.98],
  ],
  [
    [-0.16, -0.67],
    [-0.16, -1.32],
    [-0.13, -1.83],
    [-0.04, -2.19],
  ],
  [
    [0.19, -0.65],
    [0.28, -1.25],
    [0.34, -1.7],
    [0.43, -2.03],
  ],
  [
    [0.5, -0.55],
    [0.66, -1.04],
    [0.77, -1.39],
    [0.88, -1.62],
  ],
];
const palm = [
  [-0.64, 0.56],
  [-0.36, 0.88],
  [0.36, 0.87],
  [0.59, 0.51],
  [0.64, -0.4],
  [0.49, -0.7],
  [-0.43, -0.76],
  [-0.72, -0.37],
];

export function drawingTexture(kind = 'hand') {
  return texture(512, 640, (c, w, h) => {
    const ink = kind === 'void' ? '#286352' : '#224956';
    c.fillStyle = '#dbd3ae';
    c.fillRect(0, 0, w, h);
    c.strokeStyle = '#b7b497';
    c.lineWidth = 1;
    for (let x = 40; x < w - 32; x += 23) {
      c.beginPath();
      c.moveTo(x, 105);
      c.lineTo(x, 535);
      c.stroke();
    }
    for (let y = 108; y < 537; y += 23) {
      c.beginPath();
      c.moveTo(35, y);
      c.lineTo(w - 35, y);
      c.stroke();
    }
    c.fillStyle = '#776f58';
    for (let y = 14; y < h; y += 31) for (const x of [8, w - 15]) c.fillRect(x, y, 7, 10);
    c.fillStyle = ink;
    c.font = 'bold 22px monospace';
    c.fillText('NACRE / RECEIVING OFFICE', 34, 40);
    c.font = 'bold 36px sans-serif';
    c.fillText(
      kind === 'void' ? 'ORDER CANCELLED' : kind === 'eye' ? '02   OPTICAL ARRAY' : '01   LEFT HAND',
      32,
      85,
      448,
    );
    c.strokeStyle = ink;
    c.fillStyle = ink;
    if (kind === 'hand') {
      c.save();
      c.translate(249, 389);
      c.scale(-111, 111);
      c.lineWidth = 0.023;
      c.beginPath();
      palm.forEach(([x, y], i) => (i ? c.lineTo(x, y) : c.moveTo(x, y)));
      c.closePath();
      c.stroke();
      for (const finger of digits)
        for (let i = 1; i < finger.length; i++) {
          const [x, y] = finger[i - 1],
            [u, v] = finger[i],
            len = Math.hypot(u - x, v - y);
          const dx = ((v - y) / len) * 0.065,
            dy = (-(u - x) / len) * 0.065;
          c.beginPath();
          c.moveTo(x + dx, y + dy);
          c.lineTo(u + dx, v + dy);
          c.lineTo(u - dx, v - dy);
          c.lineTo(x - dx, y - dy);
          c.closePath();
          c.stroke();
          c.beginPath();
          c.arc(x, y, 0.087, 0, Math.PI * 2);
          c.stroke();
        }
      for (const r of [0.16, 0.24, 0.36, 0.43]) {
        c.beginPath();
        c.arc(0, 0.12, r, 0, Math.PI * 2);
        c.stroke();
      }
      c.restore();
    } else if (kind === 'eye') {
      c.lineWidth = 3;
      for (let k = 0; k < 7; k++) {
        c.beginPath();
        c.ellipse(241 + k * 6, 311 - k * 3, 111 - k * 12, 124 - k * 12, -0.26, 0, Math.PI * 2);
        c.stroke();
      }
      for (let k = 0; k < 12; k++) {
        const a = (k * Math.PI) / 6;
        c.beginPath();
        c.moveTo(246 + Math.cos(a) * 48, 308 + Math.sin(a) * 48);
        c.lineTo(246 + Math.cos(a + 0.42) * 99, 308 + Math.sin(a + 0.42) * 105);
        c.stroke();
      }
    } else {
      c.save();
      c.translate(w / 2, 316);
      c.rotate(-0.12);
      c.strokeStyle = ink;
      c.lineWidth = 6;
      c.strokeRect(-180, -48, 360, 96);
      c.textAlign = 'center';
      c.font = 'bold 63px monospace';
      c.fillText('VOID', 0, 22);
      c.restore();
    }
    c.fillRect(34, 542, 444, 3);
    c.font = 'bold 23px monospace';
    c.fillText(kind === 'void' ? 'NO PARTS RELEASED' : 'ISSUED 2189   FILED 2026', 34, 583);
    c.font = '19px monospace';
    c.fillText(kind === 'void' ? 'Origin not found / 2026' : 'Design authority / HEIR', 34, 615);
  });
}

export function makeHand() {
  const root = new T.Group(),
    k = new Kit(root);
  const shape = new T.Shape();
  palm.forEach(([x, y], i) => (i ? shape.lineTo(x, y) : shape.moveTo(x, y)));
  shape.closePath();
  const shell = new T.ExtrudeGeometry(shape, {
    depth: 0.34,
    bevelEnabled: true,
    bevelSize: 0.074,
    bevelThickness: 0.055,
    bevelSegments: 2,
  });
  k.piece(shell, [0, 0, -0.26], [1, 1, 1], iron);
  k.piece(shell, [0.015, 0.02, 0.12], [0.91, 0.94, 0.3], whiteMetal);
  for (let i = 0; i < digits.length; i++) {
    const finger = digits[i];
    for (let j = 1; j < finger.length; j++) {
      const [x, y] = finger[j - 1],
        [u, v] = finger[j],
        z = 0.1 + (j - 1) * 0.105;
      const a = [x, y, z],
        b = [u, v, z + 0.105],
        length = Math.hypot(u - x, v - y);
      const rot = [-0.15, 0, Math.atan2(-(u - x), v - y)];
      k.pipe(a, b, 0.083, brass);
      k.box(
        (x + u) / 2,
        (y + v) / 2,
        z + 0.03,
        (i === 4 ? 0.155 : 0.195) * (1 - j * 0.08),
        length * 0.68,
        0.155,
        whiteMetal,
        false,
        rot,
      );
      k.pipe([x - 0.052, y, z + 0.16], [u - 0.04, v, z + 0.24], 0.018, rust);
      k.rod(x, y, z + 0.14, 0.105, 0.21, brass, [Math.PI / 2, 0, 0]);
      k.rod(x, y, z + 0.26, 0.044, 0.025, iron, [Math.PI / 2, 0, 0]);
    }
  }
  for (let i = 0; i < 6; i++) k.rod((i - 2.5) * 0.125, 1.12, -0.02, 0.045, 0.7, i % 2 ? brass : iron);
  for (let i = 0; i < 3; i++)
    k.box(0, 0.94 + i * 0.19, -0.06, 0.87 - i * 0.06, 0.095, 0.55, i === 1 ? brass : iron);
  for (const x of [-0.43, 0.43])
    for (const y of [-0.4, 0.48]) k.rod(x, y, 0.27, 0.047, 0.055, brass, [Math.PI / 2, 0, 0]);
  k.finish();
  const clock = new T.Group();
  clock.position.set(0, 0.09, 0.28);
  root.add(clock);
  hoop(clock, 0, 0, 0, 0.41, 0.057, brass);
  hoop(clock, 0, 0, 0.032, 0.32, 0.029, '#ef9d55', true);
  const eye = clockFace(0.296);
  eye.position.z = 0.077;
  eye.rotation.z = Math.PI;
  clock.add(eye);
  const needle = new T.Group();
  needle.position.z = 0.093;
  clock.add(needle);
  const hands = new Kit(needle);
  hands.box(0, 0.086, 0, 0.02, 0.26, 0.013, '#382b24', true);
  hands.box(-0.062, 0.037, 0.011, 0.16, 0.024, 0.012, '#74402e', true, [0, 0, -0.53]);
  hands.rod(0, 0, 0.023, 0.026, 0.016, brass, [Math.PI / 2, 0, 0]);
  hands.finish();
  return { root, clock, eye, needle };
}
