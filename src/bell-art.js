import * as T from 'three';
import skylineUrl from './assets/vesper-bell-windows.webp?url';
import { Kit, face, hoop, labelTexture, texture } from './foundry-art.js';
import {
  bellDecks,
  bellRoster,
  consoleAt,
  fittings,
  galleries,
  presses,
  pressPhase,
  ramHeight,
  roles,
} from './bell-foundry.js';

const iron = '#263a43',
  steel = '#536466',
  brass = '#b77a43',
  lip = '#e1ac68',
  bone = '#ece0bb',
  black = '#15252e';
const bellShape = new T.LatheGeometry(
  [
    [0.02, 0.98],
    [0.22, 1],
    [0.28, 0.93],
    [0.35, 0.86],
    [0.39, 0.62],
    [0.46, 0.35],
    [0.57, 0.14],
    [0.76, 0.03],
    [0.78, -0.04],
    [0.65, -0.02],
    [0.48, 0.11],
    [0.34, 0.3],
    [0.25, 0.67],
    [0.02, 0.81],
  ].map(([x, y]) => new T.Vector2(x, y)),
  32,
);
const lensShape = new T.SphereGeometry(0.5, 16, 10);
const cone = new T.ConeGeometry(0.5, 1, 4);
const wheelShape = new T.TorusGeometry(1, 0.061, 8, 52);

function bell(k, x, y, z, size) {
  k.piece(bellShape, [x, y, z], [size, size, size], brass);
  k.rod(x, y + size * 0.13, z, size * 0.605, size * 0.035, lip);
  k.rod(x, y + size * 0.81, z, size * 0.335, size * 0.047, lip);
  // The raised foundry mark and riveted lip catch side light on each cast bell.
  for (let n = 0; n < 20; n++) {
    const a = (n * Math.PI) / 10,
      cx = Math.cos(a),
      sz = Math.sin(a);
    k.piece(
      lensShape,
      [x + cx * size * 0.625, y + size * 0.1, z + sz * size * 0.625],
      [0.035 * size, 0.035 * size, 0.035 * size],
      lip,
    );
    if (n % 2 === 0) {
      k.pipe(
        [x + cx * size * 0.46, y + size * 0.35, z + sz * size * 0.46],
        [x + cx * size * 0.378, y + size * 0.65, z + sz * size * 0.378],
        0.014 * size,
        lip,
      );
    }
  }
  k.rod(x, y + size * 1.12, z, size * 0.1, size * 0.3, black);
  k.rod(x, y + size * 0.21, z, size * 0.052, size * 0.52, iron);
  k.piece(lensShape, [x, y - size * 0.087, z], [size * 0.26, size * 0.26, size * 0.26], lip);
}
function wheel(k, x, y, z, r, color, rotation = [0, 0, 0]) {
  k.piece(wheelShape, [x, y, z], [r, r, r], color, false, rotation);
  for (let j = 0; j < 8; j++) {
    const a = (j * Math.PI) / 4;
    k.pipe([x, y, z], [x + Math.cos(a) * r, y + Math.sin(a) * r, z], r * 0.035, brass);
  }
  k.rod(x, y, z, r * 0.16, r * 0.45, iron, [Math.PI / 2, 0, 0]);
}

