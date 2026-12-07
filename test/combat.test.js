import test from 'node:test';
import assert from 'node:assert/strict';
import { Vector3 } from 'three';
import { COMBAT, flyRockets } from '../src/combat.js';
import { emptyInput, Run } from '../src/run.js';

function rooftop() {
  const events = [];
  const run = new Run((name, data) => events.push({ name, data }));
  run.start();
  run.introStep = 2;
  run.enterZone('roofs');
  return { run, events };
}

function range() {
  const setup = rooftop(),
    { run } = setup;
  const geometry = [];
  Object.defineProperty(run, 'geometry', { value: geometry });
  run.player.reset({ x: 0, y: 0, z: 0 });
  run.enemies.forEach((enemy) => {
    enemy.health = 0;
  });
  function place(index, x, z) {
    const enemy = run.enemies[index];
    enemy.pos.set(x, run.player.eye, z);
    enemy.health = enemy.hp;
    return enemy;
  }
  return { ...setup, geometry, place };
}

const wall = { l: -10, r: 10, n: -13, s: -12, b: 0, t: 10 };
function fly(run) {
  for (let i = 0; i < 375 && run.rockets.length; i++) flyRockets(run, 1 / 120);
  assert.equal(run.rockets.length, 0);
}

test('A held shield stays up indefinitely, spends exactly 500 and recharges only on release', () => {
  const { run } = rooftop();
  const tick = (count, shield) => {
    for (let i = 0; i < count; i++) run.tick(0.01, { ...emptyInput(), shield });
  };
  run.setShield(true);
  tick(1200, true);
  assert.equal(run.shieldCharge, 500);
  run.damage(250);
  run.damage(275);
  assert.equal(run.shieldCharge, 0);
  assert.equal(run.health, 275);
  tick(600, true);
  assert.equal(run.shieldUp, true);
  run.damage(10);
  assert.equal(run.health, 265);
  assert.equal(run.shieldCharge, 0);
  tick(125, false);
  assert.equal(run.shieldUp, false);
  assert.equal(run.shieldCharge, 125);
  run.setShield(true);
  tick(200, true);
  assert.equal(run.shieldCharge, 125);
  tick(600, false);
  assert.equal(run.shieldCharge, 500);
});

test('An activation gives full immunity on [0, 100 ms), including a quick tap at zero charge', () => {
  const { run, events } = rooftop();
  run.shieldCharge = 0;
  run.setShield(true);
  run.setShield(false);
  run.damage(10000, 0);
  run.damage(650, 0.099999);
  assert.equal(run.health, 300);
  assert.equal(run.shieldCharge, 0);
  assert.deepEqual(
    events.filter((e) => e.name === 'parry').map((e) => e.data),
    [10000, 650],
  );
  run.damage(90, 0.1);
  assert.equal(run.health, 210);
  assert.equal(run.parries, 2);
});

test('Impacts either side of 100 ms are distinguished within the same simulation step', () => {
  for (const impact of [0.099, 0.1, 0.101]) {
    const { run } = range();
    run.setShield(true);
    run.flow = 1;
    run.elapsed = 0.105;
    const speed = 10,
      dt = 0.01,
      distance = (impact - (run.elapsed - dt)) * speed;
    run.bolts = [
      {
        core: true,
        pos: new Vector3(0, 1, 0.48 + distance),
        dir: new Vector3(0, 0, -1),
        speed,
        age: 1,
        damage: 650,
      },
    ];
    run.moveBolts(dt);
    assert.equal(run.bolts.length, 0);
    assert.deepEqual([run.health, run.shieldCharge], impact < 0.1 ? [300, 500] : [150, 0]);
  }
});

test('The railgun penetrates lined-up sentries, stops at cover and cycles for 2.4 seconds', () => {
  const { run, place, geometry, events } = range();
  const front = place(0, 0, -4),
    middle = place(1, 0, -7),
    heavy = place(4, 0, -10);
  const protectedSentry = place(2, 0, -16);
  run.plates = 1;
  geometry.push(wall);
  assert.equal(run.shoot(), true);
  assert.deepEqual([front.health, middle.health, heavy.health, protectedSentry.health], [0, 0, 1, 2]);
  const trace = events.find((e) => e.name === 'shot').data;
  assert.equal(trace.impacts.length, 3);
  assert.equal(trace.end.z, -12);
  run.elapsed = 2.399;
  assert.equal(run.shoot(), false);
  run.elapsed = 2.4;
  assert.equal(run.shoot(), true);
  assert.equal(heavy.health, 0);
});

test('Rockets acquire visible enemies behind the player, steer in flight and reacquire a lost target', () => {
  const { run, place } = range();
  run.plates = 1;
  const first = place(0, 3, 8),
    second = place(1, -3, 12),
    third = place(2, 5, 18);
  assert.equal(run.launchRockets(), true);
  assert.deepEqual(
    run.rockets.map((r) => r.target.id),
    [first.id, second.id],
  );
  const original = run.rockets[0].dir.clone();
  first.pos.x += 1.8;
  flyRockets(run, 0.04);
  assert.ok(run.rockets[0].dir.distanceTo(original) > 0.05);
  second.health = 0;
  flyRockets(run, 0.01);
  assert.equal(run.rockets[1].target, first);
  fly(run);
  assert.equal(first.health, 0);
  assert.equal(third.health, 0);
});

