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
} from './course.js';

const clamp = (v, low, high) => Math.min(high, Math.max(low, v));
const pos = (p) => new Vector3(p.x, p.y, p.z);
const planar = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
export const emptyInput = () => ({ forward: 0, strafe: 0, duck: false, turn: 0, aim: 0, fire: false });

export class Run {
  constructor(emit) {
    this.emit = emit;
    this.player = new Runner();
    this.mode = 'title';
    this.prepare();
  }
  prepare() {
    this.player.reset(SPAWN);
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
    this.unlocked = false;
    this.checkpoint = 0;
    this.snap = null;
    this.elapsed = 0;
    this.deaths = 0;
    this.caught = 0;
    this.shots = 0;
    this.hits = 0;
    this.health = 3;
    this.charge = false;
    this.flow = 0.035;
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
    this.emit('radio', 'arrival');
    this.emit('radio', 'order');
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
      wall = obstruction(origin, dir, limit, this.unlocked);
    let best = null,
      distance = Math.min(wall, limit);
    for (const e of this.enemies) {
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
    return { enemy: best, distance };
  }
  shoot() {
    if (this.mode !== 'playing' || this.cooldown > 0) return;
    const start = this.eye(),
      dir = this.sight();
    const { enemy, distance } = this.aimHit(start, dir),
      charged = this.charge;
    this.charge = false;
    this.shots++;
    this.cooldown = charged ? 0.32 : 0.285;
    this.exert = 0.105;
    this.emit('shot', {
      start,
      end: start.clone().addScaledVector(dir, distance),
      charged,
      hit: !!enemy,
    });
    if (enemy) {
      this.hits++;
      enemy.health -= charged ? 3 : 1;
      enemy.flash = 0.18;
      if (enemy.health <= 0) {
        enemy.health = 0;
        this.emit('break', { id: enemy.id, pos: enemy.pos.clone() });
      } else this.emit('hit', enemy.pos.clone());
    }
  }
  catchCandidate() {
    const eye = this.eye(),
      dir = this.sight();
    let closest = null,
      minDistance = 7;
    for (const b of this.bolts) {
      const delta = b.pos.clone().sub(eye),
        distance = delta.length();
      if (distance >= minDistance) continue;
      delta.normalize();
      if (distance >= 1.65 && delta.dot(dir) <= 0.22) continue;
      if (obstruction(eye, delta, distance, this.unlocked) < distance - 0.22) continue;
      closest = b;
      minDistance = distance;
    }
    return closest;
  }
  catchPulse() {
    if (this.mode !== 'playing' || this.catchCooldown > 0) return;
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
  near(point) {
    return planar(this.player, point) < 3.25 && Math.abs(this.player.y + 1.4 - point.y) < 2.8;
  }
  use() {
    if (this.mode !== 'playing') return;
    if (!this.unlocked && this.near(relay)) {
      if (this.remaining(1)) {
        this.emit('notice', 'Clear the yard sentries to unlock the relay.');
        return;
      }
      this.unlocked = true;
      this.save(1);
      this.emit('relay');
      this.emit('radio', 'relay');
      this.emit('radio', 'trace');
    } else if (this.near(uplink)) {
      if (!this.unlocked) {
        this.emit('notice', 'Trace Heir’s signal at the induction relay first.');
        return;
      }
      if (this.remaining(2)) {
        this.emit('notice', 'Heir’s sentries still hold the aerial.');
        return;
      }
      this.mode = 'won';
      this.bolts = [];
      this.emit('win');
      this.emit('radio', 'silence');
    }
  }
  save(index) {
    this.checkpoint = index;
    this.health = 3;
    this.bolts = [];
    this.snap = {
      enemyHP: this.enemies.map((e) => e.health),
      spools: [...this.collected],
      unlocked: this.unlocked,
    };
    this.emit('checkpoint', index);
  }
  restart() {
    if (this.mode === 'won' || this.mode === 'title') return;
    this.deaths++;
    this.mode = 'playing';
    this.health = 3;
    this.charge = false;
    this.bolts = [];
    this.exert = 0;
    this.hurtTime = 1;
    this.flow = 0.035;
    this.cooldown = 0.12;
    this.catchCooldown = 0;
    this.player.reset([SPAWN, RELAY_SPAWN, EXCHANGE_SPAWN][this.checkpoint]);
    this.lastStep = 0;
    this.enemies.forEach((e, i) => {
      e.health = this.snap ? this.snap.enemyHP[i] : e.hp;
      e.timer = 1.15 + (i % 2) * 0.9;
      e.aggro = false;
      e.clock = 0;
      e.flash = 0;
      e.pos.set(e.x, e.y, e.z);
    });
    this.collected = this.snap ? [...this.snap.spools] : spools.map(() => false);
    this.unlocked = !!this.snap?.unlocked;
    this.emit('restart', this.checkpoint);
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
    if (this.health <= 0) this.fail('The sentries broke your carrier signal.');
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
    p.tick(dt, input, this.unlocked, this.emit);
    if (p.y < -7.5) {
      this.fail('Your signal dropped below the roofline.');
      return;
    }
    if (p.gait - this.lastStep > 2.17) {
      this.lastStep = p.gait;
      this.emit('step');
    }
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
    const wd = dt * this.flow;
    const eye = this.eye();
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
      if (!e.aggro) continue;
      e.timer -= wd;
      if (e.timer <= 0) {
        const dir = eye
          .clone()
          .add(new Vector3(p.vx * 0.075, -0.23, p.vz * 0.075))
          .sub(e.pos)
          .normalize();
        if (obstruction(e.pos, dir, d, this.unlocked) < d - 1.0) {
          e.timer = 0.22;
          continue;
        }
        const start = e.pos.clone().addScaledVector(dir, 0.81);
        this.bolts.push({ id: ++this.serial, pos: start, dir, speed: e.hp === 3 ? 8.4 : 7.45, age: 0 });
        e.timer = e.fire;
        this.emit('hostileShot', start);
      }
    }
    // Iterate a stable copy. A fail, checkpoint, or catch can discard the live projectile list.
    this.bolts = this.bolts.filter((b) => {
      if (this.mode !== 'playing') return false;
      const step = b.speed * wd;
      b.age += wd;
      if (b.age > 7.5 || obstruction(b.pos, b.dir, step, this.unlocked) < step) return false;
      b.pos.addScaledVector(b.dir, step);
      const bodyY = clamp(b.pos.y, p.y + 0.3, p.y + p.height - 0.13);
      if (Math.hypot(b.pos.x - p.x, b.pos.z - p.z, b.pos.y - bodyY) < 0.46) {
        this.damage();
        return false;
      }
      return true;
    });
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
