import { Vector3 } from 'three';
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
    this.collected = spools.map(() => false);
    this.bolts = [];
    this.plates = 0;
    this.transfer = null;
    this.spanLift = 0;
    this.spanLatched = false;
    this.seals = SEALS;
    this.coreDestroyed = false;
    this.coreTimer = 1.2;
    this.reserve = 1;
    this.rewinding = false;
    this.windExhausted = false;
    this.returns = 0;
    this.checkpoint = 0;
    this.snap = null;
    this.elapsed = 0;
    this.deaths = 0;
    this.caught = 0;
    this.shots = 0;
    this.hits = 0;
    this.health = 3;
    this.charge = false;
    this.flow = 1;
    this.exert = 0;
    this.aimHeat = 0;
    this.hurtTime = 0;
    this.cooldown = 0;
    this.catchCooldown = 0;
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
  get equipped() {
    return this.introStep === 2;
  }
  get unlocked() {
    return this.plates > 0;
  }
  get geometry() {
    if (this.zone === 'core') return chamberSolids;
    if (this.zone !== 'roofs') return factorySolids;
    return this.spanLatched ? latchedSolids : solids;
  }
  get spawn() {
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
    this.rewinding = this.windExhausted = false;
    this.transfer = null;
    this.coreTimer = 1.4;
    this.charge = false;
    this.flow = zone === 'return' ? 1 : 0.035;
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
  aimHit(origin, dir, forHud = false) {
    const limit = 55,
      wall = obstruction(origin, dir, limit, this.unlocked, this.geometry);
    let best = null,
      distance = Math.min(wall, limit);
    for (const e of this.zone === 'roofs' ? this.enemies : []) {
      if (e.health <= 0) continue;
      const line = e.pos.clone().sub(origin),
        along = line.dot(dir);
      if (along < 0 || along > limit) continue;
      const offsetSq = Math.max(0, line.lengthSq() - along * along);
      const radius = (e.hp === 3 ? 1.06 : 0.88) + Math.min(forHud ? 0.3 : 0.5, along * 0.009);
      if (offsetSq > radius * radius) continue;
      const contact = Math.max(0, along - Math.sqrt(radius * radius - offsetSq));
      if (contact < distance) {
        distance = contact;
        best = e;
      }
    }
    let core = false;
    if (this.zone === 'core' && !this.coreDestroyed) {
      const delta = pos(heart).sub(origin),
        along = delta.dot(dir);
      const offset = delta.lengthSq() - along * along;
      if (along > 0 && offset < 1.65 ** 2) {
        const contact = Math.max(0, along - Math.sqrt(1.65 ** 2 - offset));
        if (contact < distance) {
          core = true;
          distance = contact;
        }
      }
    }
    return { enemy: best, core, distance };
  }
  shoot() {
    if (this.mode !== 'playing' || this.cooldown > 0 || !['roofs', 'core'].includes(this.zone)) return;
    const start = this.eye(),
      dir = this.sight();
    const { enemy, core, distance } = this.aimHit(start, dir),
      charged = this.charge;
    this.charge = false;
    this.shots++;
    this.cooldown = charged ? 0.32 : 0.285;
    this.exert = 0.105;
    this.emit('shot', {
      start,
      end: start.clone().addScaledVector(dir, distance),
      charged,
      hit: !!enemy || core,
    });
    if (core && !this.seals) {
      this.coreDestroyed = true;
      this.bolts = [];
      this.emit('coreBreak', pos(heart));
      this.save(1);
    } else if (core && !this.flags.has('shield')) {
      this.flags.add('shield');
      this.emit('notice', 'The seals turn your shot away. Wind a gold pulse back into the clock.');
    }
    if (enemy) {
      this.hits++;
      this.hitSentry(enemy, charged ? 3 : 1);
    }
  }
  hitSentry(enemy, strength) {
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
    if (this.mode !== 'playing' || this.zone !== 'roofs' || this.catchCooldown > 0) return;
    const nearby = this.catchCandidate();
    if (!nearby) {
      this.catchCooldown = 0.18;
      this.emit('emptyCatch');
      return;
    }
    this.bolts = this.bolts.filter((b) => b !== nearby);
    this.charge = true;
    this.caught++;
    this.catchCooldown = 0.24;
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
    if (this.zone === 'core') {
      if (this.coreDestroyed && this.near(returnGate)) this.enterZone('return');
      return;
    }
    if (this.plates === 2) {
      if (this.near(uplink)) this.enterZone('core');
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
    this.health = 3;
    this.bolts = [];
    this.snap = {
      version: 1,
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
    };
    this.emit('checkpoint', index);
  }
  static validSave(s) {
    if (!s || s.version !== 1 || !['foundry', 'roofs', 'core', 'return'].includes(s.zone)) return false;
    const count = (n, max) => Number.isInteger(n) && n >= 0 && n <= max;
    const platesByCheckpoint = { foundry: [0], roofs: [0, 1, 1, 2], core: [2, 2], return: [2] };
    const stages = platesByCheckpoint[s.zone];
    return (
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
    this.health = 3;
    this.charge = false;
    this.bolts = [];
    this.transfer = null;
    this.spanLift = this.spanLatched ? 1 : 0;
    this.seals = this.coreDestroyed ? 0 : SEALS;
    this.coreTimer = 1.4;
    this.reserve = 1;
    this.windExhausted = this.rewinding = false;
    this.exert = this.aimHeat = 0;
    this.hurtTime = 1;
    this.flow = this.zone === 'roofs' || this.zone === 'core' ? 0.035 : 1;
    this.cooldown = 0.12;
    this.catchCooldown = 0;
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
    if (!held) this.windExhausted = false;
    const active = held && !this.windExhausted && this.reserve > 0;
    if (active && !this.rewinding) this.emit('rewind');
    this.rewinding = active;
    if (active) this.reserve = Math.max(0, this.reserve - dt * 0.255);
    else if (!held) this.reserve = Math.min(1, this.reserve + dt * 0.24);
    if (!this.reserve) this.windExhausted = true;
  }
  windDrawing(dt) {
    if (!this.transfer) return;
    const coupled = this.near(this.plates === 0 ? relay : uplink, 8);
    this.transfer.progress +=
      this.rewinding && coupled ? -0.78 * dt : 0.17 * Math.max(0.25, this.flow) * dt;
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
    this.bolts.push({
      id: ++this.serial,
      core: true,
      origin,
      pos: origin.clone(),
      dir: eye.clone().sub(origin).normalize(),
      speed: 6.4,
      age: 0,
    });
    this.emit('corePulse', origin);
  }
  moveBolts(dt) {
    const reverse = this.rewinding;
    const survivors = [];
    for (const b of this.bolts) {
      const rate = b.core ? Math.max(0.55, this.flow) : this.flow;
      const worldDt = dt * (reverse ? -1.85 : rate);
      const delta = b.speed * worldDt;
      const dir = reverse ? b.dir.clone().negate() : b.dir;
      if (
        obstruction(b.pos, dir, Math.abs(delta), this.unlocked, this.geometry) <
        Math.abs(delta) - 0.02
      )
        continue;
      b.pos.addScaledVector(b.dir, delta);
      b.age += worldDt;
      if (reverse && b.age <= 0) {
        if (b.core && this.seals > 0) {
          this.seals--;
          this.returns++;
          this.reserve = Math.min(1, this.reserve + 0.27);
          this.coreTimer = 1.1;
          this.emit('seal', this.seals);
        } else if (!b.core && this.enemies[b.owner]?.health > 0) {
          this.returns++;
          this.hitSentry(this.enemies[b.owner], 2);
        }
        continue;
      }
      if (b.age > 8) continue;
      const p = this.player;
      const bodyY = clamp(b.pos.y, p.y + 0.3, p.y + p.height - 0.13);
      if (!reverse && Math.hypot(b.pos.x - p.x, b.pos.y - bodyY, b.pos.z - p.z) < 0.48) {
        this.damage();
        if (this.mode !== 'playing') break;
      } else survivors.push(b);
    }
    this.bolts = survivors;
  }
  fail(reason) {
    if (this.mode === 'playing') {
      this.mode = 'dead';
      this.emit('dead', reason);
    }
  }
  damage() {
    if (this.hurtTime > 0 || this.mode !== 'playing') return;
    this.health--;
    this.hurtTime = 1.07;
    this.emit('hurt');
    if (this.health <= 0)
      this.fail(
        this.zone === 'core'
          ? 'Heir’s clock pulse broke your link.'
          : 'The sentries broke your carrier signal.',
      );
  }
  tick(dt, input) {
    if (this.mode !== 'playing') return;
    const p = this.player;
    this.elapsed += dt;
    this.hurtTime = Math.max(0, this.hurtTime - dt);
    this.cooldown = Math.max(0, this.cooldown - dt);
    this.catchCooldown = Math.max(0, this.catchCooldown - dt);
    this.exert = Math.max(0, this.exert - dt);
    p.yaw += input.turn * 1.62 * dt;
    p.pitch = clamp(p.pitch + input.aim * 1.13 * dt, -1.28, 1.29);
    p.tick(dt, input, this.unlocked, this.emit, this.geometry);
    if (p.y < -7.5) {
      this.fail('Your signal dropped below the roofline.');
      return;
    }
    if (p.gait - this.lastStep > 2.17) {
      this.lastStep = p.gait;
      this.emit('step');
    }
    if (this.zone === 'foundry' || this.zone === 'return') {
      this.flow = 1;
      return;
    }
    this.wind(dt, input.rewind);
    if (input.fire) this.shoot();
    this.aimHeat = Math.max(0, this.aimHeat - dt * 2.5);
    const motion = clamp(
      Math.max(
        p.speed / 8.4,
        !p.grounded ? Math.abs(p.vy) / 11 : 0,
        this.exert > 0 ? 0.63 : 0,
        Math.max(this.aimHeat, Math.abs(input.turn), Math.abs(input.aim)) * 0.11,
      ),
      0,
      1,
    );
    this.flow += (0.035 + 0.965 * motion - this.flow) * (1 - Math.exp(-dt * (motion > 0.2 ? 10 : 17)));
    const wd = dt * (this.rewinding ? -1.85 : this.flow);
    const eye = this.eye();
    if (this.zone === 'core') {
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
          pos: start,
          dir,
          speed: e.hp === 3 ? 8.4 : 7.45,
          age: 0,
        });
        e.timer = e.fire;
        this.emit('hostileShot', start);
      }
    }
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
