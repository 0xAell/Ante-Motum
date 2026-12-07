import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import test from 'node:test';
import cues from '../music/cues.json' with { type: 'json' };
import { Music } from '../src/music.js';

// Deliver decoded stems independently, including a decode that finishes after a scene change.
function transport() {
  function parameter() {
    return {
      value: 1,
      setTargetAtTime(value) {
        this.value = value;
      },
      setValueAtTime(value) {
        this.value = value;
      },
      linearRampToValueAtTime(value) {
        this.value = value;
      },
      cancelScheduledValues() {},
    };
  }
  const starts = [];
  const node = () => ({
    gain: parameter(),
    frequency: parameter(),
    Q: parameter(),
    connect(destination) {
      return destination;
    },
    disconnect() {},
    start(time, offset) {
      starts.push({ source: this, time, offset });
    },
    stop(time) {
      this.stopped = time;
    },
  });
  const ctx = {
    currentTime: 1,
    sampleRate: 48000,
    createBiquadFilter: node,
    createGain: node,
    createBufferSource: node,
  };
  const score = new Music(ctx, node(), 0.76);
  const pending = new Map();
  score.load = (file) => new Promise((resolve) => pending.set(file, resolve));
  async function deliver(file, duration) {
    pending.get(file)({ duration });
    await new Promise((done) => setImmediate(done));
  }
  return { ctx, score, starts, deliver };
}

test('Rooftop percussion enters on the backing’s beat even when its download misses a loop', async () => {
  const { ctx, score, starts, deliver } = transport();
  const duration = (24 * 4 * 60) / 108;
  score.select('roofs');
  await deliver(cues.roofs.track, duration);
  assert.equal(starts[0].offset, 0);
  ctx.currentTime += duration * 2 + 1.625;
  await deliver(cues.roofs.rhythm, duration);
  assert.equal(starts.length, 2);
  assert.ok(Math.abs(starts[1].offset - (starts[1].time - starts[0].time - 2 * duration)) < 1e-7);
  assert.equal(starts[1].source.loopEnd, starts[0].source.loopEnd);
  score.mix(1, true, true);
  assert.equal(score.group.motor.gain.value, 1);
  assert.ok(score.filter.frequency.value < 2000 && score.duck.gain.value < 0.5);
  score.mix(0.035, false, false);
  assert.ok(score.group.motor.gain.value < 0.12 && score.filter.frequency.value > 10000);
  assert.equal(score.duck.gain.value, 1);
});

test('An old decode cannot start after a time jump and Clock Out plays only once', async () => {
  const { score, starts, deliver } = transport();
  score.select('foundry');
  score.select('return');
  await deliver(cues.foundry.track, 36);
  assert.equal(starts.length, 0);
  await deliver(cues.return.track, 30);
  assert.equal(starts.length, 1);
  score.select('return');
  assert.equal(score.group.id, 'return');
  score.select('coda');
  assert.ok(starts[0].source.stopped > 0);
  await deliver(cues.coda.track, 13.5);
  assert.equal(starts[1].source.loop, false);
  starts[1].source.onended();
  assert.equal(score.group, null);
});

test('Packaged music matches the arrangement, stem lengths and recorded fingerprints', async () => {
  const root = new URL('../', import.meta.url);
  const { music } = JSON.parse(await readFile(new URL('media-provenance.json', root), 'utf8'));
  for (const cue of Object.values(cues)) {
    const duration = (cue.bars * cue.beats * 60) / cue.bpm;
    for (const filename of [cue.track, cue.rhythm].filter(Boolean)) {
      const file = music.files.find((f) => f.file === filename);
      assert.ok(file, filename);
      if (cue.ending) assert.ok(file.seconds > duration);
      else assert.ok(Math.abs(file.seconds - duration) < 1 / 48000);
    }
  }
  for (const file of music.files) {
    const bytes = await readFile(new URL('public/music/' + file.file, root));
    assert.equal(createHash('sha256').update(bytes).digest('hex'), file.sha256, file.file);
  }
});

test('The foundry downbeat survives a late backing decode and stays aligned with the playable timing grid', async () => {
  const { ctx, score, starts, deliver } = transport();
  score.select('bells');
  const origin = ctx.currentTime + 0.06;
  ctx.currentTime = origin + 65.375;
  assert.equal(score.timeInCue('bells'), 65.375);
  assert.equal(score.timeInCue('core'), null);
  await deliver(cues.bells.track, 64);
  await deliver(cues.bells.rhythm, 64);
  assert.equal(starts.length, 2);
  for (const source of starts) {
    assert.ok(Math.abs(source.offset - (source.time - origin - 64)) < 1e-8);
    assert.equal(source.source.loopEnd, 64);
  }
});
