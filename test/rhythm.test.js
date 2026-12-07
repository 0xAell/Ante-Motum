import test from 'node:test';
import assert from 'node:assert/strict';
import { Run, emptyInput } from '../src/run.js';
import { Rhythm, beatAt } from '../src/rhythm.js';
import {
  bellGeometry,
  bellSpawn,
  consoleAt,
  galleries,
  presses,
  pressPhase,
  ramHeight,
} from '../src/bell-foundry.js';
import { targets } from '../src/combat.js';

function stage() {
  const events = [],
    r = new Run((k, v) => events.push([k, v]));
  r.startBells();
  let seconds = 0;
  r.musicTime = () => seconds;
  const clock = (t) => {
    seconds = t;
    r.elapsed = t;
  };
  const tick = (n, controls = {}) => {
    for (let i = 0; i < n; i++) {
      seconds += 1 / 120;
      r.tick(1 / 120, { ...emptyInput(), ...controls });
    }
  };
  return { r, events, clock, tick };
}
test('Timing is symmetric across bars and loops, one chain point per beat, two distinct actions', () => {
  const r = new Rhythm(),
    mark = (t, kind = 'step') => r.strike(kind, beatAt('bells', t), t);
  assert.equal(mark(63.894), null);
  assert.equal(mark(63.895).perfect, false);
  assert.equal(mark(63.96), null);
  assert.equal(mark(64.055, 'shot').perfect, true);
  assert.equal(r.hits, 2);
  assert.equal(r.chain, 1);
  assert.equal(mark(64.605).perfect, false);
  assert.equal(mark(65.106), null);
  mark(65.5);
  assert.equal(r.chain, 3);
  assert.equal(r.liveChain(beatAt('bells', 67)), 0);
  mark(67);
  assert.equal(r.chain, 1);
  assert.equal(r.best, 3);
});
test('On-beat steps boost actual ground speed, released shield recharge and integrity, holding earns no further beats', () => {
  const { r, clock, tick } = stage();
  r.health = 100;
  r.shieldCharge = 0;
  r.tapDirection('forward', 0);
  tick(100, { forward: 1 });
  assert.ok(r.player.speed > 10.6);
  assert.equal(r.rhythm.hits, 1);
  for (let i = 1; i <= 7; i++) {
    clock(i * 0.5);
    r.tapDirection('left', i * 0.5);
    tick(10, { strafe: -1 });
  }
  assert.equal(r.rhythm.best, 8);
  assert.equal(r.health, 157, 'one 45 HP fork and 12 HP on the eighth beat');
  r.shieldCharge = 0;
  tick(12);
  assert.ok(Math.abs(r.shieldCharge - 20) < 1e-7);
  r.setShield(true);
  tick(60, { shield: true });
  assert.ok(Math.abs(r.shieldCharge - 20) < 1e-7);
  assert.equal(r.health, 157);
  assert.equal(r.rhythm.hits, 8);
});
test('Only a successful shot grants the faster rail or rocket cycle and real bonus damage', () => {
  const { r, clock } = stage();
  r.player.reset(bellSpawn(0));
  const foe = targets(r).find((e) => e.role === 'lancer');
  const d = foe.pos.clone().sub(r.eye());
  r.player.yaw = Math.atan2(-d.x, -d.z);
  r.player.pitch = Math.atan2(d.y, Math.hypot(d.x, d.z));
  clock(0.5);
  assert.ok(r.shoot());
  assert.equal(foe.health, 0);
  assert.equal(r.railReadyAt, 2.3);
  assert.equal(r.shoot(), false);
  assert.equal(r.launchRockets(), false);
  assert.equal(r.rhythm.hits, 1);
  clock(1.5);
  assert.ok(r.launchRockets());
  assert.equal(r.rocketReadyAt, 4.5);
  assert.equal(r.rockets[0].damage, 3);
  assert.equal(r.rockets[0].beatCast, r.rockets[1].beatCast);
  assert.equal(r.globalReadyAt, 2.5);
});
test('The keeper changes phase at half health, two distinct on-beat casts or one returned volley open the lock', () => {
  for (const wind of [false, true]) {
    const { r } = stage(),
      boss = r.bellEnemies.at(-1);
    r.hitSentry(boss, 21);
    assert.equal(boss.health, 12);
    assert.equal(boss.locks, 2);
    r.hitSentry(boss, 10);
    assert.equal(boss.health, 12);
    assert.equal(boss.locks, 2);
    if (wind) r.hitSentry(boss, 2, null, true);
    else {
      r.hitSentry(boss, 3, 'pair');
      r.hitSentry(boss, 3, 'pair');
      assert.equal(boss.locks, 1);
      r.hitSentry(boss, 3, 'next');
    }
    assert.equal(boss.locks, 0);
    r.hitSentry(boss, 3);
    assert.equal(boss.health, 9);
  }
});
test('Interlocks and checkpoints preserve cleared halls, optional forks and the separate chapter slot', () => {
  const { r, clock, tick } = stage();
  Object.assign(r.player, consoleAt(0), { y: 0 });
  r.use();
  assert.equal(r.checkpoint, 0);
  for (let i = 0; i < 4; i++) {
    clock(0.5 * i);
    r.tapDirection('right', 0.5 * i);
    tick(8, { strafe: 1 });
  }
  for (const e of targets(r)) r.hitSentry(e, 8);
  r.use();
  assert.equal(r.checkpoint, 1);
  assert.ok(r.geometry === bellGeometry[1]);
  assert.ok(targets(r).every((e) => e.section === 1));
  const s = structuredClone(r.snap),
    other = new Run(() => {});
  assert.ok(other.continueFrom(s));
  assert.equal(other.tuned[0], true);
  assert.equal(other.rhythm.best, 4);
  assert.ok(other.bellPractice);
  assert.equal(other.player.z, bellSpawn(1).z);
  assert.ok(other.bellEnemies.filter((e) => e.section === 0).every((e) => !e.health));
  assert.equal(other.bellRemaining, 6);
  assert.ok(!Run.validSave({ ...s, checkpoint: 4 }));
  const legacy = { ...s, zone: 'core', checkpoint: 0 };
  for (const key of ['tuned', 'bellPractice', 'bestBeat', 'beatHits']) delete legacy[key];
  assert.ok(other.continueFrom(legacy));
  assert.equal(other.bellPractice, false);
});
test('Heavy presses telegraph, stop with the world and can damage only once per contact', () => {
  const { r, tick } = stage();
  r.checkpoint = 1;
  const p = presses[1];
  r.player.reset({ x: p.x, y: 0, z: p.z });
  r.worldTime = (0.73 - p.offset) * 2.7;
  const before = ramHeight(pressPhase(p, r.worldTime));
  tick(60);
  assert.equal(r.health, 300);
  assert.equal(ramHeight(pressPhase(p, r.worldTime)), before);
  tick(3, { forward: 1 });
  assert.equal(r.health, 170);
  tick(3, { forward: 1 });
  assert.equal(r.health, 170);
  assert.equal(galleries.length, 4);
  assert.equal(r.bellEnemies.length, 24);
});

test('An instant release or a step into a locked shutter cannot farm movement boosts', () => {
  const { r, tick } = stage();
  r.tapDirection('left', 0);
  tick(20);
  assert.equal(r.rhythm.hits, 0);
  r.player.reset({ x: 0, y: 0, z: galleries[0].gate + 0.36 });
  r.tapDirection('forward', 0.5);
  tick(32, { forward: 1 });
  assert.equal(r.rhythm.hits, 0);
});