test('No lock spends no cooldown, cover intercepts missiles and a new salvo is ready at four seconds', () => {
  const { run, place, geometry } = range();
  const target = place(0, 0, -18);
  place(1, 0, 46);
  geometry.push(wall);
  assert.equal(run.launchRockets(), false);
  assert.equal(run.globalReadyAt, 0);
  assert.equal(run.rocketReadyAt, 0);
  geometry.pop();
  assert.equal(run.launchRockets(), true);
  assert.deepEqual(
    run.rockets.map((r) => r.target.id),
    [target.id, target.id],
  );
  geometry.push(wall);
  fly(run);
  assert.equal(target.health, 2);
  geometry.pop();
  run.elapsed = 3.999;
  assert.equal(run.launchRockets(), false);
  run.elapsed = 4;
  assert.equal(run.launchRockets(), true);
  fly(run);
  assert.equal(target.health, 0);
});

const abilities = {
  rail: (run) => run.shoot(),
  rockets: (run) => run.launchRockets(),
  shield: (run) => {
    run.setShield(true);
    const raised = run.shieldUp;
    run.setShield(false);
    return raised;
  },
  catch: (run) => {
    run.bolts.push({ pos: run.eye().addScaledVector(run.sight(), 3) });
    const before = run.caught;
    run.catchPulse();
    return run.caught > before;
  },
  rewind: (run) => {
    run.wind(0, true);
    const rewinding = run.rewinding;
    run.wind(0, false);
    return rewinding;
  },
};

test('Every pair of combat abilities respects the same one-second cooldown', () => {
  for (const [first, cast] of Object.entries(abilities)) {
    for (const [second, follow] of Object.entries(abilities)) {
      const { run, place } = range();
      place(0, 6, 0);
      assert.equal(cast(run), true, first);
      run.elapsed = 0.999;
      assert.equal(follow(run), false, first + ' then ' + second);
      assert.equal(run.globalReadyAt, 1);
      run.elapsed = 1;
      const stillCycling = first === second && (first === 'rail' || first === 'rockets');
      assert.equal(follow(run), !stillCycling, first + ' then ' + second + ' at one second');
    }
  }
});

test('Holding or spamming Q during the GCD cannot queue another parry, and holding permits later attacks', () => {
  const { run } = rooftop();
  run.shoot();
  run.setShield(true);
  run.setShield(false);
  run.setShield(true);
  for (let i = 0; i < 150; i++) run.tick(0.01, { ...emptyInput(), shield: true });
  assert.equal(run.shieldUp, false);
  assert.ok(run.flow < 0.04);
  run.setShield(false);
  run.setShield(true);
  assert.equal(run.parryingAt(), true);
  for (let i = 0; i < 100; i++) run.tick(0.01, { ...emptyInput(), shield: true });
  assert.equal(run.shoot(), true);
  assert.equal(run.shieldUp, true);
  assert.equal(run.parryingAt(), false);
});

test('The clock sends a 650-damage overload every third pulse, and its seals ward both weapons', () => {
  const { run } = rooftop();
  run.plates = 2;
  run.enterZone('core');
  for (let i = 0; i < 6; i++) run.corePulse(run.eye());
  assert.deepEqual(
    run.bolts.map((b) => b.damage),
    [175, 175, 650, 175, 175, 650],
  );
  assert.deepEqual(
    run.bolts.map((b) => b.overload),
    [false, false, true, false, false, true],
  );
  assert.equal(run.launchRockets(), true);
  fly(run);
  assert.equal(run.coreDestroyed, false);
  const toClock = run.bolts[0].origin.clone().sub(run.eye());
  run.player.pitch = Math.atan2(toClock.y, Math.hypot(toClock.x, toClock.z));
  run.elapsed = 1;
  assert.equal(run.shoot(), true);
  assert.equal(run.coreDestroyed, false);
  run.seals = 0;
  run.elapsed = 4;
  run.launchRockets();
  fly(run);
  assert.equal(run.coreDestroyed, true);
});

test('Checkpoints restore shield and cooldowns, and existing saves retain their original progress', () => {
  const { run } = rooftop();
  run.launchRockets(); // No sentry is in range at the depot.
  run.setShield(true);
  run.damage(650, 0.08);
  run.damage(180, 0.3);
  run.setShield(false);
  run.elapsed = 1;
  run.shoot();
  run.elapsed = 1.25;
  run.save(0);
  const saved = structuredClone(run.snap);
  const restored = new Run(() => {});
  assert.equal(restored.continueFrom(saved), true);
  assert.equal(restored.shieldCharge, 320);
  assert.equal(restored.shieldUp, false);
  assert.equal(restored.parryingAt(), false);
  assert.equal(restored.parries, 1);
  assert.equal(restored.remainingTime(restored.globalReadyAt), 0.75);
  assert.equal(restored.remainingTime(restored.railReadyAt), COMBAT.railCooldown - 0.25);
  assert.equal(Run.validSave({ ...saved, shieldCharge: 501 }), false);
  assert.equal(Run.validSave({ ...saved, rocketWait: -1 }), false);

  for (const key of ['shieldCharge', 'parries', 'gcdWait', 'railWait', 'rocketWait']) delete saved[key];
  saved.enemyHP[0] = 1;
  assert.equal(restored.continueFrom(saved), true);
  assert.equal(restored.shieldCharge, 500);
  assert.equal(restored.enemies[0].health, 1);
  assert.equal(restored.remainingTime(restored.railReadyAt), 0);
  assert.equal(restored.parries, 0);
});
