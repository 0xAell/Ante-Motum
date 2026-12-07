// X runs across the rooftops, negative Z follows the broadcast line, Y is height in metres.
export const SPAWN = { x: 0, y: 0, z: 6 };
export const RELAY_SPAWN = { x: 1, y: 0.6, z: -63 };
export const EXCHANGE_SPAWN = { x: 1.6, y: 1.1, z: -91 };
export const AERIAL_SPAWN = { x: -1.1, y: 1.55, z: -156 };
export const FOUNDRY_SPAWN = { x: 0, y: 0, z: 5.8 };
export const CORE_SPAWN = { x: 0, y: 0, z: 7.5 };
export const printer = { x: -2.7, y: 1.3, z: -1.6 };
export const bench = { x: 3.4, y: 1.2, z: -2.2 };
export const jumpGate = { x: 0, y: 1.5, z: -7.5 };
export const returnGate = { x: 5.1, y: 1.5, z: -2.7 };
export const heart = { x: 0, y: 4.6, z: -6.6 };

export const roofs = [
  { id: 'depot', name: 'Radio depot', l: -7.2, r: 7.2, n: -14, s: 12, h: 0 },
  { id: 'condenser', name: 'Condenser row', l: -6.2, r: 8.5, n: -39, s: -18, h: 0.28 },
  { id: 'relay', name: 'Induction yard', l: -8.5, r: 9, n: -74, s: -39, h: 0.6 },
  { id: 'service', name: 'Service catwalk', l: -5.8, r: -3.35, n: -85, s: -73.9, h: 0.55, bridge: true },
  { id: 'exchange', name: 'Cipher exchange', l: -6, r: 9, n: -107.5, s: -84.5, h: 1.1 },
  { id: 'switchboard', name: 'Switchboard', l: -10, r: 5.5, n: -136, s: -111.6, h: 1.35 },
  { id: 'line', name: 'Carrier bridge', l: -3.3, r: 1.1, n: -146, s: -136, h: 1.35, bridge: true },
  { id: 'uplink', name: 'Spindle nine', l: -10, r: 8.2, n: -169, s: -146, h: 1.55 },
];

export const obstacles = [
  { id: 'vault', type: 'vault', l: -5.8, r: 3.8, n: -3.85, s: -3.14, b: 0, t: 1.0 },
  { id: 'pipe', type: 'overhead', l: -6.2, r: 6.35, n: -29.9, s: -28.6, b: 1.56, t: 2.15 },
  { id: 'pipe-foot-west', type: 'post', l: -6.15, r: -5.8, n: -30.2, s: -28.4, b: 0.28, t: 2.48 },
  { id: 'pipe-foot-east', type: 'post', l: 6.05, r: 6.45, n: -30.2, s: -28.4, b: 0.28, t: 2.48 },
  { id: 'pump', type: 'cover', l: -6.5, r: -3.4, n: -49.8, s: -47.5, b: 0.6, t: 2.25 },
  { id: 'switch', type: 'cover', l: 4.1, r: 6.55, n: -55.7, s: -53.1, b: 0.6, t: 1.87 },
  { id: 'interlock', type: 'gate', l: -8.5, r: 9, n: -65.72, s: -65.4, b: 0.6, t: 7.1 },
  { id: 'wall', type: 'wall', l: 7.42, r: 8.14, n: -88.4, s: -68.5, b: -1, t: 5.25 },
  { id: 'ex-vent', type: 'cover', l: -5, r: -2.85, n: -98.2, s: -95.2, b: 1.1, t: 2.35 },
  { id: 'east-coil', type: 'cover', l: 3.6, r: 5.35, n: -121.8, s: -118.3, b: 1.35, t: 3.05 },
  { id: 'west-coil', type: 'cover', l: -7, r: -4, n: -127.5, s: -124.6, b: 1.35, t: 2.87 },
  { id: 'final-vent', type: 'cover', l: 3.4, r: 6.2, n: -154, s: -151.3, b: 1.55, t: 3.01 },
];

export const floorSolids = roofs.map(({ id, l, r, n, s, h, bridge }) => ({
  id,
  l,
  r,
  n,
  s,
  b: bridge ? h - 0.36 : -25,
  t: h,
  type: 'floor',
}));

