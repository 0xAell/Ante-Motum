import { Vector3 } from 'three';
import { heart, obstruction } from './course.js';

export const COMBAT = Object.freeze({
  gcd: 1,
  railCooldown: 2.4,
  rocketCooldown: 4,
  shieldCapacity: 500,
  shieldRegen: 100,
  parryWindow: 0.1,
  maxHealth: 300,
  sentryDamage: 100,
  heavyDamage: 175,
  clockDamage: 175,
  overloadDamage: 650,
  railRange: 72,
  lockRange: 42,
  rocketSpeed: 25,
});

export const clockTarget = { id: -1, pos: new Vector3(heart.x, heart.y, heart.z) };

// Entry distance along a unit ray, including a projectile that starts inside the hit volume.
export function sphereContact(origin, dir, center, radius) {
  const delta = new Vector3().subVectors(center, origin);
  const outside = delta.lengthSq() - radius * radius;
  if (outside <= 0) return 0;
  const along = delta.dot(dir),
    disc = along * along - outside;
  return along > 0 && disc >= 0 ? along - Math.sqrt(disc) : Infinity;
}

// Sweep the pulse against the player's upright capsule so the parry is evaluated at impact time.
export function bodyContact(origin, dir, player) {
  const low = player.y + 0.3,
    high = player.y + player.height - 0.13,
    radius = 0.48;
  const x = origin.x - player.x,
    z = origin.z - player.z;
  const outside = x * x + z * z - radius * radius;
  if (outside <= 0 && origin.y >= low && origin.y <= high) return 0;
  const a = dir.x * dir.x + dir.z * dir.z,
    b = x * dir.x + z * dir.z;
  const disc = b * b - a * outside;
  let side = Infinity;
  if (a > 1e-10 && disc >= 0) {
    const t = (-b - Math.sqrt(disc)) / a,
      y = origin.y + dir.y * t;
    if (t >= 0 && y >= low && y <= high) side = t;
  }
  const cap = new Vector3(player.x, low, player.z);
  const foot = sphereContact(origin, dir, cap, radius);
  cap.y = high;
  return Math.min(side, foot, sphereContact(origin, dir, cap, radius));
}

export function targets(run) {
  if (run.zone === 'bells')
    return run.bellEnemies.filter((e) => e.section === run.checkpoint && e.health > 0);
  if (run.zone === 'core') return run.coreDestroyed ? [] : [clockTarget];
  if (run.zone !== 'roofs') return [];
  return run.enemies.filter((e) => e.health > 0 && (e.group === 1 || run.unlocked));
}

export function targetRadius(target) {
  if (target.hitRadius) return target.hitRadius;
  return target === clockTarget ? 1.65 : target.hp === 3 ? 1.06 : 0.88;
}

export function rocketLocks(run, origin) {
  const dir = new Vector3();
  return targets(run)
    .filter((target) => {
      dir.subVectors(target.pos, origin);
      const range = dir.length();
      if (range > COMBAT.lockRange) return false;
      if (!range) return true;
      dir.divideScalar(range);
      return obstruction(origin, dir, range, run.unlocked, run.geometry) >= range - targetRadius(target);
    })
    .sort((a, b) => origin.distanceToSquared(a.pos) - origin.distanceToSquared(b.pos));
}

export function launchSalvo(run, origin, locks, damage = 2) {
  const sideways = new Vector3(Math.cos(run.player.yaw), 0, -Math.sin(run.player.yaw));
  const beatCast = damage > 2 ? 'salvo-' + (run.serial + 1) : null;
  for (const [index, side] of [-1, 1].entries()) {
    const target = locks[index % locks.length];
    const dir = target.pos
      .clone()
      .sub(origin)
      .normalize()
      .addScaledVector(sideways, side * 0.72);
    dir.y += 0.38;
    run.rockets.push({
      id: ++run.serial,
      target,
      damage,
      beatCast,
      pos: origin.clone(),
      dir: dir.normalize(),
      age: 0,
    });
  }
}

export function flyRockets(run, dt) {
  if (!run.rockets.length) return;
  const survivors = [],
    desired = new Vector3();
  for (const rocket of run.rockets) {
    if (!rocket.target || (rocket.target !== clockTarget && rocket.target.health <= 0))
      rocket.target = rocketLocks(run, rocket.pos)[0];
    if (rocket.target) {
      desired.subVectors(rocket.target.pos, rocket.pos).normalize();
      rocket.dir.lerp(desired, 1 - Math.exp(-8.5 * dt)).normalize();
    }
    const stride = dt * COMBAT.rocketSpeed;
    const wall = obstruction(rocket.pos, rocket.dir, stride, run.unlocked, run.geometry);
    let victim = null,
      contact = wall;
    for (const target of targets(run)) {
      const hit = sphereContact(rocket.pos, rocket.dir, target.pos, targetRadius(target));
      if (hit < contact && hit <= stride) {
        victim = target;
        contact = hit;
      }
    }
    rocket.pos.addScaledVector(rocket.dir, Math.min(stride, contact));
    rocket.age += dt;
    if (contact <= stride || rocket.age >= 3) {
      run.emit('rocketImpact', rocket.pos.clone());
      if (victim === clockTarget) run.strikeClock();
      else if (victim) run.hitSentry(victim, rocket.damage, rocket.beatCast);
      if (run.coreDestroyed) {
        run.rockets = [];
        return;
      }
    } else survivors.push(rocket);
  }
  run.rockets = survivors;
}