// The four bays of a wall are contiguous parts of the same exterior panorama.
function windowPane(group, side, y, z, width, height, map, bay, sector) {
  const pane = face(group, side * 10.68, y, z, width, height, map, [0, (-side * Math.PI) / 2, 0]);
  const uv = pane.geometry.attributes.uv;
  const i = side < 0 ? 3 - bay : bay;
  for (let j = 0; j < uv.count; j++)
    uv.setXY(j, (i + uv.getX(j)) / 4 + sector * 0.19 + (side < 0 ? 0.42 : 0), 0.03 + uv.getY(j) * 0.94);
  pane.material.color.set(['#bdcaca', '#d2b79e', '#b5cbdd', '#d4b8c5'][sector]);
}
function gatePrint(g, i) {
  return texture(960, 640, (c, w, h) => {
    c.fillStyle = '#1d333d';
    c.fillRect(0, 0, w, h);
    c.strokeStyle = '#39505a';
    c.lineWidth = 2;
    for (let x = 0; x < w; x += 24) {
      c.beginPath();
      c.moveTo(x, 0);
      c.lineTo(x, h);
      c.stroke();
    }
    const cx = w * 0.5,
      cy = h * 0.45;
    for (let j = 0; j < 5; j++) {
      c.strokeStyle = j === 2 ? g.color : '#bd9c76';
      c.lineWidth = j === 2 ? 4 : 2;
      c.beginPath();
      c.arc(cx, cy, 103 + 8 * j, 0, 2 * Math.PI);
      c.stroke();
    }
    for (let j = 0; j < 48; j++) {
      const a = (j * Math.PI) / 24;
      c.beginPath();
      c.moveTo(cx + 143 * Math.cos(a), cy + 143 * Math.sin(a));
      c.lineTo(cx + (j % 4 ? 150 : 162) * Math.cos(a), cy + (j % 4 ? 150 : 162) * Math.sin(a));
      c.stroke();
    }
    c.textAlign = 'center';
    c.fillStyle = bone;
    c.font = 'bold 138px Georgia';
    c.fillText(g.emblem, cx, cy + 46);
    c.fillStyle = g.color;
    c.font = 'bold 57px sans-serif';
    c.fillText(g.works.toUpperCase(), cx, 535);
    c.fillStyle = '#ddd0b6';
    c.font = '22px monospace';
    c.fillText('VESPER BELL WORKS     /     MODEL 163', cx, 583);
    c.fillStyle = '#dec19b';
    for (const x of [32, w - 50])
      for (let j = 0; j < 45; j++) if ((j * 7 + i) % 5 < 3) c.fillRect(x, 37 + j * 12, 19, 4);
  });
}
function makeWard(role) {
  const body = new T.Group(),
    k = new Kit(body),
    tint = roles[role].color;
  if (role === 'keeper') {
    bell(k, 0, -0.48, 0, 2.42);
    k.rod(0, 1.55, 0, 0.48, 0.5, black);
    for (let j = 0; j < 7; j++) {
      const a = (j * Math.PI * 2) / 7,
        x = Math.cos(a),
        y = Math.sin(a);
      k.pipe([x * 0.82, 0.4 + y * 0.85, 0.05], [x * 2.12, 0.4 + y * 2.05, 0.12], 0.105, brass);
      k.piece(cone, [x * 2.23, 0.4 + y * 2.14, 0.13], [0.38, 0.86, 0.38], bone, false, [
        0,
        0,
        a - Math.PI / 2,
      ]);
      k.piece(lensShape, [x * 1.72, 0.4 + y * 1.65, 0.28], [0.22, 0.22, 0.22], tint, true);
    }
    wheel(k, 0, 0.35, 0, 2.16, lip);
  } else if (role === 'finch') {
    k.piece(lensShape, [0, 0, 0], [1.03, 0.78, 0.96], brass);
    for (const side of [-1, 1]) {
      k.pipe([side * 0.33, 0.02, 0], [side * 1.1, 0.39, -0.12], 0.12, lip);
      k.piece(cone, [side * 0.89, 0.05, -0.05], [0.5, 1.1, 0.24], iron, false, [0, 0, -side * 0.94]);
      k.pipe([side * 0.54, 0.18, 0.12], [side * 1.02, 0.38, 0.04], 0.045, tint, true);
    }
  } else if (role === 'lancer') {
    k.piece(cone, [0, 0.13, 0], [1.15, 1.58, 0.94], steel);
    for (const side of [-1, 1]) {
      k.box(side * 0.54, 0.08, 0, 0.18, 1.55, 0.42, lip, false, [0, 0, -side * 0.18]);
      k.box(side * 0.55, 0.22, 0.25, 0.055, 1.12, 0.06, tint, true, [0, 0, -side * 0.18]);
    }
    k.rod(0, -0.55, 0.04, 0.18, 0.72, iron);
  } else {
    bell(k, 0, -0.48, 0, 1.55);
    for (const side of [-1, 1]) {
      k.rod(side * 0.79, 0, 0.02, 0.25, 0.85, iron);
      k.rod(side * 0.79, -0.36, 0.02, 0.28, 0.12, tint, undefined, true);
    }
  }
  const s = role === 'keeper' ? 1.7 : 1;
  k.rod(0, 0.14 * s, 0.45 * s, 0.36 * s, 0.23 * s, black, [Math.PI / 2, 0, 0]);
  k.piece(lensShape, [0, 0.14 * s, 0.58 * s], [0.5 * s, 0.42 * s, 0.19 * s], tint, true);
  k.piece(lensShape, [0, 0.16 * s, 0.66 * s], [0.17 * s, 0.15 * s, 0.07 * s], '#fff4dd', true);
  k.finish();
  return body;
}
function deckSkin() {
  const map = texture(512, 512, (c, w, h) => {
    let seed = 2189;
    const random = () => {
      seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
      return seed / 4294967296;
    };
    c.fillStyle = '#485052';
    c.fillRect(0, 0, w, h);
    for (let i = 0; i < 9800; i++) {
      const light = random() > 0.48;
      c.fillStyle = light ? 'rgba(205,199,173,.075)' : 'rgba(16,24,25,.11)';
      c.fillRect(random() * w, random() * h, random() * 3 + 0.4, random() * 3 + 0.3);
    }
    for (let y = 0; y < h; y += 128)
      for (let x = 0; x < w; x += 256) {
        const wash = c.createLinearGradient(x, y, x + 244, y + 124);
        wash.addColorStop(0, 'rgba(169,170,152,.14)');
        wash.addColorStop(1, 'rgba(23,35,40,.19)');
        c.fillStyle = wash;
        c.fillRect(x + 2, y + 2, 253, 125);
        c.strokeStyle = '#202e33';
        c.lineWidth = 2;
        c.strokeRect(x + 0.5, y + 0.5, 255, 127);
        c.strokeStyle = '#757c74';
        c.lineWidth = 1;
        c.beginPath();
        c.moveTo(x + 2, y + 124);
        c.lineTo(x + 2, y + 2);
        c.lineTo(x + 251, y + 2);
        c.stroke();
        for (const a of [7, 248])
          for (const b of [7, 120]) {
            c.fillStyle = '#2b3639';
            c.beginPath();
            c.arc(x + a, y + b, 2.8, 0, Math.PI * 2);
            c.fill();
            c.fillStyle = '#9c9c85';
            c.fillRect(x + a - 1.4, y + b - 1.3, 2.1, 1.0);
          }
      }
    for (let j = 0; j < 160; j++) {
      const x = random() * w,
        y = random() * h;
      c.strokeStyle = j % 3 ? '#a2a28a33' : '#291c1855';
      c.lineWidth = random() * 0.85 + 0.3;
      c.beginPath();
      c.moveTo(x, y);
      c.lineTo(x + 3 + random() * 32, y + random() * 9 - 4);
      c.stroke();
    }
    for (let y = 20; y < h; y += 33)
      for (let x = 223; x < 246; x += 5) {
        c.fillStyle = '#252f31';
        c.fillRect(x, y, 2, 13);
      }
  });
  map.wrapS = map.wrapT = T.RepeatWrapping;
  map.anisotropy = 6;
  return map;
}
function floorStamp(i, color) {
  return texture(512, 256, (c, w, h) => {
    c.fillStyle = color;
    c.font = 'bold 77px monospace';
    c.fillText('B / 0' + (i + 1), 22, 101);
    c.fillRect(22, 123, 435, 6);
    c.font = 'bold 34px monospace';
    c.fillText(['INTAKE', 'STAMP PRESS', 'SLAG CHANNEL', 'BELLKEEPER'][i], 24, 178);
    for (let j = 0; j < 13; j++) c.fillRect(24 + j * 27, 201, 11 + (j % 3) * 4, 18);
  });
}
export function createBellFoundry() {
  const scene = new T.Scene();
  scene.name = 'Vesper Bell Works';
  scene.background = new T.Color('#263344');
  scene.fog = new T.FogExp2('#38404d', 0.014);
  scene.add(new T.HemisphereLight('#d8e3ec', '#a18375', 1.66));
  const key = new T.DirectionalLight('#ffce9a', 2.28);
  key.position.set(-6, 11, 7);
  scene.add(key);
  const rim = new T.DirectionalLight('#81d9df', 1.05);
  rim.position.set(8, 4, -10);
  scene.add(rim);
  const decks = new Kit(scene);
  const metal = deckSkin();
  for (const b of bellDecks) {
    const w = b.r - b.l,
      d = b.s - b.n,
      cx = (b.l + b.r) / 2,
      cz = (b.n + b.s) / 2;
    decks.box(cx, -0.6, cz, w, 1.18, d, '#4b5050');
    const deckMap = metal.clone();
    deckMap.repeat.set(w / 6.8, d / 6.8);
    const skin = new T.Mesh(
      new T.PlaneGeometry(w, d),
      new T.MeshStandardMaterial({ map: deckMap, roughness: 0.73, metalness: 0.23 }),
    );
    skin.rotation.x = -Math.PI / 2;
    skin.position.set(cx, 0.001, cz);
    scene.add(skin);
    for (let z = b.n + 0.36; z < b.s; z += 2.9) {
      decks.box(cx, 0.004, z, w, 0.015, 0.022, '#172d34');
      if (w > 9) {
        for (const x of [-8.95, -4.6, 4.6, 8.95]) decks.box(x, 0.015, z, 0.12, 0.025, 0.12, brass);
        for (const x of [-1.4, 1.4]) decks.box(x, 0.018, z, 0.065, 0.02, 0.89, '#b49a72');
      } else decks.box(cx, 0.016, z, w - 0.2, 0.025, 0.2, lip);
    }
    for (const x of [b.l + 0.12, b.r - 0.12]) decks.box(x, 0.013, cz, 0.12, 0.027, d, '#aebeaa');
  }
  // Orange crucibles are visible through both traversable slag channels.
  for (const [z, d] of [
    [-78.05, 6.1],
    [-93.4, 4.8],
  ]) {
    decks.box(0, -6.8, z, 21, 0.25, d, '#ea7644', true);
    for (let x = -9; x < 10; x += 1.6) decks.box(x, -6.55, z, 0.38, 0.12, d * 0.86, '#ffc56c', true);
    for (const side of [-1, 1]) decks.box(0, -0.37, z + side * (d / 2 + 0.08), 21, 0.65, 0.18, brass);
  }
  for (const f of fittings) {
    const x = (f.l + f.r) / 2,
      y = (f.b + f.t) / 2,
      z = (f.n + f.s) / 2,
      w = f.r - f.l,
      h = f.t - f.b,
      d = f.s - f.n;
    if (f.type === 'overhead') {
      decks.pipe([f.l, y, z], [f.r, y, z], h / 2, brass);
      for (let j = -10; j < 11; j += 2) decks.rod(j, y, z, h * 0.55, 0.14, iron, [0, 0, Math.PI / 2]);
    } else {
      decks.box(x, y, z, w, h, d, f.type === 'vault' ? '#8e653d' : iron);
      decks.box(x, f.t + 0.025, z, w + 0.09, 0.055, d + 0.08, brass);
      for (let j = f.l + 0.22; j < f.r; j += 0.57)
        decks.box(
          j,
          y,
          z + d / 2 + 0.014,
          0.17,
          h * 0.68,
          0.025,
          f.type === 'vault' ? lip : steel,
          false,
          [0, 0, -0.27],
        );
    }
  }
  decks.finish();
  const city = new T.TextureLoader().load(skylineUrl);
  city.colorSpace = T.SRGBColorSpace;
  city.wrapS = T.MirroredRepeatWrapping;
  city.anisotropy = 6;
  const gates = [],
    rams = [],
    wards = [],
    lamps = [];
  galleries.forEach((g, i) => {
    const rear = i ? galleries[i - 1].gate : 9,
      length = rear - g.gate,
      mid = (rear + g.gate) / 2;
    const group = new T.Group(),
      k = new Kit(group);
    scene.add(group);

    const ink = face(
      group,
      -4.2,
      0.027,
      rear - 3.0,
      3.2,
      1.6,
      floorStamp(i, i % 2 ? '#dba681' : '#b8c8af'),
      [-Math.PI / 2, 0, 0],
    );
    ink.material.transparent = true;
    ink.material.opacity = 0.75;
    ink.material.depthWrite = false;
    for (let j = 0; j < 9; j++) {
      const z = rear - ((j + 0.5) * length) / 9;
      k.box(0, 12.48, z, 21.1, 0.17, 0.16, steel);
      for (const side of [-1, 1]) {
        k.pipe([0, 12.5, z], [side * 8.3, 12.38, z - length / 10], 0.066, brass);
        k.box(side * 5.5, 12.65, z, 2.6, 0.17, 1.65, '#36474d');
      }
    }
    k.box(0, 13.05, mid, 23, 0.6, length, black);
    for (const side of [-1, 1]) {
      k.box(side * 10.98, 6.3, mid, 0.44, 12.8, length, iron);
      k.box(side * 10.7, 1.2, mid, 0.25, 2.4, length, '#344851');
      for (let bay = 0; bay < 4; bay++) {
        const z = rear - ((bay + 0.5) * length) / 4;
        windowPane(group, side, 7.1, z, length / 4 - 0.53, 7.85, city, bay, i);
        for (const dz of [-0.32, 0, 0.32])
          k.box(side * 10.55, 7.1, z + (dz * length) / 4, 0.11, 7.85, 0.09, black);
        for (const y of [5.14, 8.52]) k.box(side * 10.55, y, z, 0.14, 0.09, length / 4 - 0.52, steel);
        const pier = rear - (bay * length) / 4 - 0.23;
        k.box(side * 10.12, 5.8, pier, 0.73, 11.6, 0.57, steel);
        k.box(side * 9.96, 0.48, pier, 1.09, 0.96, 1.04, brass);
        for (const h of [1.15, 3.2, 7.1, 9.5]) k.box(side * 10.08, h, pier, 0.83, 0.13, 0.71, brass);
        for (const hh of [0.55, 1.32, 1.97])
          k.box(side * 10.65, hh, z, 0.12, 0.13, length / 4 - 0.65, steel);
        for (let f = 0; f < 9; f++) {
          const fz = z - 2.55 + f * 0.59;
          k.box(side * 10.55, 0.82, fz, 0.17, 1.18, 0.085, '#677878', false, [0.23, 0, 0]);
        }
        k.pipe([side * 9.98, 7.3, pier], [side * 6.8, 11.83, pier], 0.25, brass);
        k.pipe([side * 6.8, 11.83, pier], [0, 12.63, pier], 0.19, steel);
        k.box(side * 9.64, 4.7, z, 0.19, 1.8, 0.26, g.color, true);
        k.box(side * 9.79, 4.66, z, 0.33, 2.12, 0.52, black);
      }
      for (const y of [2.7, 3.1])
        k.pipe([side * 10.24, y, rear - 0.2], [side * 10.24, y, g.gate + 0.2], 0.1, brass);
    }
    for (const s of [-1, 1]) {
      k.box(s * 2.26, 11.68, mid, 0.23, 0.43, length, brass);
      for (let z = g.gate + 2.6; z < rear; z += 4.4)
        k.box(s * 2.26, 11.37, z, 0.1, 0.07, 2.7, g.color, true);
    }
    const door = new T.Group(),
      dk = new Kit(door);
    dk.box(0, 4.18, g.gate, 21.7, 8.45, 0.5, '#34424a');
    for (let z = 0; z < 9; z++) dk.box(0, z + 0.25, g.gate + 0.265, 21.6, 0.09, 0.15, '#5f6160');
    for (const s of [-1, 1]) {
      dk.box(s * 6.1, 4.65, g.gate + 0.39, 0.24, 9.32, 0.38, brass);
      dk.box(s * 5.8, 4.84, g.gate + 0.42, 0.07, 8.85, 0.11, g.color, true);
      k.box(s * 9.87, 5.9, g.gate + 0.4, 1.1, 11.8, 1.2, black);
      k.box(s * 9.53, 5.35, g.gate + 1, 0.14, 9.7, 0.13, lip);
    }
    dk.finish();
    face(door, 0, 4.53, g.gate + 0.36, 9.3, 6.15, gatePrint(g, i));
    face(group, 0, 10.85, g.gate - 0.22, 20.2, 3.78, city);
    k.box(0, 8.69, g.gate, 21.6, 0.52, 0.86, black);
    for (let x = -10; x <= 10; x += 2) k.box(x, 10.85, g.gate, 0.12, 3.82, 0.15, brass);
    for (let n = 0; n < 4; n++) {
      const x = (n - 1.5) * 0.67;
      k.rod(x, 8.08, g.gate + 0.42, 0.19, 0.17, black, [Math.PI / 2, 0, 0]);
      const bulb = new T.Mesh(lensShape, new T.MeshBasicMaterial({ color: g.color, toneMapped: false }));
      bulb.position.set(x, 8.08, g.gate + 0.54);
      bulb.scale.set(0.36, 0.36, 0.17);
      door.add(bulb);
      lamps.push({ bulb, beat: n, color: new T.Color(g.color), section: i });
    }
    scene.add(door);
    gates.push(door);
    const station = consoleAt(i);
    for (const side of [-1, 1]) {
      for (let a = 0; a < 5; a++) {
        const z = g.gate + 2.4 + a * 0.86;
        k.box(side * 2.64, 0.024, z, 0.75, 0.025, 0.14, lip, false, [0, side * 0.48, 0]);
      }
    }
    k.box(station.x, 0.55, station.z - 0.5, 0.81, 1.1, 0.48, black);
    wheel(k, 0, 1.18, station.z - 0.23, 0.42, lip);
    k.box(0, 1.7, station.z - 0.51, 0.52, 0.11, 0.16, g.color, true);
    if (i === 0 || i === 3) {
      for (const [x, z, size] of i === 0
        ? [
            [-4.6, mid + 2.3, 3.8],
            [4.8, mid - 4.3, 3.15],
            [0.6, mid - 10, 2.2],
          ]
        : [
            [-5.4, mid + 2, 3.6],
            [5.4, mid + 2, 3.6],
            [0, mid - 9.3, 5.2],
          ]) {
        const y = 8.75 - size * 0.46;
        bell(k, x, y, z, size);
        k.rod(x, (12.4 + y + size) / 2, z, 0.12, 12.4 - y - size, black);
      }
    } else if (i === 1) {
      for (const x of [-6, 6]) {
        wheel(k, x, 8.5, mid - 3.5, 2.65, brass);
        k.pipe([x, 11, mid - 3.5], [x, 12.5, mid - 3.5], 0.15, black);
      }
    } else {
      for (const side of [-1, 1])
        for (let j = 0; j < 4; j++) {
          const z = rear - 4.4 - j * 6.6,
            y = 6.7 + ((j + side + 1) % 3) * 1.03;
          k.box(side * 8.1, y, z, 1.2, 2.1, 1.4, brass);
          for (const x of [-0.36, 0.36])
            k.pipe([side * 8.1 + x, y + 1, z], [side * 8.1 + x, 12.5, z], 0.075, black);
        }
    }
    const header = labelTexture(
      'VESPER  /  BELL WORKS',
      g.name.toUpperCase(),
      [
        'VAULT THE BRASS RAIL',
        'DUCK UNDER THE MAIN',
        'MARKED EDGES / DOUBLE JUMP',
        'KEEPER / SIGNAL THRONE',
      ][i],
      g.color,
    );
    face(group, -5.1, 4.45, rear - 4.25, 3.55, 1.19, header);
    k.pipe([-6.05, 5.05, rear - 4.25], [-6.05, 10.5, rear - 4.25], 0.035, iron);
    k.pipe([-4.15, 5.05, rear - 4.25], [-4.15, 10.5, rear - 4.25], 0.035, iron);
    k.finish();
  });
  presses.forEach((p) => {
    const mount = new Kit(scene);
    mount.box(p.x, 10.48, p.z, p.w + 0.65, 0.8, p.d + 0.65, iron);
    mount.rod(p.x, 8.5, p.z, 0.47, 4.4, brass);
    mount.finish();
    const moving = new T.Group(),
      k = new Kit(moving);
    k.box(0, 0.7, 0, p.w, 1.4, p.d, steel);
    k.box(0, 0.14, 0, p.w + 0.1, 0.25, p.d + 0.1, brass);
    for (let x = -p.w / 2 + 0.3; x < p.w / 2; x += 0.55)
      k.box(x, 0.7, p.d / 2 + 0.035, 0.19, 0.93, 0.07, lip, false, [0, 0, -0.31]);
    k.rod(0, 3.9, 0, 0.3, 5.6, steel);
    k.finish();
    scene.add(moving);
    const warning = new T.Mesh(
      new T.PlaneGeometry(p.w, p.d),
      new T.MeshBasicMaterial({ color: '#e66d37', transparent: true, opacity: 0.25, depthWrite: false }),
    );
    warning.rotation.x = -Math.PI / 2;
    warning.position.set(p.x, 0.032, p.z);
    scene.add(warning);
    rams.push({ p, moving, warning });
  });
  const templates = Object.fromEntries(Object.keys(roles).map((role) => [role, makeWard(role)]));
  for (const [id, e] of bellRoster.entries()) {
    const root = templates[e.role].clone();
    root.name = 'Bell sentry ' + (id + 1);
    const radius = e.hitRadius;
    const tell = hoop(root, 0, 0.12, radius * 0.68, radius * 0.72, 0.034, e.color, true);
    scene.add(root);
    wards.push({ root, tell, radius });
  }
  return {
    scene,
    update(run, time) {
      const beat = run.beat;
      if (beat)
        for (const light of lamps) {
          if (light.section !== run.checkpoint) continue;
          const barBeat = ((Math.floor(beat.index + (beat.error < 0 ? -1 : 0)) % 4) + 4) % 4;
          light.bulb.material.color
            .copy(light.color)
            .multiplyScalar(barBeat === light.beat ? 1.6 : 0.26);
        }
      gates.forEach((door, i) => {
        door.visible = i >= run.checkpoint;
      });
      rams.forEach(({ p, moving, warning }) => {
        const phase = pressPhase(p, time);
        moving.position.set(p.x, ramHeight(phase), p.z);
        warning.material.opacity =
          phase < 0.41 ? 0.13 : phase < 0.62 ? 0.42 + 0.27 * Math.sin((phase - 0.41) * 80) ** 2 : 0.69;
      });
      wards.forEach(({ root, tell, radius }, i) => {
        const e = run.bellEnemies[i];
        root.visible = e.health > 0 && e.section === run.checkpoint;
        if (!root.visible) return;
        root.position.copy(e.pos);
        root.rotation.y = Math.atan2(run.player.x - e.pos.x, run.player.z - e.pos.z);
        root.rotation.z = Math.sin(e.clock + e.id) * 0.075;
        tell.visible =
          e.flash > 0 || (e.aggro && e.timer < 1.05) || (e.role === 'keeper' && e.health <= e.hp / 2);
        tell.scale.setScalar(e.flash > 0 ? 1.23 : 0.66 + Math.min(1, e.timer) * 0.63);
        tell.material.color.set(e.flash > 0 ? '#afffec' : e.timer < 0.3 ? '#fff4ce' : e.color);
        if (e.role === 'keeper') {
          tell.position.z = radius * 0.75;
          if (e.locks > 0) {
            tell.scale.setScalar(1.65);
            tell.material.color.set('#91ffe0');
          }
        }
      });
    },
  };
}
