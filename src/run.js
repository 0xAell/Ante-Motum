import { Vector3 } from 'three';
import { Rhythm, beatAt } from './rhythm.js';
import {
  attackFoundry,
  bellGeometry,
  bellGuard,
  bellRoster,
  bellSpawn,
  consoleAt,
  galleries,
} from './bell-foundry.js';
import { Runner } from './runner.js';
import {
  SPAWN,
  RELAY_SPAWN,
  EXCHANGE_SPAWN,
  sentries,
  spools,
  relay,
  uplink,
  obstruction,
  AERIAL_SPAWN,
  FOUNDRY_SPAWN,
  CORE_SPAWN,
  printer,
  bench,
  jumpGate,
  returnGate,
  heart,
  solids,
  latchedSolids,
  factorySolids,
  chamberSolids,
} from './course.js';
import { SEALS } from './mission.js';
import {
  COMBAT,
  bodyContact,
  clockTarget,
  flyRockets,
  launchSalvo,
  rocketLocks,
  sphereContact,
  targetRadius,
  targets,
} from './combat.js';

const clamp = (v, low, high) => Math.min(high, Math.max(low, v));
const pos = (p) => new Vector3(p.x, p.y, p.z);
const planar = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
export const emptyInput = () => ({
  forward: 0,
  strafe: 0,
  duck: false,
  turn: 0,
  aim: 0,
  fire: false,
  shield: false,
  rewind: false,
});

