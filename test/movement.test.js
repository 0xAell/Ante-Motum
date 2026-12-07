import test from 'node:test';
import assert from 'node:assert/strict';
import { Run, emptyInput } from '../src/run.js';
import { Controls } from '../src/controls.js';

const dt = 1 / 120;
function mission(zone = 'roofs') {
  const events = [];
  const run = new Run((kind, data) => events.push([kind, data]));
  run.start();
  run.introStep = 2;
  run.enterZone(zone);
  const p = run.player;
  function step(input = {}, frames = 1) {
    for (let i = 0; i < frames; i++) run.tick(dt, { ...emptyInput(), ...input });
  }
  function position() {
    return [p.x, p.y, p.z];
  }
  function takeOff(frames = 18) {
    run.jump();
    step({ forward: 1 }, frames);
  }
  return { run, events, step, p, position, takeOff };
}

test('Releasing movement suspends both ascent and descent immediately and preserves the trajectory', () => {
  for (const frames of [18, 63]) {
    const held = mission(),
      reference = mission();
    held.takeOff(frames);
    reference.takeOff(frames);
    const at = held.position(),
      vy = held.p.vy,
      world = held.run.worldTime;
    assert.equal(Math.sign(vy), frames === 18 ? 1 : -1);
    held.step({ fire: true, aim: 1, turn: 1, duck: true }, 1200);
    assert.deepEqual(held.position(), at);
    assert.equal(held.p.vy, vy);
    assert.equal(held.run.flow, 0);
    assert.equal(held.run.worldTime, world);
    assert.ok(held.run.shots > 1);
    held.p.yaw = reference.p.yaw;
    held.step({ forward: 1 }, 7);
    reference.step({ forward: 1 }, 7);
    assert.deepEqual(held.position(), reference.position());
  }
});

test('A second jump can be set while suspended, and only landing restores it', () => {
  const { run, step, p, events, takeOff, position } = mission('core');
  takeOff(57);
  assert.ok(p.vy < 0);
  const at = position();
  step();
  run.jump();
  assert.equal(p.airJumpReady, false);
  assert.ok(p.vy > 7);
  run.jump();
  step({}, 240);
  assert.deepEqual(position(), at);
  step({ forward: 1 }, 20);
  assert.ok(p.y > at[1] + 0.7);
  const upward = p.vy;
  run.jump();
  step({ forward: 1 });
  assert.ok(p.vy < upward);
  assert.equal(events.filter(([kind]) => kind === 'doubleJump').length, 1);
  for (let i = 0; i < 220 && !p.grounded; i++) step({ strafe: 1 });
  assert.equal(p.grounded, true);
  assert.equal(p.airJumpReady, true);
  takeOff();
  run.jump();
  assert.equal(events.filter(([kind]) => kind === 'doubleJump').length, 2);
});

test('The four air charges follow facing, preserve height and velocity, and consume distinct tap pairs', () => {
  for (const [direction, dx, dz] of [
    ['forward', -1, 0],
    ['left', 0, 1],
    ['back', 1, 0],
    ['right', 0, -1],
  ]) {
    const { run, events, p, step, takeOff } = mission('core');
    takeOff();
    p.x = p.z = 0;
    p.yaw = Math.PI / 2;
    const y = p.y,
      vy = p.vy;
    run.tapDirection(direction, 0.01);
    run.tapDirection(direction, 0.4); // A late tap starts a fresh pair.
    assert.equal(p.x, 0);
    assert.equal(p.z, 0);
    run.tapDirection(direction, 0.55);
    assert.ok(Math.abs(p.x - dx * 4.5) < 1e-8);
    assert.ok(Math.abs(p.z - dz * 4.5) < 1e-8);
    run.tapDirection(direction, 0.58);
    step({}, 60);
    assert.equal(p.y, y);
    assert.equal(p.vy, vy);
    assert.equal(p.airJumpReady, true);
    assert.deepEqual(
      events.filter(([kind]) => kind === 'airCharge'),
      [['airCharge', direction]],
    );
  }
});

test('A charge sweeps the body against a thin closed gate and passes through the opened gate', () => {
  const { run, p, takeOff } = mission();
  takeOff();
  Object.defineProperty(run, 'geometry', {
    value: [{ type: 'gate', l: -5, r: 5, n: -1.02, s: -1, b: -1, t: 9 }],
  });
  p.x = p.z = 0;
  run.tapDirection('forward', 0);
  run.tapDirection('forward', 0.1);
  assert.ok(p.z < -0.67 && p.z > -0.7);
  const at = p.z;
  run.plates = 1;
  run.tapDirection('forward', 0.2);
  run.tapDirection('forward', 0.3);
  assert.ok(Math.abs(p.z - at + 4.5) < 1e-8);
});

test('Keyboard repeats, ground taps, and a change of direction cannot fake a double press', () => {
  const { run, events, takeOff, p } = mission();
  const controls = Object.assign(Object.create(Controls.prototype), {
    run,
    keys: new Set(),
    actions: { advance() {} },
    shieldPointers: new Set(),
    stick: { x: 0, y: 0 },
  });
  const key = (code, down, repeat = false) => controls.key({ code, repeat, preventDefault() {} }, down);
  key('KeyD', true);
  key('KeyD', false);
  takeOff();
  key('KeyD', true);
  key('KeyD', true, true);
  key('KeyD', true);
  key('KeyD', false);
  key('KeyA', true);
  key('KeyA', false);
  key('KeyD', true);
  key('KeyD', false);
  assert.equal(
    events.some(([k]) => k === 'airCharge'),
    false,
  );
  key('KeyD', true);
  key('KeyD', false);
  assert.equal(events.filter(([k]) => k === 'airCharge').length, 1);
  assert.ok(p.x > 4);
  key('KeyW', true);
  key('KeyS', true);
  run.tick(dt, controls.sample());
  assert.equal(run.flow, 0);
});

test('Heir, rockets, spools and hostile pulses require movement even when the wrist is active', () => {
  const { run, p, step } = mission('core');
  const initial = run.coreTimer;
  run.launchRockets();
  step({ aim: 1, turn: -1, fire: true }, 480);
  assert.equal(run.coreTimer, initial);
  assert.equal(run.coreShots, 0);
  assert.equal(run.rockets[0].age, 0);
  assert.equal(run.remainingTime(run.rocketReadyAt), 0);
  for (let i = 0; i < 200; i++) step({ strafe: i % 40 < 20 ? 1 : -1 });
  assert.equal(run.coreShots, 1);
  assert.ok(run.rockets.length === 0);
  const pulse = run.bolts[0],
    pulsePos = pulse.pos.clone();
  step({ rewind: true }, 120);
  assert.ok(pulse.pos.equals(pulsePos));
  assert.equal(run.reserve, 1);
  step({ rewind: true, strafe: 1 });
  assert.ok(pulse.pos.clone().sub(pulsePos).dot(pulse.dir) < 0);
  run.enterZone('roofs');
  p.reset({ x: 1, y: 0.6, z: -59 });
  run.enemies.forEach((e) => {
    e.health = 0;
  });
  run.use();
  const coupled = run.transfer.progress;
  step({ rewind: true }, 121);
  assert.equal(run.transfer.progress, coupled);
  step();
  step({ rewind: true, strafe: 1 }, 12);
  assert.ok(run.transfer.progress < coupled);
});
