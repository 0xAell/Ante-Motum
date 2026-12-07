import cues from '../music/cues.json' with { type: 'json' };

// The transport uses the audio clock. Pausing the AudioContext freezes every stem at the same sample.
export class Music {
  constructor(context, destination, volume) {
    this.ctx = context;
    this.filter = context.createBiquadFilter();
    this.filter.type = 'lowpass';
    this.openFrequency = Math.min(17000, context.sampleRate * 0.45);
    this.filter.frequency.value = this.openFrequency;
    this.filter.Q.value = 0.65;
    this.duck = context.createGain();
    this.fader = context.createGain();
    this.fader.gain.value = volume;
    this.filter.connect(this.duck).connect(this.fader).connect(destination);
    this.group = null;
    this.speaking = false;
    this.reversing = false;
    this.motion = 0.1;
  }

  timeInCue(id) {
    if (this.group?.id !== id) return null;
    const stamp = this.ctx.getOutputTimestamp?.();
    const heard =
      this.ctx.state === 'running' && stamp?.performanceTime > 0
        ? Math.min(
            this.ctx.currentTime,
            stamp.contextTime + (performance.now() - stamp.performanceTime) / 1000,
          )
        : this.ctx.currentTime;
    return heard - this.group.downbeat;
  }

  volume(value) {
    this.fader.gain.setTargetAtTime(value, this.ctx.currentTime, 0.045);
  }

  mix(flow, reversing, speaking) {
    const now = this.ctx.currentTime;
    if (speaking !== this.speaking) {
      this.speaking = speaking;
      this.duck.gain.setTargetAtTime(speaking ? 0.38 : 1, now, speaking ? 0.1 : 0.41);
    }
    if (reversing !== this.reversing) {
      this.reversing = reversing;
      this.filter.frequency.setTargetAtTime(
        reversing ? 1750 : this.openFrequency,
        now,
        reversing ? 0.09 : 0.23,
      );
    }
    const motion = 0.1 + 0.9 * Math.min(1, Math.max(0, (flow - 0.035) / 0.965));
    if (Math.abs(motion - this.motion) > 0.018) {
      this.motion = motion;
      this.group?.motor?.gain.setTargetAtTime(motion, now, 0.145);
    }
  }

  async load(file, signal) {
    const response = await fetch(import.meta.env.BASE_URL + 'music/' + file, { signal });
    if (!response.ok) throw Error('Score asset ' + response.status + ' ' + file);
    return this.ctx.decodeAudioData(await response.arrayBuffer());
  }

  playLayer(group, buffer, output) {
    if (this.group !== group) return;
    const source = this.ctx.createBufferSource();
    source.buffer = buffer;
    source.loop = !group.cue.ending;
    const duration = Math.min(buffer.duration, (group.cue.bars * group.cue.beats * 60) / group.cue.bpm);
    if (source.loop) source.loopEnd = duration;
    // A late percussion download enters on the current beat of the backing, even after a loop.
    const when = Math.max(group.downbeat, this.ctx.currentTime + 0.014);
    const offset = source.loop ? (when - group.downbeat) % duration : 0;
    source.connect(output);
    group.sources.add(source);
    source.onended = () => {
      source.disconnect();
      group.sources.delete(source);
      if (!group.sources.size) {
        group.motor?.disconnect();
        group.bus.disconnect();
        if (this.group === group) this.group = null;
      }
    };
    source.start(when, offset);
  }

  stop() {
    const group = this.group;
    if (!group) return;
    this.group = null;
    group.request.abort();
    if (!group.sources.size) {
      group.motor?.disconnect();
      group.bus.disconnect();
      return;
    }
    const now = this.ctx.currentTime;
    const level = group.bus.gain.value;
    group.bus.gain.cancelScheduledValues(now);
    group.bus.gain.setValueAtTime(level, now);
    group.bus.gain.linearRampToValueAtTime(0, now + 0.48);
    for (const source of group.sources) source.stop(now + 0.5);
  }

  select(id) {
    if (this.group?.id === id) return;
    this.stop();
    if (!id) return;
    const cue = cues[id];
    const group = {
      id,
      cue,
      downbeat: this.ctx.currentTime + 0.06,
      request: new AbortController(),
      sources: new Set(),
      bus: this.ctx.createGain(),
    };
    this.group = group;
    group.bus.gain.value = 0;
    group.bus.connect(this.filter);
    const signal = group.request.signal;
    let rhythm;
    if (cue.rhythm) {
      group.motor = this.ctx.createGain();
      group.motor.gain.value = this.motion;
      group.motor.connect(group.bus);
      rhythm = this.load(cue.rhythm, signal).catch(() => null);
    }
    this.load(cue.track, signal)
      .then((buffer) => {
        if (this.group !== group) return;
        const fade = Math.max(group.downbeat, this.ctx.currentTime);
        group.bus.gain.setValueAtTime(0, fade);
        group.bus.gain.linearRampToValueAtTime(1, fade + 0.2);
        this.playLayer(group, buffer, group.bus);
        rhythm?.then((stem) => {
          if (stem) this.playLayer(group, stem, group.motor);
        });
      })
      .catch((error) => {
        if (this.group !== group) return;
        this.stop();
        console.warn('Music unavailable for ' + cue.title, error);
      });
  }
}
