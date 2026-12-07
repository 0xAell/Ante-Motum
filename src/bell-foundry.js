import { Vector3 } from 'three';
import { obstruction } from './course.js';

export const galleries = [
  {
    name: 'Tuning floor',
    gate: -32,
    color: '#74e4d7',
    challenge: 'Quickstep on 4 beats',
    quota: 4,
    rule: 'step',
    works: 'Intake',
    order: 'Cut the manuscript feed',
    emblem: 'I',
  },
  {
    name: 'Hammer gallery',
    gate: -66,
    color: '#ffb168',
    challenge: 'Fire on 3 beats',
    quota: 3,
    rule: 'shot',
    works: 'Compression',
    order: 'Stop the stamp presses',
    emblem: 'II',
  },
  {
    name: 'Counterweight run',
    gate: -103,
    color: '#89b8ff',
    challenge: 'Land 3 perfect beats',
    quota: 3,
    rule: 'perfect',
    works: 'Suspension',
    order: 'Cross the slag channels',
    emblem: 'III',
  },
  {
    name: 'Casting nave',
    gate: -142,
    color: '#ff8caa',
    challenge: 'Alternate steps and shots on 4 beats',
    quota: 4,
    rule: 'alternate',
    works: 'Casting',
    order: 'Silence the Bellkeeper',
    emblem: 'IV',
  },
];
export const bellSpawn = (section) => ({
  x: 0,
  y: 0,
  z: section ? galleries[section - 1].gate - 2.7 : 5,
});
export const consoleAt = (section) => ({ x: 0, y: 1.45, z: galleries[section].gate + 1.65 });
const solid = (type, l, r, n, s, b, t) => ({ type, l, r, n, s, b, t });
const deck = (l, r, n, s) => solid('floor', l, r, n, s, -1.1, 0);
export const bellDecks = [
  deck(-10.8, 10.8, -75, 9),
  deck(-10.8, 10.8, -91, -81.1),
  deck(-10.8, 10.8, -146, -95.8),
  deck(-10.8, -7.7, -81.1, -75),
  deck(7.3, 10.8, -95.8, -91),
];
export const fittings = [
  solid('vault', -10.8, 5.8, -13.1, -12.3, 0, 1.02),
  solid('cover', -8.2, -5.6, -22.2, -19.5, 0, 2.0),
  solid('cover', 4.3, 7.5, -27.5, -25.2, 0, 1.42),
  solid('overhead', -10.8, 10.8, -44.3, -43, 1.28, 2.45),
  solid('cover', -9, -6.5, -54, -51.6, 0, 1.65),
  solid('cover', 3.1, 5.5, -60, -58, 0, 1.5),
  solid('cover', -6, -3.7, -87, -85, 0, 1.45),
  solid('vault', 3.9, 9.7, -100, -99.3, 0, 0.98),
  solid('cover', -7.6, -5.2, -119, -116.4, 0, 2.1),
  solid('cover', 5.2, 7.6, -119, -116.4, 0, 2.1),
  solid('cover', -4.8, -2.7, -133, -130.5, 0, 1.68),
  solid('cover', 2.7, 4.8, -133, -130.5, 0, 1.68),
];
const walls = [
  solid('wall', -12, -10.8, -147, 10, -2, 22),
  solid('wall', 10.8, 12, -147, 10, -2, 22),
  solid('wall', -11, 11, 9, 10, -2, 22),
  solid('wall', -11, 11, -147, -146, -2, 22),
];
export const shutters = galleries.map((g) =>
  solid('shutter', -11, 11, g.gate - 0.35, g.gate + 0.05, -1, 21),
);
export const bellGeometry = galleries.map((_, i) => [
  ...bellDecks,
  ...walls,
  ...fittings,
  ...shutters.slice(i),
]);
export const presses = [
  { x: -5.6, z: -48.7, w: 5.5, d: 3.2, offset: 0 },
  { x: 1.0, z: -53.5, w: 6.3, d: 3.5, offset: 0.31 },
  { x: 6.0, z: -62, w: 5.3, d: 3, offset: 0.67 },
  { x: 0, z: -125, w: 5.5, d: 3.7, offset: 0.43 },
];
export function pressPhase(spec, time) {
  return (((time / 2.7 + spec.offset) % 1) + 1) % 1;
}
export function ramHeight(phase) {
  if (phase < 0.62) return 5.6;
  if (phase < 0.72) return 5.6 - (phase - 0.62) * 53;
  if (phase < 0.83) return 0.3;
  return 0.3 + ((phase - 0.83) / 0.17) * 5.3;
}
export const roles = {
  finch: { hp: 2, hitRadius: 0.86, fire: 3.45, speed: 8, damage: 40, span: 1.7, color: '#ff794e' },
  lancer: { hp: 3, hitRadius: 0.94, fire: 4.15, speed: 15, damage: 85, span: 0.65, color: '#e186ff' },
  carillon: { hp: 4, hitRadius: 1.13, fire: 4.6, speed: 7.5, damage: 42, span: 1.0, color: '#ffd36b' },
  keeper: { hp: 24, hitRadius: 2.1, fire: 3.4, speed: 10, damage: 75, span: 2.0, color: '#ff5073' },
};
const lines = [
  [
    ['finch', -5, 2.7, -15],
    ['finch', 4.2, 3.0, -17],
    ['lancer', -6.3, 4.65, -24.5],
    ['finch', 1, 3.7, -26],
    ['carillon', 6.6, 4.1, -28.5],
  ],
  [
    ['finch', -4.7, 3.15, -40],
    ['lancer', 5.4, 3.85, -40],
    ['finch', -7.2, 3.2, -51],
    ['carillon', 2.4, 4.2, -54],
    ['finch', -2.6, 3.8, -59],
    ['lancer', 7.1, 5.0, -62.8],
  ],
  [
    ['lancer', -6.2, 4.15, -74],
    ['finch', 6, 3.4, -77],
    ['carillon', -0.2, 4.0, -82.7],
    ['finch', -5.8, 3.3, -88.4],
    ['lancer', 6, 4.8, -96.5],
    ['finch', 0.5, 3.25, -99],
  ],
  [
    ['finch', -5.9, 3.15, -111],
    ['finch', 5.2, 3.45, -113],
    ['lancer', -7.6, 4.2, -122],
    ['carillon', 6.45, 4.5, -125],
    ['finch', -3, 3.5, -129],
    ['lancer', 6.7, 5.2, -135],
    ['keeper', 0, 5.45, -136.5],
  ],
];
export const bellRoster = lines.flatMap((line, section) =>
  line.map(([role, x, y, z]) => ({ role, x, y, z, section, ...roles[role] })),
);
export function bellGuard(spec, id) {
  return {
    ...spec,
    id,
    health: spec.hp,
    pos: new Vector3(spec.x, spec.y, spec.z),
    clock: 0,
    flash: 0,
    aggro: false,
    timer: 2.3 + (id % 5) * 0.48,
    volley: 0,
  };
}
export function attackFoundry(run, dt) {
  const eye = run.eye(),
    ward = run.bellEnemies.filter((e) => e.section === run.checkpoint && e.health > 0);
  const worldDt = dt * run.worldRate;
  for (const e of ward) {
    e.clock += worldDt;
    e.flash = Math.max(0, e.flash - dt);
    const phase = e.id * 1.37 + e.clock * (e.role === 'finch' ? 1.28 : 0.58);
    e.pos.set(
      e.x + Math.sin(phase) * e.span,
      e.y + Math.sin(phase * 1.42) * 0.39,
      e.z + Math.cos(phase) * 0.48,
    );
    const aim = eye.clone().sub(e.pos),
      distance = aim.length();
    aim.normalize();
    e.aggro = distance < 32 && obstruction(e.pos, aim, distance, true, run.geometry) > distance - 0.7;
    if (!e.aggro || run.rewinding) continue;
    e.timer -= dt;
    if (e.timer > 0) continue;
    const furious = e.role === 'keeper' && e.health <= e.hp / 2;
    e.volley++;
    const fan = e.role === 'carillon' || e.role === 'keeper';
    const overload = e.role === 'keeper' && e.volley % 3 === 0;
    const spread = fan ? (furious ? [-0.28, -0.14, 0, 0.14, 0.28] : [-0.15, 0, 0.15]) : [0];
    for (const angle of spread) {
      const dir = aim.clone().applyAxisAngle(up, angle);
      run.bolts.push({
        id: ++run.serial,
        owner: e.id,
        overload,
        damage: overload ? 650 : e.damage,
        pos: e.pos.clone().addScaledVector(dir, e.hitRadius),
        dir,
        speed: e.speed + (furious ? 2 : 0),
        age: 0,
      });
    }
    run.emit(overload ? 'keeperOverload' : 'hostileShot', e.pos);
    e.timer = furious ? 2.45 : e.fire;
  }
  for (const [id, press] of presses.entries()) {
    const phase = pressPhase(press, run.worldTime),
      p = run.player;
    const contact =
      Math.abs(p.x - press.x) < press.w / 2 + 0.2 &&
      Math.abs(p.z - press.z) < press.d / 2 + 0.2 &&
      ramHeight(phase) < p.y + p.height;
    if (contact && !run.pressContacts.has(id)) {
      run.pressContacts.add(id);
      run.damage(130);
      if (run.mode !== 'playing') return;
    }
    if (!contact) run.pressContacts.delete(id);
  }
}
const up = new Vector3(0, 1, 0);
