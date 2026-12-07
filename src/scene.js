import * as T from 'three';
import { createSkyline } from './skyline.js';
import { createArchitecture } from './architecture.js';
import { createActors, makeGauntlets } from './actors.js';

function rainField(scene) {
  const n = 360,
    buffer = new Float32Array(n * 6),
    seeds = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) {
    seeds[i * 3] = Math.random();
    seeds[i * 3 + 1] = Math.random();
    seeds[i * 3 + 2] = Math.random();
  }
  const g = new T.BufferGeometry(),
    a = new T.BufferAttribute(buffer, 3);
  a.setUsage(T.DynamicDrawUsage);
  g.setAttribute('position', a);
  const m = new T.LineBasicMaterial({
    color: '#ecbad0',
    transparent: true,
    opacity: 0.185,
    depthWrite: false,
    toneMapped: false,
  });
  const obj = new T.LineSegments(g, m);
  obj.frustumCulled = false;
  scene.add(obj);
  let clock = 0;
  return (dt, camera, low) => {
    clock = (clock + dt) % 10000;
    obj.visible = !low;
    if (low) return;
    for (let i = 0; i < n; i++) {
      const j = i * 3,
        k = i * 6,
        x = ((seeds[j] * 27 + clock * 0.95) % 27) - 13.5,
        y = ((((seeds[j + 1] * 13 - clock * 10.5) % 13) + 13) % 13) - 3.5,
        z = seeds[j + 2] * 25 - 18;
      buffer[k] = x;
      buffer[k + 1] = y;
      buffer[k + 2] = z;
      buffer[k + 3] = x - 0.024;
      buffer[k + 4] = y + 0.29;
      buffer[k + 5] = z + 0.016;
    }
    a.needsUpdate = true;
    obj.position.set(camera.position.x, camera.position.y, camera.position.z);
  };
}
export class View {
  constructor(canvas, options) {
    this.options = options;
    this.scene = new T.Scene();
    this.scene.fog = new T.FogExp2('#937c8d', 0.009);
    this.renderer = new T.WebGLRenderer({
      canvas,
      antialias: true,
      powerPreference: 'high-performance',
      alpha: false,
    });
    this.renderer.outputColorSpace = T.SRGBColorSpace;
    this.renderer.shadowMap.enabled = true;
    this.renderer.shadowMap.type = T.PCFShadowMap;
    this.renderer.autoClear = false;
    this.cam = new T.PerspectiveCamera(68, 1, 0.055, 520);
    this.scene.add(new T.HemisphereLight('#ffd3ca', '#6a7186', 1.93));
    const sun = new T.DirectionalLight('#ffcca0', 2.43);
    sun.position.set(29, 41, -46);
    sun.castShadow = true;
    sun.shadow.mapSize.setScalar(matchMedia('(pointer:coarse)').matches ? 512 : 1024);
    Object.assign(sun.shadow.camera, {
      near: 0.5,
      far: 124,
      left: -24,
      right: 24,
      top: 27,
      bottom: -27,
    });
    sun.shadow.camera.updateProjectionMatrix();
    sun.shadow.bias = -0.00045;
    sun.shadow.normalBias = 0.035;
    this.sun = sun;
    this.scene.add(sun, sun.target);
    const blue = new T.DirectionalLight('#8adbdc', 1.02);
    blue.position.set(-32, 12, 20);
    this.scene.add(blue);
    this.sky = createSkyline(T, this.scene);
    this.arch = createArchitecture(this.scene);
    this.actors = createActors(this.scene);
    this.rain = rainField(this.scene);
    this.armScene = new T.Scene();
    this.armCam = new T.PerspectiveCamera(59, 1, 0.01, 8);
    this.hand = makeGauntlets();
    this.hand.arms.scale.setScalar(0.9);
    this.armScene.add(this.hand.arms);
    this.armScene.add(new T.HemisphereLight('#f9d6bc', '#7a899d', 1.88));
    const key = new T.DirectionalLight('#ffd0a1', 2.5);
    key.position.set(3, 4, -2);
    this.armScene.add(key);
    const fill = new T.DirectionalLight('#96ebe4', 1.08);
    fill.position.set(-2, 1, 1);
    this.armScene.add(fill);
    this.time = 0;
    this.finaleTime = 0;
    this.startEye = new T.Vector3();
    this.startLook = new T.Quaternion();
    this.finaleCam = new T.PerspectiveCamera();
    this.finaleCam.position.set(-3.7, 5.6, -151.5);
    this.finaleCam.lookAt(-1, 7.35, -165);
    this.kick = 0;
    this.lift = 0;
    this.roll = 0;
    this.fov = 68;
    this.pixelLimit = Math.min(devicePixelRatio || 1, 1.65);
    this.qualityTime = 0;
    this.frameSamples = 0;
    this.resize();
    window.addEventListener('resize', () => this.resize());
  }
  resize() {
    const w = window.innerWidth,
      h = window.innerHeight;
    this.renderer.setPixelRatio(this.pixelLimit);
    this.renderer.setSize(w, h, false);
    this.cam.aspect = this.armCam.aspect = w / h;
    const narrow = 1 - T.MathUtils.smoothstep(this.armCam.aspect, 0.5, 1.05);
    this.hand.right.scale.setScalar(0.88 - 0.27 * narrow);
    this.hand.left.scale.setScalar(0.88 - 0.27 * narrow);
    this.handSide = Math.min(0.355, this.armCam.aspect * (0.188 - 0.052 * narrow));
    this.handHeight = -0.257 + 0.022 * narrow;
    this.cam.updateProjectionMatrix();
    this.armCam.updateProjectionMatrix();
  }
  event(kind, arg) {
    if (kind === 'win') {
      this.finaleTime = 0;
      this.startEye.copy(this.cam.position);
      this.startLook.copy(this.cam.quaternion);
    }
    if (kind === 'start') this.hand.fitReceiver();
    let muzzle;
    if (kind === 'shot') {
      this.kick = 1;
      // The hands use a separate FOV. Project the actual quartz tip through both cameras
      // so the pulse begins at the visible aperture during recoil, wall rides, and on phones.
      muzzle = this.hand.aperture.getWorldPosition(new T.Vector3()).project(this.armCam);
      muzzle.z = 0.5;
      muzzle
        .unproject(this.cam)
        .sub(this.cam.position)
        .normalize()
        .multiplyScalar(0.66)
        .add(this.cam.position);
    }
    if (kind === 'vault' || kind === 'wallkick' || kind === 'catch') this.lift = 1;
    if (kind === 'restart' || kind === 'start') {
      this.kick = this.lift = this.roll = 0;
    }
    this.actors.trigger(kind, arg, muzzle);
  }
  project(point) {
    const v = new T.Vector3(point.x, point.y, point.z).project(this.cam);
    return {
      x: v.x * 0.5 + 0.5,
      y: 0.5 - v.y * 0.5,
      visible: v.z > 0 && v.z < 1 && Math.abs(v.x) < 0.94 && Math.abs(v.y) < 0.8,
    };
  }
  render(dt, run, rawDt = dt) {
    const play = run.mode === 'playing',
      title = run.mode === 'title',
      win = run.mode === 'won',
      moving = play || title || win;
    const rt = moving ? dt : 0,
      world = play ? dt * run.flow : title ? dt * 0.51 : win ? dt : 0;
    this.time += rt;
    const t = this.time,
      p = run.player,
      calm = this.options.comfort;
    if (title) {
      this.cam.position.set(
        -0.93 + (calm ? 0 : Math.sin(t * 0.13) * 0.24),
        3.42 + (calm ? 0 : Math.sin(t * 0.2) * 0.06),
        9.8,
      );
      this.cam.lookAt(0.67, 4.47, -36);
      this.fov = this.cam.aspect < 0.74 ? 77 : 61;
    } else if (win) {
      this.finaleTime += rt;
      const j = calm ? 0 : T.MathUtils.smoothstep(this.finaleTime, 0, 2.45);
      this.cam.position.copy(this.startEye).lerp(this.finaleCam.position, j);
      this.cam.quaternion.copy(this.startLook).slerp(this.finaleCam.quaternion, j);
      this.fov += (67 - this.fov) * (1 - Math.exp(-rt * 2.4));
    } else {
      const bob = calm
        ? 0
        : p.grounded && !p.crouched
          ? Math.sin(p.gait * 2.9) * Math.min(p.speed / 8, 1) * 0.025
          : 0;
      const tilt = calm
        ? 0
        : p.wall > 0
          ? -0.125
          : p.slide > 0
            ? 0.039
            : -p.vx * Math.cos(p.yaw) * 0.003;
      const f = 1 - Math.exp(-rt * 8.9);
      this.roll += (tilt - this.roll) * f;
      this.cam.position.set(p.x, p.y + p.eye + bob - (calm ? 0 : p.landKick * 0.078), p.z);
      this.cam.rotation.order = 'YXZ';
      this.cam.rotation.set(p.pitch + (calm ? 0 : this.kick * 0.013), p.yaw, this.roll, 'YXZ');
      const target =
        (this.cam.aspect < 0.78 ? 78 : 71) + (calm ? 0 : p.speed * 0.5 + (p.wall > 0 ? 3.2 : 0));
      this.fov += (target - this.fov) * f;
    }
    this.cam.fov = this.fov;
    this.cam.updateProjectionMatrix();
    const lightZ = title ? -5 : p.z - 7;
    this.sun.position.set(30, 42, lightZ - 38);
    this.sun.target.position.set(0, 0, lightZ);
    this.sky.update(rt, world, this.cam);
    this.arch.update(world, run);
    this.actors.update(rt, world, run, this.cam, t);
    this.rain(world, this.cam, calm);
    this.renderer.clear();
    this.renderer.render(this.scene, this.cam);
    if (!title && !win) {
      const side = this.handSide;
      this.kick = Math.max(0, this.kick - rt * 7);
      this.lift = Math.max(0, this.lift - rt * 2);
      const sway = calm ? 0 : Math.sin(p.gait * 1.45) * Math.min(1, p.speed / 8) * 0.013;
      const walking = p.speed / 8,
        air = p.grounded ? 0 : 0.034;
      this.hand.right.position.set(
        side + sway,
        this.handHeight + air + Math.abs(sway) * 0.36 + p.landKick * 0.011,
        -0.478 + this.kick * 0.084,
      );
      this.hand.right.rotation.set(
        0.39 + this.kick * 0.25 + this.lift * 0.18,
        0.52 + p.wall * 0.037,
        -0.105 - sway * 2.8,
      );
      this.hand.left.position.set(
        -side - sway,
        -0.359 + air + this.lift * 0.089 + (p.wall > 0 ? 0.057 : 0),
        -0.438 - sway * 2.4,
      );
      this.hand.left.rotation.set(0.4 + walking * 0.04, -0.11, 0.24 + this.lift * 0.28);
      this.hand.illuminate(run.charge, this.kick, t, run.flow, rt);
      this.renderer.clearDepth();
      this.renderer.render(this.armScene, this.armCam);
    }
    if (play && rawDt < 0.2) {
      this.qualityTime += rawDt;
      this.frameSamples++;
      if (this.frameSamples >= 100) {
        const mean = this.qualityTime / this.frameSamples;
        if (mean > 0.033 && this.pixelLimit > 0.85) {
          this.pixelLimit = Math.max(0.85, this.pixelLimit * 0.85);
          this.resize();
        }
        this.frameSamples = 0;
        this.qualityTime = 0;
      }
    }
  }
}