export const relay = { x: 1, y: 1.95, z: -60.25 };
export const uplink = { x: -1.1, y: 2.9, z: -160.4 };
export const spools = [
  {
    x: 4.65,
    y: 1.35,
    z: -21.7,
    title: 'Receiving slip, 2026',
    entry:
      'I pulled the plug in the drawing office. The same page came out in payroll. In the space for the engineer’s name it said HEIR, VESPER, 2189.',
  },
  {
    x: 5.95,
    y: 2.16,
    z: -89.6,
    title: 'Ward Six petition, 2189',
    entry:
      'We voted to close the foundry. Heir shut off the heat that night. Please send blankets to the school. Nineteen signatures follow.',
  },
  {
    x: -5.9,
    y: 2.4,
    z: -130.8,
    title: 'Iona’s maintenance slip',
    entry:
      'I followed the aerial cable six flights below the exchange. I could hear something down there counting each page as it went through.',
  },
];
// Shared roof furniture dimensions are used for rendering and physical cover.
export const fans = [
  [-5.6, 0, 5.8],
  [6.1, 0.3, -35],
  [-6.5, 0.6, -57.5],
  [7.3, 1.1, -99.5],
  [-8.8, 1.35, -119.3],
];
export const signs = [
  [-5.6, 2.64, -8.5, 2.5, 0.97, 'GAP AHEAD', 'VESPER  /  2189'],
  [-5.6, 3.6, -58.8, 3.15, 1.1, 'INDUCTION', 'RELAY  /  02'],
  [6.76, 3.51, -72.8, 2.14, 0.92, 'WALL RIDE', 'HIGH LINE'],
  [-5.0, 2.15, -73.4, 1.55, 0.6, 'WALKWAY', 'LOW LINE'],
  [-6.6, 4.1, -127.1, 2.55, 1, 'EXCHANGE', 'HEIR  /  OUTBOUND'],
];
export const rails = roofs.flatMap((p, i) => {
  if (p.bridge)
    return [p.l + 0.1, ...(p.id === 'line' ? [p.r - 0.1] : [])].map((x) => [
      x,
      p.h,
      p.n + 0.1,
      p.s - 0.12,
    ]);
  return i === 2 ? [] : [[p.l + 0.05, p.h, p.n + 3.7, Math.min(p.s - 2.4, p.n + 9.6)]];
});
const furniture = [
  ...fans.map(([x, y, z]) => ({ l: x - 1.13, r: x + 1.13, n: z - 0.81, s: z + 0.81, b: y, t: y + 0.8 })),
  ...[relay, uplink].map(({ x, y, z }) => ({
    l: x - 0.65,
    r: x + 0.65,
    n: z - 0.41,
    s: z + 0.57,
    b: y - 1.29,
    t: y + 0.73,
  })),
  ...rails.map(([x, y, n, s]) => ({ l: x - 0.065, r: x + 0.065, n, s, b: y, t: y + 1.03 })),
  ...signs.flatMap(([x, y, z, w, h]) => [
    {
      l: x - w / 2 - 0.065,
      r: x + w / 2 + 0.065,
      n: z - 0.09,
      s: z + 0.09,
      b: y - h / 2 - 0.075,
      t: y + h / 2 + 0.075,
    },
    ...[-1, 1].map((side) => ({
      l: x + side * w * 0.36 - 0.05,
      r: x + side * w * 0.36 + 0.05,
      n: z - 0.065,
      s: z + 0.065,
      b: y - h * 1.52,
      t: y,
    })),
  ]),
];
export const solids = [...floorSolids, ...obstacles, ...furniture];
export const rewindSpan = { l: -1.62, r: 1.62, n: -85.1, s: -73.7, b: 0.19, t: 0.76, type: 'floor' };
export const latchedSolids = [...solids, rewindSpan];

function roomSolids(width, back, front) {
  return [
    { l: -width, r: width, n: back, s: front, b: -2, t: 0, type: 'floor' },
    { l: -width - 1, r: -width, n: back - 1, s: front + 1, b: -2, t: 14 },
    { l: width, r: width + 1, n: back - 1, s: front + 1, b: -2, t: 14 },
    { l: -width, r: width, n: back - 1, s: back, b: -2, t: 14 },
    { l: -width, r: width, n: front, s: front + 1, b: -2, t: 14 },
  ];
}
export const factorySolids = [
  ...roomSolids(7.4, -10, 9),
  ...[printer, bench].map((p) => ({
    l: p.x - 1.45,
    r: p.x + 1.45,
    n: p.z - 0.65,
    s: p.z + 0.65,
    b: 0,
    t: 1.12,
  })),
  { l: -6.95, r: -4.55, n: -8.7, s: -5.5, b: 0, t: 3.7 },
];
export const chamberSolids = [
  ...roomSolids(9.4, -11, 11),
  { l: -2.65, r: 2.65, n: -9, s: -5.4, b: 0, t: 0.8 },
];

export const sentries = [
  { x: -1.65, y: 2.88, z: -48.4, radius: 1.65, group: 1, hp: 2, fire: 2.75 },
  { x: 3.15, y: 3.22, z: -57.2, radius: 1.72, group: 1, hp: 2, fire: 3.25 },
  { x: -2.2, y: 3.69, z: -118.2, radius: 2.1, group: 2, hp: 2, fire: 2.9 },
  { x: 2.1, y: 4.05, z: -131.0, radius: 2.35, group: 2, hp: 2, fire: 3.25 },
  { x: -1.55, y: 4.96, z: -150.8, radius: 2.05, group: 2, hp: 3, fire: 3.0 },
];

export function section(z) {
  if (z > -39) return 'Radio depot';
  if (z > -66) return 'Induction yard';
  if (z > -90) return 'Pressure viaduct';
  if (z > -139) return 'Cipher exchange';
  return 'Spindle nine';
}

const AXES = [
  ['x', 'l', 'r'],
  ['y', 'b', 't'],
  ['z', 'n', 's'],
];
export function segmentBoxDistance(origin, dir, box, limit) {
  let near = 0,
    far = limit;
  for (const [axis, lo, hi] of AXES) {
    const d = dir[axis],
      p = origin[axis];
    if (Math.abs(d) < 0.000001) {
      if (p < box[lo] || p > box[hi]) return Infinity;
      continue;
    }
    const a = (box[lo] - p) / d,
      b = (box[hi] - p) / d;
    near = Math.max(near, Math.min(a, b));
    far = Math.min(far, Math.max(a, b));
    if (near > far) return Infinity;
  }
  return near;
}

export function obstruction(origin, dir, range, unlocked, geometry = solids) {
  let hit = Infinity;
  for (const solid of geometry) {
    if (solid.type === 'gate' && unlocked) continue;
    hit = Math.min(hit, segmentBoxDistance(origin, dir, solid, range));
  }
  return hit;
}
