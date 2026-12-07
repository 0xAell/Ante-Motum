import { segmentBoxDistance, solids, SPAWN } from './course.js';

const RADIUS = 0.31,
  HEIGHT = 1.79,
  DUCK = 0.99,
  STEP = 0.59;
const approach = (a, b, max) => a + Math.sign(b - a) * Math.min(Math.abs(b - a), max);
const TAP_WINDOW = 0.26;
const CHARGE_DISTANCE = 4.5;
const bearings = { forward: 0, left: Math.PI / 2, back: Math.PI, right: -Math.PI / 2 };
function overlaps(x, z, b) {
  return x + RADIUS > b.l && x - RADIUS < b.r && z + RADIUS > b.n && z - RADIUS < b.s;
}
function fits(x, y, z, height, unlocked, geometry) {
  return !geometry.some(
    (b) =>
      (b.type !== 'gate' || !unlocked) &&
      overlaps(x, z, b) &&
      y < b.t - 0.009 &&
      y + height > b.b + 0.009,
  );
}
export class Runner {
  constructor() {
    this.reset(SPAWN);
  }
  reset(p) {
    Object.assign(this, {
      ...p,
      vx: 0,
      vz: 0,
      vy: 0,
      yaw: 0,
      pitch: 0,
      height: HEIGHT,
      eye: 1.59,
      grounded: true,
      crouched: false,
      slide: 0,
      slideLock: 0,
      wall: 0,
      wallUsed: false,
      coyote: 0.13,
      jumpBuffer: 0,
      duckBuffer: 0,
      jumpQueued: false,
      airJumpReady: true,
      lastAirTap: null,
      lastAirTapAt: -Infinity,
      slideQueued: false,
      speed: 0,
      gait: 0,
      landKick: 0,
    });
  }
  tapDirection(direction, time, unlocked, geometry) {
    if (this.grounded || !Object.hasOwn(bearings, direction)) return false;
    const interval = time - this.lastAirTapAt;
    if (direction !== this.lastAirTap || interval < 0 || interval > TAP_WINDOW) {
      this.lastAirTap = direction;
      this.lastAirTapAt = time;
      return false;
    }
    this.lastAirTap = null;
    const angle = this.yaw + bearings[direction];
    const dir = { x: -Math.sin(angle), y: 0, z: -Math.cos(angle) };
    const pad = RADIUS - 0.0001;
    let distance = CHARGE_DISTANCE;
    // Sweep the whole body along the tap. A thin interlock can stop even a one-frame charge.
    for (const b of geometry) {
      if (
        (b.type === 'gate' && unlocked) ||
        this.y >= b.t - 0.008 ||
        this.y + this.height <= b.b + 0.004
      )
        continue;
      const bounds = {
        l: b.l - pad,
        r: b.r + pad,
        n: b.n - pad,
        s: b.s + pad,
        b: -Infinity,
        t: Infinity,
      };
      const contact = segmentBoxDistance(this, dir, bounds, distance);
      distance = Math.min(distance, Math.max(0, contact - 0.002));
    }
    if (!distance) return false;
    this.x += dir.x * distance;
    this.z += dir.z * distance;
    this.vx = dir.x * 8.6;
    this.vz = dir.z * 8.6;
    this.speed = 8.6;
    this.wall = 0;
    return true;
  }
  airJump(unlocked, geometry, event) {
    if (this.grounded || !this.airJumpReady || this.coyote > 0 || this.wall > 0) return false;
    if (!fits(this.x, this.y, this.z, HEIGHT, unlocked, geometry)) return false;
    this.vy = 7.65;
    this.airJumpReady = false;
    this.jumpBuffer = this.slide = 0;
    event('doubleJump');
    return true;
  }
  tick(dt, input, unlocked, event, geometry = solids, speedScale = 1, wallRide = true) {
    const active = (b) => b.type !== 'gate' || !unlocked;
    const clear = (x, y, z, h) => fits(x, y, z, h, unlocked, geometry);
    if (this.jumpQueued) this.jumpBuffer = 0.15;
    if (this.slideQueued) this.duckBuffer = 0.18;
    this.jumpQueued = this.slideQueued = false;
    this.slideLock = Math.max(0, this.slideLock - dt);
    this.coyote = this.grounded ? 0.13 : Math.max(0, this.coyote - dt);
    const f = input.forward,
      s = input.strafe;
    const norm = Math.max(1, Math.hypot(f, s));
    const dx = (s * Math.cos(this.yaw) - f * Math.sin(this.yaw)) / norm;
    const dz = (-f * Math.cos(this.yaw) - s * Math.sin(this.yaw)) / norm;
    if (this.duckBuffer > 0 && this.grounded && !this.slideLock && this.speed > 2) {
      this.slide = 0.86;
      this.slideLock = 0.98;
      this.duckBuffer = 0;
      const k = 11.1 / Math.max(0.1, this.speed);
      this.vx *= k;
      this.vz *= k;
      event('slide');
    }
    this.duckBuffer = Math.max(0, this.duckBuffer - dt);
    this.slide = Math.max(0, this.slide - dt);
    this.crouched =
      this.slide > 0 || input.duck || (this.height < HEIGHT && !clear(this.x, this.y, this.z, HEIGHT));
    this.height = this.crouched ? DUCK : HEIGHT;
    const moving = Math.abs(f) + Math.abs(s) > 0.04;
    const maxSpeed = (this.crouched ? 3.9 : 8.6) * speedScale;
    if (this.slide > 0) {
      this.vx *= Math.exp(-0.4 * dt);
      this.vz *= Math.exp(-0.4 * dt);
      this.vx += dx * dt * 1.1;
      this.vz += dz * dt * 1.1;
    } else {
      const acc = (this.grounded ? (moving ? 45 : 48) : moving ? 14 : 4) * dt;
      this.vx = approach(this.vx, dx * maxSpeed, acc);
      this.vz = approach(this.vz, dz * maxSpeed, acc);
    }
    if (this.jumpBuffer > 0 && this.wall > 0) {
      this.vx = -2.8;
      this.vz = -11.4;
      this.vy = 6.4;
      this.wall = 0;
      this.airJumpReady = false;
      this.jumpBuffer = 0;
      event('wallkick');
    } else if (this.jumpBuffer > 0 && this.coyote > 0 && clear(this.x, this.y, this.z, HEIGHT)) {
      this.vy = 8.05;
      this.grounded = false;
      this.coyote = 0;
      this.jumpBuffer = 0;
      this.slide = 0;
      const aheadX = this.x - Math.sin(this.yaw) * 1.45,
        aheadZ = this.z - Math.cos(this.yaw) * 1.45;
      const vault = geometry.some((b) => b.type === 'vault' && overlaps(aheadX, aheadZ, b));
      if (vault) {
        this.vz -= Math.cos(this.yaw) * 1.65;
        this.vx -= Math.sin(this.yaw) * 1.65;
      }
      event(vault ? 'vault' : 'jump');
    } else if (this.jumpBuffer > 0) this.airJump(unlocked, geometry, event);
    this.jumpBuffer = Math.max(0, this.jumpBuffer - dt);
    const onRail =
      wallRide && this.x > 5.66 && this.x < 7.6 && this.z < -69.5 && this.z > -88.5 && this.y > -0.3;
    if (!this.grounded && !this.wallUsed && onRail && this.vz < -2 && f > 0.25) {
      this.wall = 1.42;
      this.wallUsed = true;
      event('wallrun');
    }
    if (this.wall > 0 && onRail && f > 0) {
      this.wall = Math.max(0, this.wall - dt);
      this.vz = -11.25;
      this.vx = approach(this.vx, (6.9 - this.x) * 5, dt * 17);
      this.vy = Math.max(-0.4, this.vy - 14 * dt);
    } else {
      this.wall = 0;
      this.vy = Math.max(-31, this.vy - 21.3 * dt);
    }
    const moveAxis = (axis, amount) => {
      if (!amount) return;
      const x = this.x + (axis === 'x' ? amount : 0),
        z = this.z + (axis === 'z' ? amount : 0);
      let step = this.y;
      for (const b of geometry) {
        if (
          !active(b) ||
          !overlaps(x, z, b) ||
          this.y >= b.t - 0.008 ||
          this.y + this.height <= b.b + 0.004
        )
          continue;
        if (this.grounded && b.t - this.y <= STEP && clear(x, b.t, z, this.height))
          step = Math.max(step, b.t);
        else {
          this[axis === 'x' ? 'vx' : 'vz'] = 0;
          return;
        }
      }
      this[axis] += amount;
      this.y = step;
    };
    moveAxis('x', this.vx * dt);
    moveAxis('z', this.vz * dt);
    const oldY = this.y,
      newY = oldY + this.vy * dt;
    let top = -Infinity,
      ceiling = Infinity;
    for (const b of geometry) {
      if (!active(b) || !overlaps(this.x, this.z, b)) continue;
      if (oldY >= b.t - 0.015 && newY <= b.t + 0.015 && this.vy <= 0) top = Math.max(top, b.t);
      if (oldY + this.height <= b.b + 0.012 && newY + this.height >= b.b && this.vy > 0)
        ceiling = Math.min(ceiling, b.b);
    }
    if (Number.isFinite(top)) {
      this.y = top;
      if (!this.grounded && this.vy < -2.7) {
        this.landKick = Math.min(1, -this.vy / 10);
        event('land');
      }
      this.vy = 0;
      this.grounded = true;
      this.airJumpReady = true;
      this.lastAirTap = null;
      this.wallUsed = false;
      this.wall = 0;
    } else if (Number.isFinite(ceiling)) {
      this.y = ceiling - this.height;
      this.vy = 0;
      this.grounded = false;
    } else {
      this.y = newY;
      this.grounded = false;
    }
    this.speed = Math.hypot(this.vx, this.vz);
    this.eye = approach(this.eye, this.crouched ? 0.85 : 1.59, dt * 6.2);
    this.landKick = Math.max(0, this.landKick - dt * 4.3);
    if (this.grounded && !this.crouched) this.gait += this.speed * dt;
  }
}