export class Run {
  constructor(emit) {
    this.emit = emit;
    this.player = new Runner();
    this.mode = 'title';
    this.prepare();
  }
  prepare() {
    this.zone = 'foundry';
    this.introStep = 0;
    this.player.reset(FOUNDRY_SPAWN);
    this.enemies = sentries.map((spec, i) => ({
      ...spec,
      id: i,
      pos: pos(spec),
      health: spec.hp,
      phase: i * 1.79,
      clock: 0,
      timer: 1.15 + (i % 2) * 0.9,
      aggro: false,
      flash: 0,
    }));
    this.bellPractice = false;
    this.bellEnemies = bellRoster.map(bellGuard);
    this.pressContacts = new Set();
    this.tuned = galleries.map(() => false);
    this.trialCount = 0;
    this.trialBeat = -Infinity;
    this.trialKind = '';
    this.rhythm = new Rhythm();
    this.pendingBeatStep = null;
    this.rhythmOrigin = 0.25;
    this.collected = spools.map(() => false);
    this.bolts = [];
    this.rockets = [];
    this.plates = 0;
    this.transfer = null;
    this.spanLift = 0;
    this.spanLatched = false;
    this.seals = SEALS;
    this.coreDestroyed = false;
    this.coreTimer = 1.2;
    this.reserve = 1;
    this.rewinding = false;
    this.windHeld = false;
    this.returns = 0;
    this.checkpoint = 0;
    this.snap = null;
    this.elapsed = 0;
    this.deaths = 0;
    this.caught = 0;
    this.shots = 0;
    this.hits = 0;
    this.health = COMBAT.maxHealth;
    this.charge = false;
    this.flow = this.worldTime = 0;
    this.globalReadyAt = this.railReadyAt = this.rocketReadyAt = 0;
    this.shieldCharge = COMBAT.shieldCapacity;
    this.shieldHeld = this.shieldUp = false;
    this.parryStarted = -Infinity;
    this.parries = this.coreShots = 0;
    this.flags = new Set();
    this.serial = 0;
    this.lastStep = 0;
  }
  start() {
    this.prepare();
    this.mode = 'playing';
    this.emit('start');
    this.save(0);
  }
  startBells() {
    this.prepare();
    this.mode = 'playing';
    this.bellPractice = true;
    this.introStep = this.plates = 2;
    this.spanLatched = true;
    this.enterZone('bells');
  }
  get beat() {
    if (!this.inCombat || this.coreDestroyed) return null;
    const seconds = this.musicTime?.(this.zone);
    return beatAt(this.zone, seconds ?? this.elapsed - this.rhythmOrigin);
  }
  playBeat(kind, beat = this.beat) {
    const result = this.rhythm.strike(kind, beat, this.elapsed);
    if (!result) return false;
    if (result.repair) this.health = Math.min(COMBAT.maxHealth, this.health + 12);
    if (this.zone === 'bells' && !this.tuned[this.checkpoint]) {
      const g = galleries[this.checkpoint];
      const matches =
        g.rule === kind ||
        (g.rule === 'perfect' && result.perfect) ||
        (g.rule === 'alternate' && this.trialKind !== kind);
      if (matches && this.trialBeat !== result.index) {
        this.trialBeat = result.index;
        this.trialKind = kind;
        if (++this.trialCount >= g.quota) {
          this.tuned[this.checkpoint] = true;
          this.health = Math.min(COMBAT.maxHealth, this.health + 45);
          this.emit('tuned', g.name);
        }
      }
    }
    this.emit('beatHit', result);
    return true;
  }
  clearRhythm() {
    this.rhythm = new Rhythm(this.rhythm.best, this.rhythm.hits);
    this.pendingBeatStep = null;
    this.rhythmOrigin = this.elapsed + 0.25;
    this.trialCount = 0;
    this.trialBeat = -Infinity;
    this.trialKind = '';
    this.pressContacts.clear();
  }
  get bellRemaining() {
    return this.bellEnemies.filter((e) => e.section === this.checkpoint && e.health > 0).length;
  }
  get equipped() {
    return this.introStep === 2;
  }
  get unlocked() {
    return this.plates > 0;
  }
  get geometry() {
    if (this.zone === 'bells') return bellGeometry[this.checkpoint];
    if (this.zone === 'core') return chamberSolids;
    if (this.zone !== 'roofs') return factorySolids;
    return this.spanLatched ? latchedSolids : solids;
  }
  get spawn() {
    if (this.zone === 'bells') return bellSpawn(this.checkpoint);
    if (this.zone === 'core') return CORE_SPAWN;
    if (this.zone !== 'roofs') return FOUNDRY_SPAWN;
    return [SPAWN, RELAY_SPAWN, EXCHANGE_SPAWN, AERIAL_SPAWN][this.checkpoint];
  }
  enterZone(zone) {
    this.zone = zone;
    this.checkpoint = 0;
    this.player.reset(this.spawn);
    this.lastStep = 0;
    this.reserve = 1;
    this.rewinding = false;
    this.shieldUp = false;
    this.parryStarted = -Infinity;
    this.rockets = [];
    this.coreShots = 0;
    this.transfer = null;
    this.coreTimer = 1.4;
    this.charge = false;
    this.flow = this.worldTime = 0;
    this.clearRhythm();
    this.emit('zone', zone);
    this.save(0);
    if (zone === 'roofs') {
      this.emit('radio', 'arrival');
      this.emit('radio', 'order');
    }
    if (zone === 'core') this.emit('radio', 'pulse');
    if (zone === 'return') this.emit('radio', 'silence');
  }
  sight() {
    const p = this.player,
      cp = Math.cos(p.pitch);
    return new Vector3(-Math.sin(p.yaw) * cp, Math.sin(p.pitch), -Math.cos(p.yaw) * cp);
  }
  eye() {
    const p = this.player;
    return new Vector3(p.x, p.y + p.eye, p.z);
  }
  get inCombat() {
    return this.mode === 'playing' && ['roofs', 'bells', 'core'].includes(this.zone);
  }
  get worldRate() {
    return this.flow * (this.rewinding ? -1.85 : 1);
  }
  tapDirection(direction, time) {
    if (this.mode !== 'playing') return;
    const beat = this.beat,
      p = this.player;
    const offset = { forward: 0, left: Math.PI / 2, back: Math.PI, right: -Math.PI / 2 }[direction];
    if (beat && Number.isFinite(offset)) {
      const angle = p.yaw + offset;
      this.pendingBeatStep = {
        beat,
        x: p.x,
        z: p.z,
        dx: -Math.sin(angle),
        dz: -Math.cos(angle),
        deadline: this.elapsed + 0.18,
      };
    }
    if (p.tapDirection(direction, time, this.unlocked, this.geometry)) {
      this.confirmStep();
      this.emit('airCharge', direction);
    }
  }
  confirmStep() {
    const step = this.pendingBeatStep;
    if (!step) return;
    if (this.elapsed > step.deadline) {
      this.pendingBeatStep = null;
      return;
    }
    // Judge the input edge, then verify real displacement in the requested direction.
    if ((this.player.x - step.x) * step.dx + (this.player.z - step.z) * step.dz < 0.022) return;
    this.pendingBeatStep = null;
    this.playBeat('step', step.beat);
  }
  jump() {
    if (this.mode === 'playing' && !this.player.airJump(this.unlocked, this.geometry, this.emit))
      this.player.jumpQueued = true;
  }
  remainingTime(deadline) {
    const left = deadline - this.elapsed;
    return left > 1e-9 ? left : 0;
  }
  cast(ability) {
    if (!this.inCombat || this.remainingTime(this.globalReadyAt)) return false;
    if (ability === 'rail') {
      if (this.remainingTime(this.railReadyAt)) return false;
      this.railReadyAt = this.elapsed + COMBAT.railCooldown;
    } else if (ability === 'rockets') {
      if (this.remainingTime(this.rocketReadyAt)) return false;
      this.rocketReadyAt = this.elapsed + COMBAT.rocketCooldown;
    }
    this.globalReadyAt = this.elapsed + COMBAT.gcd;
    return true;
  }
  setShield(held) {
    if (this.shieldHeld === held) return;
    this.shieldHeld = held;
    if (!held) {
      this.shieldUp = false;
      return;
    }
    if (!this.cast('shield')) return;
    this.shieldUp = true;
    this.parryStarted = this.elapsed;
    this.emit('shieldUp');
  }
  parryingAt(time = this.elapsed) {
    return time >= this.parryStarted && time - this.parryStarted < COMBAT.parryWindow - 1e-9;
  }
  aimHit(origin, dir, forHud = false) {
    const range = COMBAT.railRange;
    const stop = Math.min(range, obstruction(origin, dir, range, this.unlocked, this.geometry));
    const hits = [];
    for (const target of targets(this)) {
      const radius =
        targetRadius(target) +
        (target === clockTarget
          ? 0
          : Math.min(forHud ? 0.3 : 0.5, origin.distanceTo(target.pos) * 0.009));
      const distance = sphereContact(origin, dir, target.pos, radius);
      if (distance < stop) hits.push({ target, distance });
    }
    hits.sort((a, b) => a.distance - b.distance);
    const first = hits[0];
    return {
      hits,
      enemy: first && first.target !== clockTarget ? first.target : null,
      core: first?.target === clockTarget,
      distance: first?.target === clockTarget ? first.distance : stop,
    };
  }
  shoot() {
    if (!this.cast('rail')) return false;
    const start = this.eye(),
      dir = this.sight(),
      trace = this.aimHit(start, dir);
    const onBeat = this.playBeat('shot');
    if (onBeat) this.railReadyAt = this.elapsed + 1.8;
    const charged = this.charge;
    this.charge = false;
    this.shots++;
    this.emit('shot', {
      start,
      end: start.clone().addScaledVector(dir, trace.distance),
      charged,
      onBeat,
      hit: trace.hits.length > 0,
      impacts: trace.hits.map((h) => start.clone().addScaledVector(dir, h.distance)),
    });
    for (const { target } of trace.hits) {
      if (target === clockTarget) this.strikeClock();
      else {
        this.hits++;
        this.hitSentry(target, (charged ? 4 : 2) + (onBeat ? 1 : 0), onBeat ? this.shots : null);
      }
    }
    return true;
  }
  launchRockets() {
    if (
      !this.inCombat ||
      this.remainingTime(this.rocketReadyAt) ||
      this.remainingTime(this.globalReadyAt)
    )
      return false;
    const origin = this.eye(),
      locks = rocketLocks(this, origin);
    if (!locks.length) {
      this.emit('notice', 'Rockets need a visible enemy within 42 m.');
      return false;
    }
    this.cast('rockets');
    const onBeat = this.playBeat('shot');
    if (onBeat) this.rocketReadyAt = this.elapsed + 3;
    launchSalvo(this, origin, locks, onBeat ? 3 : 2);
    this.emit('salvo');
    return true;
  }
  strikeClock() {
    if (this.coreDestroyed) return;
    if (!this.seals) {
      this.coreDestroyed = true;
      this.rockets = [];
      this.emit('coreBreak', pos(heart));
      this.save(1);
    } else if (!this.flags.has('seals')) {
      this.flags.add('seals');
      this.emit('notice', 'The seals turn your shot away. Wind a gold pulse back into the clock.');
    }
  }
  hitSentry(enemy, strength, beatCast = null, returned = false) {
    if (enemy.role === 'keeper') {
      if (enemy.locks > 0) {
        if (returned) enemy.locks = 0;
        else if (beatCast !== null && beatCast !== enemy.lastCast) {
          enemy.lastCast = beatCast;
          enemy.locks--;
        }
        enemy.flash = 0.18;
        if (!enemy.locks) this.emit('keeperOpen');
        else this.emit('keeperGuard', enemy.locks);
        return;
      }
      if (enemy.health > enemy.hp / 2 && enemy.health - strength <= enemy.hp / 2) {
        enemy.health = enemy.hp / 2;
        enemy.locks = 2;
        enemy.lastCast = beatCast;
        enemy.flash = 0.18;
        this.emit('keeperLocks');
        return;
      }
    }
    enemy.health = Math.max(0, enemy.health - strength);
    enemy.flash = 0.18;
    if (enemy.health) this.emit('hit', enemy.pos.clone());
    else this.emit('break', { id: enemy.id, pos: enemy.pos.clone() });
  }
  catchCandidate() {
    const eye = this.eye(),
      dir = this.sight();
    let closest = null,
      minDistance = 7;
    for (const b of this.bolts) {
      if (b.core) continue;
      const delta = b.pos.clone().sub(eye),
        distance = delta.length();
      if (distance >= minDistance) continue;
      delta.normalize();
      if (distance >= 1.65 && delta.dot(dir) <= 0.22) continue;
      if (obstruction(eye, delta, distance, this.unlocked, this.geometry) < distance - 0.22) continue;
      closest = b;
      minDistance = distance;
    }
    return closest;
  }
  catchPulse() {
    if (!this.inCombat || this.zone === 'core' || this.remainingTime(this.globalReadyAt)) return;
    const nearby = this.catchCandidate();
    if (!nearby) {
      this.emit('emptyCatch');
      return;
    }
    if (!this.cast('catch')) return;
    this.bolts = this.bolts.filter((b) => b !== nearby);
    this.charge = true;
    this.caught++;
    this.emit('catch', nearby.pos.clone());
  }
  remaining(group) {
    return this.enemies.filter((e) => e.group === group && e.health > 0).length;
  }
  near(point, radius = 3.25) {
    return planar(this.player, point) < radius && Math.abs(this.player.y + 1.4 - point.y) < 2.8;
  }
  use() {
    if (this.mode !== 'playing') return;
    if (this.zone === 'foundry') {
      if (this.introStep === 0 && this.near(printer)) {
        this.introStep = 1;
        this.emit('drawing');
        this.emit('radio', 'trace');
        this.save(0);
      } else if (this.introStep === 1 && this.near(bench)) {
        this.introStep = 2;
        this.emit('equip');
        this.emit('radio', 'issue');
        this.save(0);
      } else if (this.equipped && this.near(jumpGate)) this.enterZone('roofs');
      return;
    }
    if (this.zone === 'return') {
      if (this.near(printer)) {
        this.mode = 'won';
        this.emit('win');
      }
      return;
    }
    if (this.zone === 'bells') {
      if (!this.near(consoleAt(this.checkpoint))) return;
      if (this.bellRemaining) {
        this.emit('notice', 'The gate is locked to the surviving sentries.');
        return;
      }
      if (this.checkpoint === galleries.length - 1) {
        if (this.bellPractice) {
          this.mode = 'cleared';
          this.emit('bellFinish');
        } else this.enterZone('core');
      } else {
        this.trialCount = 0;
        this.trialBeat = -Infinity;
        this.trialKind = '';
        this.reserve = 1;
        this.save(this.checkpoint + 1);
        this.emit('bellGate', galleries[this.checkpoint].name);
      }
      return;
    }
    if (this.zone === 'core') {
      if (this.coreDestroyed && this.near(returnGate)) this.enterZone('return');
      return;
    }
    if (this.plates === 2) {
      if (this.near(uplink)) this.enterZone('bells');
      return;
    }
    if (!this.near(this.plates === 0 ? relay : uplink)) return;
    if (this.remaining(this.plates + 1)) {
      this.emit('notice', 'The sentries still have the drawing.');
      return;
    }
    if (!this.transfer) {
      this.transfer = { progress: 0.68 };
      this.emit('tap', this.plates);
      if (!this.plates) this.emit('radio', 'relay');
    }
  }
  save(index) {
    this.checkpoint = index;
    this.health = COMBAT.maxHealth;
    this.bolts = [];
    this.snap = {
      version: 1,
      bellPractice: this.bellPractice,
      tuned: [...this.tuned],
      bestBeat: this.rhythm.best,
      beatHits: this.rhythm.hits,
      zone: this.zone,
      checkpoint: index,
      introStep: this.introStep,
      plates: this.plates,
      spanLatched: this.spanLatched,
      coreDestroyed: this.coreDestroyed,
      enemyHP: this.enemies.map((e) => e.health),
      spools: [...this.collected],
      elapsed: this.elapsed,
      deaths: this.deaths,
      caught: this.caught,
      returns: this.returns,
      parries: this.parries,
      shieldCharge: this.shieldCharge,
      gcdWait: this.remainingTime(this.globalReadyAt),
      railWait: this.remainingTime(this.railReadyAt),
      rocketWait: this.remainingTime(this.rocketReadyAt),
    };
    this.emit('checkpoint', index);
  }
  static validSave(s) {
    if (!s || s.version !== 1 || !['foundry', 'roofs', 'bells', 'core', 'return'].includes(s.zone))
      return false;
    const count = (n, max) => Number.isInteger(n) && n >= 0 && n <= max;
    const platesByCheckpoint = {
      foundry: [0],
      roofs: [0, 1, 1, 2],
      bells: [2, 2, 2, 2],
      core: [2, 2],
      return: [2],
    };
    const stages = platesByCheckpoint[s.zone];
    const optionalRange = (value, max) =>
      value === undefined || (Number.isFinite(value) && value >= 0 && value <= max + 1e-8);
    return (
      (s.bellPractice === undefined ||
        (typeof s.bellPractice === 'boolean' && (!s.bellPractice || s.zone === 'bells'))) &&
      (s.tuned === undefined ||
        (Array.isArray(s.tuned) &&
          s.tuned.length === galleries.length &&
          s.tuned.every((v) => typeof v === 'boolean'))) &&
      [s.bestBeat, s.beatHits].every((n) => n === undefined || (Number.isSafeInteger(n) && n >= 0)) &&
      optionalRange(s.shieldCharge, COMBAT.shieldCapacity) &&
      optionalRange(s.gcdWait, COMBAT.gcd) &&
      optionalRange(s.railWait, COMBAT.railCooldown) &&
      optionalRange(s.rocketWait, COMBAT.rocketCooldown) &&
      (s.parries === undefined || (Number.isSafeInteger(s.parries) && s.parries >= 0)) &&
      count(s.introStep, 2) &&
      count(s.checkpoint, stages.length - 1) &&
      s.plates === stages[s.checkpoint] &&
      (s.zone === 'foundry' || s.introStep === 2) &&
      (!s.spanLatched || s.plates >= 1) &&
      typeof s.spanLatched === 'boolean' &&
      typeof s.coreDestroyed === 'boolean' &&
      s.coreDestroyed === (s.zone === 'return' || (s.zone === 'core' && s.checkpoint === 1)) &&
      Number.isFinite(s.elapsed) &&
      s.elapsed >= 0 &&
      [s.deaths, s.caught, s.returns].every((n) => Number.isSafeInteger(n) && n >= 0) &&
      Array.isArray(s.enemyHP) &&
      s.enemyHP.length === sentries.length &&
      s.enemyHP.every((n, i) => count(n, sentries[i].hp)) &&
      Array.isArray(s.spools) &&
      s.spools.length === spools.length &&
      s.spools.every((v) => typeof v === 'boolean')
    );
  }
  continueFrom(s) {
    if (!Run.validSave(s)) return false;
    this.prepare();
    this.snap = s;
    for (const key of ['elapsed', 'deaths', 'caught', 'returns']) this[key] = s[key];
    this.parries = s.parries ?? 0;
    this.restore();
    return true;
  }
  restart() {
    if (!this.snap || this.mode === 'won' || this.mode === 'title') return;
    this.deaths++;
    this.restore();
  }
  restore() {
    const s = this.snap;
    for (const key of ['zone', 'checkpoint', 'introStep', 'plates', 'spanLatched', 'coreDestroyed'])
      this[key] = s[key];
    this.mode = 'playing';
    this.bellPractice = s.bellPractice ?? false;
    this.tuned = s.tuned ? [...s.tuned] : galleries.map(() => false);
    this.rhythm = new Rhythm(s.bestBeat ?? 0, s.beatHits ?? 0);
    this.clearRhythm();
    this.bellEnemies = bellRoster.map(bellGuard);
    if (this.zone === 'bells')
      for (const e of this.bellEnemies) if (e.section < this.checkpoint) e.health = 0;
    this.health = COMBAT.maxHealth;
    this.charge = false;
    this.bolts = [];
    this.transfer = null;
    this.spanLift = this.spanLatched ? 1 : 0;
    this.seals = this.coreDestroyed ? 0 : SEALS;
    this.coreTimer = 1.4;
    this.reserve = 1;
    this.windHeld = this.rewinding = false;
    this.shieldUp = this.shieldHeld = false;
    this.parryStarted = -Infinity;
    this.shieldCharge = s.shieldCharge ?? COMBAT.shieldCapacity;
    this.rockets = [];
    this.coreShots = 0;
    this.flow = this.worldTime = 0;
    this.globalReadyAt = this.elapsed + (s.gcdWait ?? 0);
    this.railReadyAt = this.elapsed + (s.railWait ?? 0);
    this.rocketReadyAt = this.elapsed + (s.rocketWait ?? 0);
    this.player.reset(this.spawn);
    this.lastStep = 0;
    this.enemies.forEach((e, i) => {
      e.health = s.enemyHP[i];
      e.timer = 1.15 + (i % 2) * 0.9;
      e.aggro = false;
      e.clock = e.flash = 0;
      e.pos.set(e.x, e.y, e.z);
    });
    this.collected = [...s.spools];
    if (this.zone === 'roofs' && this.checkpoint) {
      this.flags.add('gap');
      this.flags.add('pulses');
    }
    this.emit('restart', this.checkpoint);
  }
  wind(dt, held) {
    if (!held) {
      this.windHeld = this.rewinding = false;
      this.reserve = Math.min(1, this.reserve + dt * 0.24);
      return;
    }
    if (!this.windHeld) {
      this.windHeld = true;
      if (this.reserve > 0 && this.cast('rewind')) {
        this.rewinding = true;
        this.emit('rewind');
      }
    }
    if (this.rewinding) {
      this.reserve = Math.max(0, this.reserve - dt * this.flow * 0.255);
      if (!this.reserve) this.rewinding = false;
    }
  }
  windDrawing(dt) {
    if (!this.transfer) return;
    const coupled = this.near(this.plates === 0 ? relay : uplink, 8);
    this.transfer.progress += (this.rewinding && coupled ? -0.78 : 0.17) * dt;
    if (this.transfer.progress >= 1) this.transfer.progress = 0.16;
    if (this.transfer.progress > 0) return;
    this.transfer = null;
    this.plates++;
    this.reserve = 1;
    this.emit('withdraw', this.plates);
    this.save(this.plates === 1 ? 1 : 3);
  }
  corePulse(eye) {
    const origin = pos(heart);
    const overload = ++this.coreShots % 3 === 0;
    this.bolts.push({
      id: ++this.serial,
      core: true,
      overload,
      damage: overload ? COMBAT.overloadDamage : COMBAT.clockDamage,
      origin,
      pos: origin.clone(),
      dir: eye.clone().sub(origin).normalize(),
      speed: 6.4,
      age: 0,
    });
    this.emit('corePulse', origin);
    if (overload) this.emit('overload');
  }
  moveBolts(dt) {
    const worldDt = dt * this.worldRate;
    if (!worldDt) return;
    const reverse = this.rewinding;
    const guards = this.zone === 'bells' ? this.bellEnemies : this.enemies;
    const survivors = [];
    for (const b of this.bolts) {
      const delta = b.speed * worldDt;
      const dir = reverse ? b.dir.clone().negate() : b.dir;
      const distance = Math.abs(delta);
      const wall = obstruction(b.pos, dir, distance, this.unlocked, this.geometry);
      const contact = reverse ? Infinity : bodyContact(b.pos, dir, this.player);
      if (contact <= distance && contact < wall) {
        const impactTime = this.elapsed - dt + (distance ? (dt * contact) / distance : 0);
        this.damage(b.damage, impactTime);
        if (this.mode !== 'playing') break;
        continue;
      }
      if (wall <= distance) continue;
      b.pos.addScaledVector(b.dir, delta);
      b.age += worldDt;
      if (reverse && b.age <= 0) {
        if (b.core && this.seals > 0) {
          this.seals--;
          this.returns++;
          this.reserve = Math.min(1, this.reserve + 0.27);
          this.coreTimer = 1.1;
          this.emit('seal', this.seals);
        } else if (!b.core && guards[b.owner]?.health > 0) {
          this.returns++;
          this.hitSentry(guards[b.owner], 2, null, true);
        }
        continue;
      }
      if (b.age > 8) continue;
      survivors.push(b);
    }
    this.bolts = survivors;
  }
  fail(reason) {
    if (this.mode === 'playing') {
      this.mode = 'dead';
      this.emit('dead', reason);
    }
  }
  damage(amount = COMBAT.sentryDamage, time = this.elapsed) {
    if (this.mode !== 'playing' || amount <= 0) return;
    if (this.parryingAt(time)) {
      this.parries++;
      this.emit('parry', amount);
      return;
    }
    if (this.shieldUp && this.shieldCharge > 0) {
      const absorbed = Math.min(amount, this.shieldCharge);
      this.shieldCharge -= absorbed;
      amount -= absorbed;
      this.emit(this.shieldCharge > 0 ? 'block' : 'shieldSpent', absorbed);
    }
    if (amount <= 0) return;
    this.health = Math.max(0, this.health - amount);
    this.emit('hurt', amount);
    if (!this.health)
      this.fail(
        this.zone === 'core'
          ? 'Heir’s clock pulse broke your link.'
          : 'The sentries broke your carrier signal.',
      );
  }
  tick(dt, input) {
    if (this.mode !== 'playing') return;
    const p = this.player;
    this.flow = Math.hypot(input.forward, input.strafe) > 0.04 ? 1 : 0;
    if (this.inCombat) {
      this.setShield(!!input.shield);
      this.wind(dt, !!input.rewind);
      if (input.fire) this.shoot();
    }
    if (!this.shieldHeld)
      this.shieldCharge = Math.min(
        COMBAT.shieldCapacity,
        this.shieldCharge + dt * COMBAT.shieldRegen * (this.elapsed < this.rhythm.recoveryUntil ? 2 : 1),
      );
    this.elapsed += dt;
    p.yaw += input.turn * 1.62 * dt;
    p.pitch = clamp(p.pitch + input.aim * 1.13 * dt, -1.28, 1.29);
    if (!this.flow) {
      this.pendingBeatStep = null;
      if (p.grounded && !p.slide) p.speed = p.vx = p.vz = 0;
      return;
    }
    const wd = dt * this.worldRate;
    this.worldTime += wd;
    p.tick(
      dt,
      input,
      this.unlocked,
      this.emit,
      this.geometry,
      this.elapsed < this.rhythm.speedUntil ? 1.25 : 1,
      this.zone === 'roofs',
    );
    this.confirmStep();
    if (p.y < -7.5) {
      this.fail(
        this.zone === 'bells'
          ? 'Your signal fell into the slag channel.'
          : 'Your signal dropped below the roofline.',
      );
      return;
    }
    if (p.gait - this.lastStep > 2.17) {
      this.lastStep = p.gait;
      this.emit('step');
    }
    if (this.zone === 'foundry' || this.zone === 'return') return;
    if (this.zone === 'bells') {
      attackFoundry(this, dt);
      if (this.mode !== 'playing') return;
      flyRockets(this, dt);
      this.moveBolts(dt);
      return;
    }
    const eye = this.eye();
    if (this.zone === 'core') {
      flyRockets(this, dt);
      if (this.seals && !this.rewinding && !this.coreDestroyed) {
        this.coreTimer -= dt;
        if (this.coreTimer <= 0) {
          this.corePulse(eye);
          this.coreTimer = 2.7;
        }
      }
      this.moveBolts(dt);
      return;
    }
    this.windDrawing(dt);
    if (
      this.unlocked &&
      !this.spanLatched &&
      this.rewinding &&
      p.z < -66 &&
      p.z > -87 &&
      Math.abs(p.x) < 5.5
    ) {
      this.spanLift = Math.min(1, this.spanLift + dt * 0.96);
      if (this.spanLift === 1) {
        this.spanLatched = true;
        this.emit('span');
      }
    }
    for (const e of this.enemies) {
      if (e.health <= 0) continue;
      e.flash = Math.max(0, e.flash - dt);
      e.clock += wd;
      e.pos.set(
        e.x + Math.sin(e.phase + e.clock * 0.73) * e.radius,
        e.y + Math.sin(e.phase + e.clock * 1.56) * 0.29,
        e.z + Math.sin(e.phase + e.clock * 0.57) * 0.52,
      );
      const d = e.pos.distanceTo(eye);
      e.aggro = d < (e.group === 1 ? 22 : 24) && (e.group === 1 || this.unlocked);
      if (!e.aggro || this.rewinding) continue;
      e.timer -= wd;
      if (e.timer <= 0) {
        const dir = eye
          .clone()
          .add(new Vector3(p.vx * 0.075, -0.23, p.vz * 0.075))
          .sub(e.pos)
          .normalize();
        if (obstruction(e.pos, dir, d, this.unlocked, this.geometry) < d - 1.0) {
          e.timer = 0.22;
          continue;
        }
        const start = e.pos.clone().addScaledVector(dir, 0.81);
        this.bolts.push({
          id: ++this.serial,
          owner: e.id,
          damage: e.hp === 3 ? COMBAT.heavyDamage : COMBAT.sentryDamage,
          pos: start,
          dir,
          speed: e.hp === 3 ? 8.4 : 7.45,
          age: 0,
        });
        e.timer = e.fire;
        this.emit('hostileShot', start);
      }
    }
    flyRockets(this, dt);
    this.moveBolts(dt);
    if (this.mode !== 'playing') return;
    spools.forEach((spot, i) => {
      if (!this.collected[i] && planar(p, spot) < 1.45 && Math.abs(eye.y - spot.y) < 2.2) {
        this.collected[i] = true;
        this.emit('spool', i);
      }
    });
    if (p.z < -6 && !this.flags.has('gap')) {
      this.flags.add('gap');
      this.emit('radio', 'gap');
    }
    if (p.z < -32.4 && !this.flags.has('pulses')) {
      this.flags.add('pulses');
      this.emit('radio', 'pulses');
    }
    if (this.unlocked && this.checkpoint === 1 && p.z < -89.5 && p.grounded) this.save(2);
  }
}
