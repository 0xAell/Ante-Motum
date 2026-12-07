import cues from '../music/cues.json' with { type: 'json' };

export const WINDOW = { perfect: 0.055, good: 0.105 };
export function beatAt(zone, seconds) {
  const cue = cues[zone];
  const duration = 60 / cue.bpm;
  const position = seconds / duration;
  const index = Math.round(position);
  return {
    index,
    phase: position - Math.floor(position),
    error: (position - index) * duration,
    bpm: cue.bpm,
  };
}

export class Rhythm {
  constructor(best = 0, hits = 0) {
    this.best = best;
    this.hits = hits;
    this.chain = 0;
    this.lastBeat = -Infinity;
    this.claimed = new Set();
    this.speedUntil = this.recoveryUntil = this.feedbackUntil = -Infinity;
    this.feedback = '';
  }
  strike(kind, beat, time) {
    if (!beat || beat.index < 0) return null;
    const gap = Math.abs(beat.error);
    if (gap > WINDOW.good + 1e-8) {
      if (this.feedbackUntil < time + 0.15) {
        this.feedback = beat.error < 0 ? 'Early' : 'Late';
        this.feedbackUntil = time + 0.45;
      }
      return null;
    }
    const fresh = beat.index !== this.lastBeat;
    if (fresh) {
      this.chain = beat.index > this.lastBeat && beat.index - this.lastBeat <= 2 ? this.chain + 1 : 1;
      this.lastBeat = beat.index;
      this.best = Math.max(this.best, this.chain);
      this.claimed.clear();
    }
    if (this.claimed.has(kind)) return null;
    this.claimed.add(kind);
    this.hits++;
    const perfect = gap <= WINDOW.perfect + 1e-8;
    const duration = 60 / beat.bpm;
    if (kind === 'step') this.speedUntil = time + 4 * duration;
    if (this.chain >= 4) this.recoveryUntil = time + 4 * duration;
    this.feedback =
      (perfect ? 'Perfect' : 'On beat') + ' · ' + (kind === 'step' ? 'Quickstep' : 'Overdrive');
    this.feedbackUntil = time + 0.95;
    return { kind, perfect, fresh, repair: fresh && this.chain >= 8, index: beat.index };
  }
  liveChain(beat) {
    return beat && beat.index - this.lastBeat <= 2 ? this.chain : 0;
  }
}
