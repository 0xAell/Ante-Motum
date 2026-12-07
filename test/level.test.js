import test from 'node:test';
import assert from 'node:assert/strict';
import { Run, emptyInput } from '../src/run.js';
import { obstruction, RELAY_SPAWN } from '../src/course.js';

const DT = 1 / 120;
function pilot() {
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
    game.use();
    assert.equal(game.checkpoint, 1);
  }
  return { game, p, events, tick, travel, stop, aimAt, clear, firstYard };
}
for (const route of ['high', 'low']) {
  test('A courier can finish Dead Air via the ' + route + ' viaduct line', () => {
    const { game, events, p, travel, stop, clear, firstYard } = pilot();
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
    } else {
      travel(-4.7, -70);
      travel(-4.65, -87.8);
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
    game.use();
    assert.equal(game.mode, 'won');
    assert.deepEqual(events.filter(([kind]) => kind === 'radio').map(([, id]) => id),
      ['arrival', 'order', 'gap', 'pulses', 'relay', 'trace', 'silence']);
    assert.equal(game.collected.filter(Boolean).length, 3);
    assert.ok(events.some(([k]) => k === 'vault'));
    assert.ok(events.some(([k]) => k === 'slide'));
    assert.equal(game.deaths, 0);
    assert.ok(p.y > 1.4);
  });
}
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
  assert.equal(game.health, 3);
  assert.equal(game.collected[0], true);
  assert.equal(game.deaths, 1);
});
test('Time follows motion and an incoming pulse can be caught and fired back', () => {
  const { game, p, tick, travel, stop, aimAt, events } = pilot();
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
  for (let i = 0; i < 16000 && game.caught === 0; i++) {
    const near = game.bolts.find((b) => b.pos.distanceTo(game.eye()) < 6.0);
    if (near) {
      aimAt(near.pos);
      game.catchPulse();
    }
    tick();
  }
  assert.equal(game.caught, 1);
  assert.equal(game.charge, true);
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
