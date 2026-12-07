import { Music } from './music.js';

export const lines = {
  arrival: { speaker: 'Iona', text: 'Courier, this is Iona.', seconds: 1.37 },
  order: {
    speaker: 'Heir',
    text: 'Ward Six. I will turn your heat back on when my foundry opens. You may vote again.',
    seconds: 6.03,
  },
  gap: { speaker: 'Iona', text: 'Take the gap. Trust your legs.', seconds: 1.71 },
  pulses: {
    speaker: 'Iona',
    text: 'Stand still. See the pulses hanging there? Move when you have a line.',
    seconds: 4.4,
  },
  relay: { speaker: 'Iona', text: 'Relay has you. I saved your signal.', seconds: 2.26 },
  trace: {
    speaker: 'Heir',
    text: 'Nacre foundry, 2026. These are the drawings for my left hand. Please confirm receipt.',
    seconds: 7.4,
  },
  issue: {
    speaker: 'Nacre',
    text: 'Field assignment approved. Arrival year, 2189. Bring the timepiece back in one piece.',
    seconds: 8.124,
  },
  pulse: {
    speaker: 'Heir',
    text: 'I sent them my hands. I sent them my eyes. One page is enough to bring me back.',
    seconds: 5.869,
  },
  silence: { speaker: 'Iona', text: 'There. One heartbeat, right on time.', seconds: 2.15 },
};
const clipName = (id) => lines[id].speaker.toLowerCase() + '-' + id;
const names = [
  ...Object.keys(lines).map(clipName),
  'phase-pulse',
  'sentry-break',
  'phase-key',
  'uplink',
  'roof-wind',
];
export class Sound {
  constructor(options, caption) {
    this.options = options;
    this.caption = caption;
    this.clips = new Map();
    this.queue = [];
    this.vo = null;
    this.talkTime = 0;
    this.gap = 0;
    this.inGame = false;
    this.printerTimer = 0;
    this.zone = 'foundry';
  }
  unlock() {
    if (!this.ctx) {
      const Audio = window.AudioContext || window.webkitAudioContext;
      if (!Audio) return;
      this.ctx = new Audio();
      this.out = this.ctx.createGain();
      this.out.connect(this.ctx.destination);
      this.music = new Music(this.ctx, this.out, this.options.musicVolume);
      this.level();
      this.noise = this.ctx.createBuffer(1, Math.floor(this.ctx.sampleRate * 0.23), this.ctx.sampleRate);
      const data = this.noise.getChannelData(0);
      for (let i = 0; i < data.length; i++) data[i] = Math.random() * 2 - 1;
      this.ready = Promise.allSettled(
        names.map(async (key) => {
          const r = await fetch(import.meta.env.BASE_URL + 'audio/' + key + '.mp3');
          if (!r.ok) throw Error('Audio asset ' + r.status);
          const b = await this.ctx.decodeAudioData(await r.arrayBuffer());
          this.clips.set(key, b);
          if (key === 'roof-wind' && this.inGame) this.ambience();
        }),
      );
    }
    if (this.ctx?.state === 'suspended') this.ctx.resume().catch(() => {});
  }
  level() {
    this.music?.volume(this.options.musicVolume);
    if (this.out)
      this.out.gain.setTargetAtTime(
        this.options.muted ? 0 : 0.76 * this.options.volume,
        this.ctx.currentTime,
        0.04,
      );
  }
  play(name, volume = 1, rate = 1, loop = false) {
    const buf = this.clips.get(name);
    if (!this.ctx || !buf) return null;
    const s = this.ctx.createBufferSource(),
      g = this.ctx.createGain();
    s.buffer = buf;
    s.loop = loop;
    s.playbackRate.value = rate;
    g.gain.value = volume;
    s.connect(g).connect(this.out);
    s.onended = () => {
      s.disconnect();
      g.disconnect();
    };
    s.start();
    return s;
  }
  ambience() {
    if (this.zone === 'roofs' && !this.wind) this.wind = this.play('roof-wind', 0.42, 1, true);
  }
  setZone(zone, coreDestroyed = false) {
    this.zone = zone;
    this.printerTimer = 0;
    if (this.wind && zone !== 'roofs') {
      this.wind.stop();
      this.wind = null;
    }
    if (this.inGame) {
      this.ambience();
      this.music?.select(zone === 'core' && coreDestroyed ? null : zone);
    }
  }
  tone(f1, f2, len, gain, type = 'sine', delay = 0) {
    if (!this.ctx || this.options.muted) return;
    const t = this.ctx.currentTime + delay,
      osc = this.ctx.createOscillator(),
      env = this.ctx.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(f1, t);
    osc.frequency.exponentialRampToValueAtTime(Math.max(16, f2), t + len);
    env.gain.setValueAtTime(0.0001, t);
    env.gain.exponentialRampToValueAtTime(gain, t + Math.min(0.026, len * 0.22));
    env.gain.exponentialRampToValueAtTime(0.0001, t + len);
    osc.connect(env).connect(this.out);
    osc.start(t);
    osc.stop(t + len + 0.02);
    osc.onended = () => {
      osc.disconnect();
      env.disconnect();
    };
  }
  hiss(freq, len, gain) {
    if (!this.ctx || this.options.muted) return;
    const s = this.ctx.createBufferSource(),
      f = this.ctx.createBiquadFilter(),
      env = this.ctx.createGain(),
      t = this.ctx.currentTime;
    s.buffer = this.noise;
    s.loop = true;
    f.type = 'lowpass';
    f.frequency.setValueAtTime(freq, t);
    f.frequency.exponentialRampToValueAtTime(100, t + len);
    env.gain.setValueAtTime(gain, t);
    env.gain.exponentialRampToValueAtTime(0.0001, t + len);
    s.connect(f).connect(env).connect(this.out);
    s.start();
    s.stop(t + len);
    s.onended = () => {
      s.disconnect();
      f.disconnect();
      env.disconnect();
    };
  }
  effect(key, variant = false) {
    switch (key) {
      case 'beatHit':
        this.tone(587.33, 587.33, 0.076, 0.018, 'sine');
        break;
      case 'bellGate':
      case 'tuned':
        this.tone(440, 440, 0.47, 0.057);
        this.tone(659.25, 659.25, 0.39, 0.041, 'sine', 0.12);
        break;
      case 'keeperOverload':
        this.tone(146.83, 293.66, 0.52, 0.09, 'triangle');
        break;
      case 'drawing':
        this.hiss(1540, 0.16, 0.1);
        this.tone(140, 420, 0.19, 0.045, 'sawtooth');
        break;
      case 'equip':
      case 'tap':
        this.play('phase-key', 0.63);
        break;
      case 'zone':
        this.tone(90, 670, 0.58, 0.12, 'sine');
        this.tone(660, 103, 0.72, 0.075, 'triangle', 0.19);
        break;
      case 'rewind':
        this.tone(550, 72, 0.49, 0.07, 'triangle');
        this.hiss(2400, 0.16, 0.045);
        break;
      case 'withdraw':
      case 'span':
        this.play('uplink', 0.63, 0.82);
        this.tone(310, 610, 0.28, 0.048, 'sine', 0.18);
        break;
      case 'corePulse':
        this.tone(127, 42, 0.42, 0.13, 'triangle');
        break;
      case 'seal':
        this.play('sentry-break', 0.7, 0.72);
        this.tone(860, 270, 0.34, 0.08);
        break;
      case 'coreBreak':
        this.music?.stop();
        this.play('sentry-break', 0.85, 0.57);
        this.tone(155, 30, 1.1, 0.17, 'sawtooth');
        break;
      case 'shot':
        this.play('phase-pulse', variant ? 0.66 : 0.52, variant ? 0.6 : 0.74);
        this.tone(205, 39, 0.33, 0.18, 'triangle');
        this.tone(1150, 125, 0.14, 0.065, 'sawtooth');
        this.hiss(4700, 0.095, 0.14);
        break;
      case 'salvo':
        this.hiss(3200, 0.34, 0.13);
        this.tone(195, 560, 0.26, 0.065, 'triangle');
        this.tone(183, 495, 0.27, 0.055, 'triangle', 0.07);
        break;
      case 'rocketImpact':
        this.tone(130, 32, 0.34, 0.1, 'triangle');
        this.hiss(2300, 0.17, 0.1);
        break;
      case 'shieldUp':
        this.tone(213, 461, 0.12, 0.055);
        break;
      case 'block':
        this.tone(335, 174, 0.19, 0.092, 'triangle');
        break;
      case 'parry':
        this.tone(523, 1046, 0.19, 0.092);
        this.tone(784, 1175, 0.23, 0.063, 'sine', 0.055);
        break;
      case 'shieldSpent':
        this.hiss(1600, 0.21, 0.11);
        this.tone(270, 82, 0.24, 0.092, 'triangle');
        break;
      case 'overload':
        this.tone(147, 294, 0.27, 0.073, 'triangle');
        this.tone(294, 440, 0.22, 0.062, 'triangle', 0.25);
        break;
      case 'break':
        this.play('sentry-break', 0.7, 0.94 + Math.random() * 0.12);
        break;
      case 'spool':
      case 'relay':
      case 'catch':
        this.play('phase-key', 0.67, key === 'catch' ? 1.2 : 1);
        break;
      case 'bellFinish':
      case 'win':
        this.music?.select('coda');
        this.play('uplink', 0.83);
        break;
      case 'hostileShot':
        this.tone(230, 72, 0.18, 0.08, 'triangle');
        break;
      case 'step':
        this.hiss(780 + Math.random() * 450, 0.075, 0.13);
        this.tone(91, 46, 0.095, 0.082);
        break;
      case 'land':
        this.hiss(1100, 0.17, 0.19);
        this.tone(98, 34, 0.18, 0.13);
        break;
      case 'jump':
      case 'wallkick':
        this.hiss(1800, 0.15, 0.09);
        break;
      case 'doubleJump':
        this.hiss(2100, 0.13, 0.09);
        this.tone(310, 645, 0.12, 0.065, 'triangle');
        break;
      case 'airCharge':
        this.hiss(3200, 0.14, 0.15);
        this.tone(210, 64, 0.16, 0.1, 'sawtooth');
        break;
      case 'slide':
      case 'wallrun':
      case 'vault':
        this.hiss(2700, 0.38, 0.125);
        break;
      case 'hurt':
        this.tone(150, 29, 0.24, 0.15, 'sawtooth');
        break;
      case 'hit':
        this.tone(720, 300, 0.068, 0.04, 'square');
        break;
      case 'dead':
        this.music?.stop();
        this.tone(196, 46, 0.54, 0.12, 'triangle');
        break;
    }
  }
  radio(id) {
    if (id === 'silence' || id === 'relay') this.clearRadio();
    if (id === 'pulses') this.queue = this.queue.filter((x) => x !== 'gap');
    this.queue.push(id);
  }
  clearRadio() {
    this.queue = [];
    this.gap = 0;
    this.talkTime = 0;
    this.waited = 0;
    if (this.vo) {
      try {
        this.vo.stop();
      } catch {}
      this.vo = null;
    }
    this.caption(null);
  }
  setRunning(on) {
    this.inGame = on;
    if (on) {
      this.unlock();
      this.ambience();
    } else {
      this.music?.stop();
      if (this.wind) {
        this.wind.stop();
        this.wind = null;
      }
    }
  }
  suspend(on) {
    if (!this.ctx) return;
    if (on) this.ctx.suspend().catch(() => {});
    else this.ctx.resume().catch(() => {});
  }
  update(dt, flow, active, printing = false, rewinding = false) {
    if (this.talkTime > 0) {
      this.talkTime -= dt;
      if (this.talkTime <= 0) {
        this.caption(null);
        this.vo = null;
        this.gap = 0.3;
      }
    } else if (this.gap > 0) this.gap -= dt;
    else if (
      this.queue.length &&
      (!this.ctx || this.clips.has(clipName(this.queue[0])) || this.waited > 1.3 || this.options.muted)
    ) {
      const id = this.queue.shift();
      const name = clipName(id);
      this.vo = this.play(name, 0.95);
      this.talkTime = this.clips.get(name)?.duration ?? lines[id].seconds;
      this.waited = 0;
      this.caption(id);
    } else if (this.queue.length) this.waited = (this.waited || 0) + dt;
    if (!this.inGame) return;
    this.music?.mix(flow, active && rewinding, this.talkTime > 0);
    if (active && printing) {
      this.printerTimer -= dt;
      if (this.printerTimer <= 0) {
        this.printerTimer = 0.49;
        this.hiss(1700, 0.045, 0.035);
        this.tone(167, 194, 0.075, 0.019, 'sawtooth');
      }
    }
  }
}
