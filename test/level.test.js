import test from 'node:test';
import assert from 'node:assert/strict';
import { Run, emptyInput } from '../src/run.js';
import { obstruction, RELAY_SPAWN, heart } from '../src/course.js';
import { Vector3 } from 'three';
import { galleries, consoleAt } from '../src/bell-foundry.js';
import { COMBAT } from '../src/combat.js';

const DT = 1 / 120;
function pilot(deploy = true) {
  const events = [],
    game = new Run((kind, arg) => events.push([kind, arg]));
  game.start();
  const p = game.player;
  function tick(input = {}, n = 1) {
    for (let i = 0; i < n; i++) game.tick(DT, { ...emptyInput(), ...input });
  }
  function travel(x, z, { jump = false, slide = false } = {}) {
    const dx = x - p.x,
      dz = z - p.z,
      len = Math.hypot(dx, dz),
      vx = dx / len,
      vz = dz / len;
    p.yaw = Math.atan2(-dx, -dz);
    p.pitch = 0;
    p.jumpQueued = jump;
    p.slideQueued = slide;
    for (let i = 0; i < 1400; i++) {
      if ((x - p.x) * vx + (z - p.z) * vz < 0.04) return;
      tick({ forward: 1 });
      assert.equal(game.mode, 'playing', JSON.stringify({ x: p.x, y: p.y, z: p.z, target: [x, z] }));
    }
    assert.fail('Blocked at ' + JSON.stringify({ x: p.x, y: p.y, z: p.z, target: [x, z] }));
  }
  function stop() {
    tick({}, 70);
  }
  function pace(input = {}, n = 1) {
    for (let i = 0; i < n; i++) {
      const beat = Math.round(game.elapsed / DT) % 48;
      tick({ ...input, strafe: beat % 24 === 0 ? 0 : beat < 24 ? 1 : -1 });
    }
  }
  function aimAt(v) {
    const d = v.clone().sub(game.eye());
    p.yaw = Math.atan2(-d.x, -d.z);
    p.pitch = Math.atan2(d.y, Math.hypot(d.z, d.x));
  }
  function clear(group) {
    for (const e of game.enemies.filter((x) => x.group === group)) {
      for (let i = 0; i < 700 && e.health > 0; i++) {
        aimAt(e.pos);
        tick({ fire: true });
      }
      assert.equal(e.health, 0, 'sentry ' + e.id + ' reachable from ' + p.z);
    }
  }
  function leaveFoundry() {
    travel(-2.7, 0.25);
    stop();
    game.use();
    assert.equal(game.introStep, 1);
    travel(3.4, -0.47);
    stop();
    game.use();
    assert.equal(game.equipped, true);
    travel(0, 0.7);
    stop();
    travel(0, -6.8);
    stop();
    game.use();
    assert.equal(game.zone, 'roofs');
  }
  function withdraw() {
    game.use();
    assert.ok(game.transfer);
    pace({ rewind: true }, 125);
    assert.equal(game.transfer, null);
    tick();
  }
  function firstYard() {
    travel(0, -1.66);
    travel(0, -11.9, { jump: true });
    travel(0, -12.65);
    travel(0, -19.8, { jump: true });
    stop();
    travel(4.65, -21.7);
    stop();
    travel(1, -25.9);
    travel(1, -32.6, { slide: true });
    travel(0, -41.5);
    stop();
    clear(1);
    travel(1, -59.1);
    stop();
    withdraw();
    assert.equal(game.checkpoint, 1);
  }
  function bellFoundry() {
    assert.equal(game.zone, 'bells');
    function silence(guards) {
      for (const enemy of guards) {
        for (let i = 0; i < 8000 && enemy.health > 0; i++) {
          aimAt(enemy.pos);
          tick({ fire: Math.abs(game.beat.error) < 0.045 });
        }
        assert.equal(
          enemy.health,
          0,
          enemy.role + ' at ' + enemy.z + ' from ' + JSON.stringify(game.eye()),
        );
      }
    }
    function jumpChannel(lip, across) {
      travel(0, lip);
      game.jump();
      tick({ forward: 1 }, 35);
      game.jump();
      travel(0, across);
    }
    for (let i = 0; i < galleries.length; i++) {
      const guards = game.bellEnemies.filter((e) => e.section === i);
      if (i === 1) {
        silence(guards.slice(0, 2));
        travel(0, -40);
        travel(0, -46.5, { slide: true });
        stop();
        silence(guards.slice(2));
      } else silence(guards);
      assert.equal(game.bellRemaining, 0);
      if (i === 0) {
        travel(0, -10.9);
        travel(0, -17, { jump: true });
      }
      if (i === 2) {
        jumpChannel(-74.1, -83.4);
        jumpChannel(-90, -96.8);
      }
      const wheel = consoleAt(i);
      travel(0, wheel.z + 0.22);
      stop();
      game.use();
    }
  }
  if (deploy) leaveFoundry();
  return {
    game,
    p,
    events,
    tick,
    pace,
    travel,
    stop,
    aimAt,
    clear,
    firstYard,
    withdraw,
    leaveFoundry,
    bellFoundry,
  };
}
for (const route of ['high', 'low', 'rewound']) {
  test('The complete campaign can be finished via the ' + route + ' viaduct line', () => {
    const { game, events, travel, stop, clear, firstYard, tick, pace, withdraw, aimAt, bellFoundry } =
      pilot();
    firstYard();
    if (route === 'high') {
      travel(6.58, -70.3);
      travel(6.58, -72.45);
      travel(6.58, -85.7, { jump: true });
      assert.ok(
        events.some(([k]) => k === 'wallrun'),
        'magnetic wall ride engaged',
      );
      travel(5.95, -89.85);
      stop();
    } else if (route === 'low') {
      travel(-4.7, -70);
      travel(-4.65, -87.8);
      stop();
      travel(5.95, -89.6);
      stop();
    } else {
      travel(0, -70.2);
      stop();
      pace({ rewind: true }, 145);
      tick();
      assert.equal(game.spanLatched, true);
      travel(0, -87);
      stop();
      travel(5.95, -89.6);
      stop();
    }
    travel(1.1, -96);
    stop();
    assert.equal(game.checkpoint, 2);
    travel(1, -106.1);
    travel(1, -113.2, { jump: true });
    stop();
    clear(2);
    travel(-5.9, -130.75);
    stop();
    travel(-1.1, -134.0);
    stop();
    travel(-1.1, -159);
    stop();
    withdraw();
    assert.equal(game.plates, 2);
    game.use();
    bellFoundry();
    assert.equal(game.zone, 'core');
    aimAt(new Vector3(heart.x, heart.y, heart.z));
    assert.equal(game.shoot(), true);
    assert.equal(game.coreDestroyed, false);
    for (let seal = 3; seal > 0; seal--) {
      for (let i = 0; i < 650 && !game.bolts.some((b) => b.core && b.age > 0.3); i++) pace();
      assert.ok(game.bolts.some((b) => b.core));
      pace({ rewind: true }, 65);
      assert.equal(game.seals, seal - 1);
      tick();
    }
    assert.equal(game.shoot(), false, 'the last rewind still owns the global cooldown');
    tick({}, Math.ceil(game.remainingTime(game.globalReadyAt) / DT));
    aimAt(new Vector3(heart.x, heart.y, heart.z));
    assert.equal(game.shoot(), true);
    assert.equal(game.coreDestroyed, true);
    travel(5.1, -2.1);
    stop();
    game.use();
    assert.equal(game.zone, 'return');
    travel(-2.7, 0.25);
    stop();
    game.use();
    assert.equal(game.mode, 'won');
    for (const id of ['trace', 'issue', 'arrival', 'order', 'relay', 'pulse', 'silence'])
      assert.ok(
        events.some(([kind, arg]) => kind === 'radio' && arg === id),
        id,
      );
    assert.equal(game.collected.filter(Boolean).length, 3);
    assert.ok(events.some(([k]) => k === 'vault'));
    assert.ok(events.some(([k]) => k === 'slide'));
    assert.equal(game.deaths, 0);
  });
}
test('Checkpoint storage keeps the year and withdrawn parts together across reloads', () => {
  const { game, firstYard } = pilot();
  firstYard();
  const persisted = JSON.parse(JSON.stringify(game.snap));
  const other = new Run(() => {});
  assert.ok(other.continueFrom(persisted));
  assert.equal(other.zone, 'roofs');
  assert.equal(other.plates, 1);
  assert.equal(other.remaining(1), 0);
  assert.equal(other.collected[0], true);
  assert.equal(other.player.z, RELAY_SPAWN.z);
  assert.equal(other.continueFrom({ ...persisted, zone: 'core', plates: 0 }), false);
  assert.equal(other.continueFrom({ ...persisted, checkpoint: 3 }), false);
  assert.equal(other.continueFrom({ ...persisted, coreDestroyed: true }), false);
});
test('An exhausted timepiece must be released before it charges or rewinds again', () => {
  const { game, tick, pace } = pilot();
  pace({ rewind: true }, 1300);
  assert.equal(game.reserve, 0);
  assert.equal(game.rewinding, false);
  tick({ rewind: true }, 720);
  assert.equal(game.reserve, 0);
  tick({}, 120);
  assert.ok(game.reserve > 0);
  tick({ rewind: true });
  assert.equal(game.rewinding, true);
});
test('Rewinding a sentry pulse retraces its actual flight and strikes its sender', () => {
  const { game, tick, pace, travel, stop } = pilot();
  travel(0, -1.66);
  travel(0, -11.9, { jump: true });
  travel(0, -12.65);
  travel(0, -19.8, { jump: true });
  travel(0, -25.9);
  travel(0, -33.5, { slide: true });
  travel(0, -42);
  stop();
  for (let i = 0; i < 1200 && !game.bolts.some((b) => b.age > 0.2); i++) pace();
  const pulse = game.bolts.find((b) => b.age > 0.2);
  assert.ok(pulse);
  const source = game.enemies[pulse.owner],
    previous = pulse.pos.clone();
  tick({ rewind: true, strafe: 1 });
  assert.ok(pulse.pos.clone().sub(previous).dot(pulse.dir) < 0);
  pace({ rewind: true }, 100);
  assert.equal(source.health, 0);
  assert.ok(game.returns >= 1);
});
test('A fall after authentication restores relay state, health, and earned spools', () => {
  const { game, p, travel, stop, firstYard } = pilot();
  firstYard();
  travel(0, -72);
  p.yaw = 0;
  for (let i = 0; i < 600 && game.mode === 'playing'; i++)
    game.tick(DT, { ...emptyInput(), forward: 1 });
  assert.equal(game.mode, 'dead');
  game.restart();
  assert.equal(game.mode, 'playing');
  assert.equal(p.z, RELAY_SPAWN.z);
  assert.equal(game.unlocked, true);
  assert.equal(game.remaining(1), 0);
  assert.equal(game.health, COMBAT.maxHealth);
  assert.equal(game.collected[0], true);
  assert.equal(game.deaths, 1);
});
test('Time follows motion and an incoming pulse can be caught and fired back', () => {
  const { game, p, tick, pace, travel, stop, aimAt, events } = pilot();
  assert.ok(game.flow < 0.05);
  travel(0, -1.66);
  assert.ok(game.flow > 0.9);
  travel(0, -11.9, { jump: true });
  travel(0, -12.65);
  travel(0, -19.8, { jump: true });
  travel(0, -26.1);
  travel(0, -33.5, { slide: true });
  travel(0, -42);
  stop();
  assert.ok(game.flow < 0.05);
  for (let i = 0; i < 1200 && game.caught === 0; i++) {
    const near = game.bolts.find((b) => b.pos.distanceTo(game.eye()) < 6.0);
    if (near) {
      aimAt(near.pos);
      game.catchPulse();
    }
    pace();
  }
  assert.equal(game.caught, 1);
  assert.equal(game.charge, true);
  assert.equal(game.shoot(), false);
  tick({}, Math.ceil(game.remainingTime(game.globalReadyAt) / DT));
  const e = game.enemies[0];
  aimAt(e.pos);
  game.shoot();
  assert.equal(game.charge, false);
  assert.equal(e.health, 0);
  assert.ok(events.some(([k]) => k === 'hostileShot'));
  assert.ok(events.some(([k]) => k === 'catch'));
});
test('The interlock blocks pulses until authenticated and solid cover blocks sight', () => {
  const origin = { x: 1, y: 2, z: -63 },
    dir = { x: 0, y: 0, z: -1 };
  assert.ok(obstruction(origin, dir, 8, false) < 3);
  assert.equal(obstruction(origin, dir, 8, true), Infinity);
  assert.ok(obstruction({ x: -5, y: 1.1, z: -45 }, dir, 12, false) < 4);
});
