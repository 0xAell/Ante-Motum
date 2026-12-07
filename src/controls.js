import { emptyInput } from './run.js';

export class Controls {
  constructor(canvas, run, options, actions) {
    this.run = run;
    this.options = options;
    this.actions = actions;
    this.canvas = canvas;
    this.keys = new Set();
    this.touch = matchMedia('(pointer:coarse)').matches || navigator.maxTouchPoints > 0;
    this.stick = { x: 0, y: 0 };
    this.touchFire = false;
    this.touchDuck = false;
    this.touchRewind = false;
    this.mouseFire = false;
    this.pointerLocked = false;
    this.handledPause = -1000;
    this.drag = null;
    document.addEventListener('keydown', (e) => this.key(e, true));
    document.addEventListener('keyup', (e) => this.key(e, false));
    canvas.addEventListener('mousedown', (e) => {
      if (run.mode !== 'playing') return;
      if (e.button === 2) {
        run.catchPulse();
        e.preventDefault();
        return;
      }
      if (e.button === 0) {
        this.mouseFire = true;
        run.shoot();
      }
      if (!document.pointerLockElement) this.drag = { x: e.clientX, y: e.clientY };
    });
    window.addEventListener('mouseup', () => {
      this.mouseFire = false;
      this.drag = null;
    });
    window.addEventListener('mousemove', (e) => {
      if (run.mode !== 'playing') return;
      if (document.pointerLockElement === canvas) this.look(e.movementX, e.movementY);
      else if (this.drag) {
        this.look(e.clientX - this.drag.x, e.clientY - this.drag.y);
        this.drag = { x: e.clientX, y: e.clientY };
      }
    });
    canvas.addEventListener('contextmenu', (e) => e.preventDefault());
    document.addEventListener('pointerlockchange', () => {
      const locked = document.pointerLockElement === canvas;
      if (this.pointerLocked && !locked && run.mode === 'playing') {
        actions.pause();
        this.handledPause = performance.now();
      }
      this.pointerLocked = locked;
    });
    window.addEventListener('blur', () => {
      this.clear();
      if (run.mode === 'playing') actions.pause();
    });
    document.addEventListener('visibilitychange', () => {
      if (document.hidden && run.mode === 'playing') actions.pause();
    });
    this.bindTouch();
  }
  enter() {
    this.clear();
    if (!this.touch && this.canvas.requestPointerLock) {
      try {
        const p = this.canvas.requestPointerLock();
        if (p?.catch) p.catch(() => {});
      } catch {}
    }
  }
  release() {
    this.clear();
    if (document.pointerLockElement === this.canvas) document.exitPointerLock();
  }
  clear() {
    this.keys.clear();
    this.mouseFire = this.touchFire = this.touchDuck = this.touchRewind = false;
    this.drag = null;
    this.stick = { x: 0, y: 0 };
    const knob = document.querySelector('#stick div');
    if (knob) knob.style.transform = '';
  }
  look(x, y, touch = false) {
    const s = (touch ? 0.0044 : 0.00194) * this.options.sensitivity,
      p = this.run.player;
    p.yaw -= x * s;
    p.pitch = Math.max(-1.28, Math.min(1.29, p.pitch - y * s));
    this.run.aimHeat = Math.min(1, (Math.abs(x) + Math.abs(y)) * 0.09);
  }
  key(e, down) {
    if (!down) {
      this.keys.delete(e.code);
      return;
    }
    if (e.code === 'Escape' && !e.repeat) {
      e.preventDefault();
      if (performance.now() - this.handledPause > 250) this.actions.escape();
      return;
    }
    if (this.run.mode !== 'playing') {
      if (
        e.code === 'Enter' &&
        !e.repeat &&
        !['BUTTON', 'INPUT'].includes(document.activeElement?.tagName)
      ) {
        if (this.actions.confirm()) e.preventDefault();
      }
      return;
    }
    if (
      ![
        'KeyW',
        'KeyS',
        'KeyA',
        'KeyD',
        'ArrowUp',
        'ArrowDown',
        'ArrowLeft',
        'ArrowRight',
        'KeyF',
        'KeyE',
        'KeyQ',
        'KeyT',
        'KeyC',
        'ControlLeft',
        'ControlRight',
        'ShiftLeft',
        'ShiftRight',
        'Space',
        'KeyR',
        'KeyP',
      ].includes(e.code)
    )
      return;
    e.preventDefault();
    this.keys.add(e.code);
    if (e.repeat) return;
    const p = this.run.player;
    if (e.code === 'Space') p.jumpQueued = true;
    if (['KeyC', 'ShiftLeft', 'ShiftRight', 'ControlLeft', 'ControlRight'].includes(e.code))
      p.slideQueued = true;
    if (e.code === 'KeyQ') this.run.catchPulse();
    if (e.code === 'KeyE') this.run.use();
    if (e.code === 'KeyF') this.run.shoot();
    if (e.code === 'KeyR') this.run.restart();
    if (e.code === 'KeyP') this.actions.pause();
  }
  sample() {
    const k = (code) => (this.keys.has(code) ? 1 : 0);
    return {
      ...emptyInput(),
      forward: Math.max(-1, Math.min(1, k('KeyW') - k('KeyS') - this.stick.y)),
      strafe: Math.max(-1, Math.min(1, k('KeyD') - k('KeyA') + this.stick.x)),
      turn: k('ArrowLeft') - k('ArrowRight'),
      aim: k('ArrowUp') - k('ArrowDown'),
      duck:
        this.touchDuck ||
        ['KeyC', 'ShiftLeft', 'ShiftRight', 'ControlLeft', 'ControlRight'].some((n) => this.keys.has(n)),
      fire: this.mouseFire || this.touchFire || this.keys.has('KeyF'),
      rewind: this.touchRewind || this.keys.has('KeyT'),
    };
  }
  bindTouch() {
    const pad = document.querySelector('#stick'),
      knob = pad.firstElementChild,
      look = document.querySelector('#look-zone');
    let padId = null,
      lookId = null,
      last = null;
    const move = (e) => {
      if (padId !== e.pointerId) return;
      const rect = pad.getBoundingClientRect();
      let x = (e.clientX - rect.x - rect.width / 2) / (rect.width * 0.35),
        y = (e.clientY - rect.y - rect.height / 2) / (rect.height * 0.35);
      const mag = Math.max(1, Math.hypot(x, y));
      x /= mag;
      y /= mag;
      this.stick = { x, y };
      knob.style.transform = 'translate(' + x * 30 + 'px,' + y * 30 + 'px)';
    };
    pad.addEventListener('pointerdown', (e) => {
      if (padId !== null) return;
      e.preventDefault();
      padId = e.pointerId;
      pad.setPointerCapture(padId);
      move(e);
    });
    pad.addEventListener('pointermove', move);
    const endPad = (e) => {
      if (e.pointerId === padId) {
        padId = null;
        this.stick = { x: 0, y: 0 };
        knob.style.transform = '';
      }
    };
    for (const name of ['pointerup', 'pointercancel', 'lostpointercapture'])
      pad.addEventListener(name, endPad);
    look.addEventListener('pointerdown', (e) => {
      if (lookId !== null) return;
      e.preventDefault();
      lookId = e.pointerId;
      look.setPointerCapture(lookId);
      last = [e.clientX, e.clientY];
    });
    look.addEventListener('pointermove', (e) => {
      if (e.pointerId !== lookId || !last) return;
      this.look(e.clientX - last[0], e.clientY - last[1], true);
      last = [e.clientX, e.clientY];
    });
    for (const name of ['pointerup', 'pointercancel', 'lostpointercapture'])
      look.addEventListener(name, (e) => {
        if (e.pointerId === lookId) {
          lookId = null;
          last = null;
        }
      });
    document.querySelectorAll('[data-action]').forEach((b) => {
      b.addEventListener('pointerdown', (e) => {
        e.preventDefault();
        b.setPointerCapture(e.pointerId);
        if (this.run.mode !== 'playing') return;
        switch (b.dataset.action) {
          case 'jump':
            this.run.player.jumpQueued = true;
            break;
          case 'slide':
            this.touchDuck = true;
            this.run.player.slideQueued = true;
            break;
          case 'fire':
            this.touchFire = true;
            this.run.shoot();
            break;
          case 'catch':
            this.run.catchPulse();
            break;
          case 'rewind':
            this.touchRewind = true;
            break;
          case 'use':
            this.run.use();
            break;
        }
      });
      for (const name of ['pointerup', 'pointercancel', 'lostpointercapture'])
        b.addEventListener(name, () => {
          if (b.dataset.action === 'fire') this.touchFire = false;
          if (b.dataset.action === 'slide') this.touchDuck = false;
          if (b.dataset.action === 'rewind') this.touchRewind = false;
        });
    });
  }
}
