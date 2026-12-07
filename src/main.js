import './style.css';
import { Run } from './run.js';
import { COMBAT } from './combat.js';
import { Controls } from './controls.js';
import { Sound, lines } from './sound.js';
import { spools } from './course.js';
import { acts, assignment, plateNames, SEALS } from './mission.js';

const $ = (s) => document.querySelector(s);
const app = $('#app'),
  menu = $('#menu'),
  hud = $('#hud'),
  panel = $('#panel'),
  shade = $('#shade'),
  canvas = $('#world');
function read(key, otherwise) {
  try {
    return JSON.parse(localStorage.getItem('ante-motum/' + key)) ?? otherwise;
  } catch {
    return otherwise;
  }
}
function write(key, value) {
  try {
    localStorage.setItem('ante-motum/' + key, JSON.stringify(value));
  } catch {}
}
const options = Object.assign(
  {
    muted: false,
    volume: 0.86,
    musicVolume: 0.76,
    subtitles: true,
    comfort: matchMedia('(prefers-reduced-motion: reduce)').matches,
    sensitivity: 1,
  },
  read('options', {}),
);
const slotKey = 'first-machine/checkpoint';
let saved = read(slotKey, null);
if (!Run.validSave(saved)) saved = null;
let record = read('first-machine/best-seconds', null),
  screen = '',
  panelReturn = 'title',
  view,
  control,
  radioId = null;
let finishCard = null,
  opening = false;
let noticeTime = 0,
  hitTime = 0,
  damageTime = 0,
  uiClock = 0,
  lastHint = '',
  displayTime = 0,
  simulationTime = 0,
  chapterTime = 0;
const run = new Run(onEvent),
  sound = new Sound(options, (id) => {
    radioId = id;
    captions();
  });
const duration = (s, tenths = false) => {
  const ms = Math.floor(s * 10);
  return (
    String(Math.floor(ms / 600)).padStart(2, '0') +
    ':' +
    String(Math.floor(ms / 10) % 60).padStart(2, '0') +
    (tenths ? '.' + (ms % 10) : '')
  );
};
const label = (el, value) => {
  if (el.textContent !== value) el.textContent = value;
};
const toggle = (el, hidden) => {
  if (el.hidden !== hidden) el.hidden = hidden;
};
function captions() {
  const line = lines[radioId];
  const caption = $('#radio-caption');
  const show = line && options.subtitles && !screen;
  toggle(caption, !show);
  if (show) {
    caption.classList.toggle('intercept', line.speaker !== 'Iona');
    label(caption.querySelector('.heir-stamp'), line.speaker === 'Nacre' ? 'N' : 'H');
    label($('#radio-speaker'), line.speaker.toUpperCase());
    label(
      $('#radio-channel'),
      { Heir: '/ INTERCEPT', Nacre: '/ FIELD ISSUE', Iona: '/ DISPATCH' }[line.speaker],
    );
    label($('#subtitle'), line.text);
  }
  $('#radio-preview').classList.toggle('playing', !!radioId);
}
function saveOptions() {
  write('options', options);
  sound.level();
  captions();
  $('#mute use').setAttribute('href', options.muted ? '#volume-off' : '#volume-on');
  label($('#audio-label'), options.muted ? 'Sound off' : 'Sound on');
  $('#mute').setAttribute('aria-label', options.muted ? 'Enable audio' : 'Mute audio');
  $('#mute').title = options.muted ? 'Enable audio' : 'Mute audio';
}
function mode() {
  app.dataset.mode = run.mode;
  app.dataset.zone = run.zone;
  label($('#start-label'), saved ? 'Continue mission' : 'Begin mission');
  toggle($('#new-run'), !saved);
  toggle($('#jump-card'), !(chapterTime > 0 && run.mode === 'playing'));
  toggle(menu, run.mode !== 'title');
  toggle(hud, run.mode === 'title');
  toggle($('#touch'), !(run.mode === 'playing' && control?.touch));
  captions();
}
function closePanel() {
  screen = '';
  panel.hidden = shade.hidden = true;
  if ('inert' in menu) {
    menu.inert = false;
    hud.inert = false;
    $('.mast').inert = false;
  }
  captions();
}
function showPanel(id, brow, title, copy, body, buttons) {
  screen = id;
  panel.hidden = shade.hidden = false;
  if ('inert' in menu) {
    menu.inert = true;
    hud.inert = true;
    $('.mast').inert = true;
  }
  label($('#panel-brow'), brow);
  label($('#panel-title'), title);
  label($('#panel-copy'), copy);
  $('#panel-copy').hidden = !copy;
  $('#panel-body').replaceChildren();
  if (body) $('#panel-body').append(body);
  const actions = $('#panel-actions');
  actions.replaceChildren();
  buttons.forEach(([text, action], i) => {
    const b = document.createElement('button');
    b.className = i === 0 ? 'primary' : 'secondary';
    b.textContent = text;
    b.onclick = action;
    actions.append(b);
  });
  actions.firstElementChild?.focus({ preventScroll: true });
  captions();
}
function list(items, kind = 'binding') {
  const dl = document.createElement('dl');
  dl.className = kind === 'binding' ? 'bindings' : 'stats';
  for (const [name, keys] of items) {
    const row = document.createElement('div');
    row.className = kind;
    dl.append(row);
    const dt = document.createElement('dt'),
      dd = document.createElement('dd');
    dt.textContent = name;
    row.append(dt, dd);
    if (typeof keys === 'string') dd.textContent = keys;
    else
      for (const k of keys) {
        const el = document.createElement('kbd');
        el.textContent = k;
        dd.append(el);
      }
  }
  return dl;
}
function addRecoveredSpools(body) {
  const recovered = spools.filter((_, i) => run.collected[i]);
  if (!recovered.length) return;
  const archive = document.createElement('details');
  archive.className = 'spool-archive';
  const summary = document.createElement('summary');
  summary.textContent = 'Read recovered spools (' + recovered.length + ')';
  archive.append(summary);
  for (const spool of recovered) {
    const title = document.createElement('h3');
    const entry = document.createElement('p');
    title.textContent = spool.title;
    entry.textContent = spool.entry;
    archive.append(title, entry);
  }
  body.append(archive);
}
async function start(useSave = false) {
  if (opening) return;
  closePanel();
  sound.suspend(false);
  sound.clearRadio();
  sound.unlock();
  control.enter();
  if (!view) {
    opening = true;
    menu.inert = true;
    $('#boot').hidden = false;
    try {
      const { View } = await import('./scene.js');
      view = new View(canvas, options);
    } catch (err) {
      console.error(err);
      control.release();
      $('#start').disabled = true;
      showPanel(
        'graphics',
        'RECEIVER OFFLINE',
        'Graphics unavailable',
        'Check the connection and use a browser with WebGL 2 and hardware acceleration enabled.',
        null,
        [['Try again', () => location.reload()]],
      );
      return;
    } finally {
      opening = false;
      menu.inert = !!screen;
      $('#boot').hidden = true;
    }
  }
  sound.setRunning(true);
  if (!useSave || !saved || !run.continueFrom(saved)) run.start();
  mode();
  updateHUD();
}
function resume() {
  if (run.mode !== 'paused') return;
  closePanel();
  sound.suspend(false);
  run.mode = 'playing';
  control.enter();
  mode();
  updateHUD();
}
function back() {
  if (panelReturn === 'pause') pauseMenu();
  else {
    closePanel();
    $('#manual').focus({ preventScroll: true });
  }
}
function fieldManual(from) {
  panelReturn = from;
  const bindings = control?.touch
    ? [
        ['Move and steer', 'Left stick'],
        ['Look around', 'Drag the right side'],
        ['Jump / jump again in midair', 'Tap Jump for each leap'],
        ['Charge in midair', 'Flick the stick twice in one direction'],
        ['Duck under a main', 'Slide while moving'],
        ['Fire the railgun', 'Tap or hold Railgun'],
        ['Launch homing rockets', 'Tap Rockets'],
        ['Raise the shield', 'Hold Shield'],
        ['Catch a red pulse', 'Tap Catch'],
        ['Wind back a sheet or pulse', 'Move while holding Rewind'],
        ['Use a machine', 'Use near its marker'],
      ]
    : [
        ['Move / look', ['W A S D', 'Mouse']],
        ['Jump / jump again in midair', ['Space']],
        ['Air charge', ['Double-tap W, A, S or D']],
        ['Slide / crouch', ['Shift', 'C']],
        ['Fire the railgun', ['LMB', 'F']],
        ['Launch homing rockets', ['E']],
        ['Hold the shield / parry', ['Q']],
        ['Catch a nearby pulse', ['RMB']],
        ['Move while winding back time', ['T', 'W A S D']],
        ['Use a machine or transfer ring', ['G']],
        ['Keyboard look', ['← →', '↑ ↓']],
        ['Pause / retry checkpoint', ['Esc', 'R']],
      ];
  const body = document.createElement('div');
  const plate = document.createElement('div');
  plate.className = 'manual-receiver';
  const image = new Image(120, 98);
  image.src = import.meta.env.BASE_URL + 'art/receiver-study.webp';
  image.alt = 'Red enamel wrist receiver with an analog dial, copper coils and a quartz tip';
  const copy = document.createElement('div');
  const title = document.createElement('h3');
  title.textContent = 'Vesper phase receiver';
  const instructions = document.createElement('p');
  instructions.textContent =
    'Release movement to stop time and gravity, even mid-jump. You can aim, fire or raise your shield while suspended. Move with Rewind held to send pulses and drawings back. The railgun cycles in 2.4 s and rockets reload in 4 s. A fresh shield press cancels all damage for 0.1 s. Hold for 500 points of protection. Release to recover 100 per second. Combat abilities share a one-second cooldown.';
  copy.append(title, instructions);
  plate.append(image, copy);
  body.append(plate, list(bindings));
  addRecoveredSpools(body);
  showPanel(
    'manual',
    'NACRE INDUSTRIES / FIELD ORDERS / 2026',
    'Field manual',
    'You work nights for Nacre Industries, a megacorporation. Heir is sending its own blueprints back to your factory. Pick up your watch in Receiving, withdraw the hand and optic drawings in Vesper, then destroy the clock in its palm.',
    body,
    [['Back', back]],
  );
}
function settings(from) {
  panelReturn = from;
  const group = document.createElement('div');
  group.className = 'settings';
  for (const [name, field, type, lo, hi, step] of [
    ['Master volume', 'volume', 'range', 0, 1, 0.02],
    ['Music volume', 'musicVolume', 'range', 0, 1, 0.02],
    ['Look sensitivity', 'sensitivity', 'range', 0.4, 2, 0.05],
    ['Mute audio', 'muted', 'checkbox'],
    ['Radio subtitles', 'subtitles', 'checkbox'],
    ['Reduced camera motion', 'comfort', 'checkbox'],
  ]) {
    const l = document.createElement('label'),
      input = document.createElement('input'),
      span = document.createElement('span');
    l.className = 'setting';
    span.textContent = name;
    input.type = type;
    l.append(span, input);
    group.append(l);
    if (type === 'checkbox') input.checked = options[field];
    else {
      Object.assign(input, { min: lo, max: hi, step, value: options[field] });
    }
    input.oninput = () => {
      options[field] = type === 'checkbox' ? input.checked : Number(input.value);
      saveOptions();
    };
  }
  const soundtrack = document.createElement('a');
  soundtrack.className = 'soundtrack-link';
  soundtrack.href = import.meta.env.BASE_URL + 'music/before-the-ink-dries.mp3';
  soundtrack.target = '_blank';
  soundtrack.rel = 'noopener';
  soundtrack.textContent = 'Listen to Before the Ink Dries (2:53)';
  group.append(soundtrack);
  showPanel('options', 'RECEIVER / CALIBRATION', 'Options', '', group, [['Done', back]]);
}
function pauseMenu() {
  const sp = run.collected.filter(Boolean).length;
  showPanel(
    'pause',
    'NACRE / TIME HELD',
    'Paused',
    acts[run.zone][1] +
      ' · ' +
      acts[run.zone][2] +
      ' · ' +
      duration(run.elapsed, true) +
      ' · ' +
      sp +
      '/3 spools',
    null,
    [
      ['Resume', resume],
      ['Field manual', () => fieldManual('pause')],
      ['Options', () => settings('pause')],
      ['Title screen', titleScreen],
    ],
  );
}
function pause() {
  if (run.mode !== 'playing') return;
  run.mode = 'paused';
  control.release();
  sound.suspend(true);
  mode();
  pauseMenu();
}
function titleScreen() {
  run.mode = 'title';
  control.release();
  sound.suspend(false);
  sound.setRunning(false);
  sound.clearRadio();
  run.prepare();
  chapterTime = 0;
  closePanel();
  mode();
  $('#start').focus({ preventScroll: true });
}
function retry() {
  if (run.mode !== 'dead') return;
  closePanel();
  sound.suspend(false);
  control.enter();
  run.restart();
  mode();
  updateHUD();
}
function notice(msg, length = 2.4) {
  label($('#notice'), msg);
  noticeTime = length;
  $('#notice').style.opacity = '1';
}
function chapter() {
  const [roman, title, year] = acts[run.zone];
  label($('#jump-card small'), 'ACT ' + roman + ' / ' + year);
  label($('#jump-card strong'), title);
  chapterTime = options.comfort ? 1.4 : 2.05;
  mode();
}
function onEvent(name, arg) {
  if (view) view.event(name, arg);
  if (name === 'radio') {
    sound.radio(arg);
    return;
  }
  sound.effect(name, name === 'shot' && arg?.charged);
  switch (name) {
    case 'start':
      finishCard = null;
      lastHint = '';
      noticeTime = hitTime = damageTime = 0;
      sound.setZone(run.zone, run.coreDestroyed);
      chapter();
      break;
    case 'zone':
      sound.clearRadio();
      sound.setZone(run.zone, run.coreDestroyed);
      noticeTime = 0;
      lastHint = '';
      chapter();
      break;
    case 'drawing':
      notice('Plate 01 · left hand. Issued in 2189, received in 2026.', 3.7);
      break;
    case 'equip':
      notice('Timepiece fitted · transfer ring online', 2.6);
      break;
    case 'withdraw':
      notice('2026 · ' + plateNames[arg - 1] + ' withdrawn from production', 3.6);
      break;
    case 'span':
      notice('The counterweights catch. The span is locked.', 2.4);
      break;
    case 'tap':
      notice(
        'Receiver coupled · hold ' + (control.touch ? 'Rewind' : 'T') + ' to wind the sheet back',
        2.5,
      );
      break;
    case 'seal':
      notice(arg ? 'Clock seal broken · ' + arg + ' left' : 'Clock exposed · fire into the palm', 2.6);
      break;
    case 'coreBreak':
      sound.clearRadio();
      notice('Heir’s clock has stopped · return ring online', 3.5);
      break;
    case 'restart':
      sound.clearRadio();
      sound.setZone(run.zone, run.coreDestroyed);
      chapterTime = 0;
      mode();
      lastHint = '';
      notice('Watch synchronised · ' + acts[run.zone][1], 1.6);
      break;
    case 'parry':
      notice('Perfect guard · ' + Math.ceil(arg) + ' damage avoided', 1.7);
      break;
    case 'shieldSpent':
      notice('Shield spent · release to recharge', 1.45);
      break;
    case 'overload':
      notice('Clock overload · 650 damage incoming', 1.65);
      break;
    case 'emptyCatch':
      notice('Face an incoming pulse when it gets close.', 1.25);
      break;
    case 'catch':
      notice('Pulse caught · railgun overcharged', 1.6);
      break;
    case 'spool':
      notice('Spool recovered · ' + spools[arg].title, 3);
      break;
    case 'checkpoint':
      saved = run.snap;
      write(slotKey, saved);
      if (run.zone === 'roofs' && arg === 2) notice('Exchange reached · checkpoint saved', 1.7);
      break;
    case 'notice':
      notice(arg);
      break;
    case 'wallrun':
      notice('Wall ride', 0.83);
      break;
    case 'doubleJump':
      notice('Second jump', 0.55);
      break;
    case 'airCharge':
      notice('Air charge · ' + arg, 0.55);
      break;
    case 'vault':
      notice('Vault', 0.62);
      break;
    case 'shot':
      if (arg.hit) hitTime = 0.15;
      break;
    case 'hurt':
      damageTime = 0.34;
      break;
    case 'dead':
      control.release();
      sound.clearRadio();
      mode();
      showPanel('dead', 'CARRIER INTERRUPTED', 'Signal lost', arg, null, [
        ['Reconnect', retry],
        ['Title screen', titleScreen],
      ]);
      break;
    case 'win': {
      control.release();
      saved = null;
      write(slotKey, null);
      sound.clearRadio();
      mode();
      const better = record === null || run.elapsed < record;
      if (better) {
        record = run.elapsed;
        write('first-machine/best-seconds', record);
      }
      const body = document.createElement('div');
      body.append(
        list(
          [
            ['Run time', duration(run.elapsed, true)],
            ['Personal best', duration(record, true)],
            ['Drawings withdrawn', run.plates + ' / 2'],
            ['Pulses reversed to source', String(run.returns)],
            ['Cipher spools', run.collected.filter(Boolean).length + ' / 3'],
            ['Pulses caught', String(run.caught)],
            ['Perfect guards', String(run.parries)],
            ['Reconnects', String(run.deaths)],
          ],
          'stat',
        ),
      );
      addRecoveredSpools(body);
      finishCard = () =>
        showPanel(
          'won',
          'NACRE / 2026 / ORDER CLOSED',
          'The last sheet.',
          'The printer stamps VOID where Heir’s signature used to be. Across the glass, its cradle is empty. You take off the watch. Only the clock above the door is still ticking.',
          body,
          [
            ['Replay mission', () => start()],
            ['Title screen', titleScreen],
          ],
        );
      break;
    }
  }
}
function hint(job) {
  const p = run.player,
    t = control.touch;
  const use = t ? 'Use' : 'G',
    wind = t ? 'Rewind + stick' : 'T + WASD';
  if (run.zone === 'foundry' || run.zone === 'return') {
    if (run.near(job[2])) return [use, job[4]];
    return [
      t ? 'Left stick' : 'W A S D',
      t ? 'Move · drag on the right to look' : 'Move · mouse or arrow keys to look',
    ];
  }
  if (run.zone === 'core') {
    if (run.coreDestroyed) return run.near(job[2]) ? [use, job[4]] : null;
    if (!run.seals) return [t ? 'Railgun' : 'LMB / F', job[4]];
    return run.bolts.length
      ? [wind, 'Move to wind the gold pulse back']
      : [t ? 'Left stick' : 'WASD', 'Move to draw a gold pulse'];
  }
  if (run.transfer) return run.near(job[2], 8) ? [wind, job[4]] : ['↗', 'Return to the coupled spool'];
  if (run.catchCandidate())
    return [t ? 'Shield / Catch' : 'Q / RMB', 'Time a shield or catch the incoming pulse'];
  if (run.near(job[2]))
    return run.plates < 2 && run.remaining(run.plates + 1)
      ? [t ? 'Railgun / Rockets' : 'LMB / E', 'Clear the sentries']
      : [use, job[4]];
  if (!p.grounded && !run.flow)
    return [t ? 'Double-flick stick' : 'WASD ×2', 'Air charge in the direction you tap'];
  if (run.unlocked && !run.spanLatched && p.z < -66 && p.z > -83 && Math.abs(p.x) < 5.5)
    return [wind, 'Wind the fallen span back onto its piers'];
  if (p.z > 3.2)
    return [
      t ? 'Left stick' : 'W A S D',
      t
        ? 'Move · drag on the right to look'
        : document.pointerLockElement
          ? 'Move · use the mouse or arrow keys to look'
          : 'Move · drag to look or use arrow keys',
    ];
  if (p.z > -3.5 && p.z < 2.4) return [t ? 'Jump' : 'Space', 'Vault the striped barrier'];
  if (p.z < -7.2 && p.z > -17.7)
    return [t ? 'Jump' : 'Space', 'Jump at the lip. Press again in midair.'];
  if (p.z < -22 && p.z > -30.2) return [t ? 'Slide' : 'Shift / C', 'Slide under the steam main'];
  if (p.z < -35 && p.z > -53 && run.remaining(1) > 0)
    return [t ? 'Rockets / Shield' : 'E / Q', 'Launch homing rockets · hold the shield'];
  if (run.unlocked && p.z < -65.5 && p.z > -84.5)
    return [t ? 'Jump' : 'Space', 'Jump beside the lit wall and keep moving forward'];
  if (p.z < -101.0 && p.z > -111.6) return [t ? 'Jump' : 'Space', 'Leap to the switchboard'];
  return null;
}
function updateHUD() {
  if (run.mode === 'title') return;
  label($('#timer'), duration(run.elapsed, true));
  const job = assignment(run),
    [roman, act, year] = acts[run.zone];
  const conflict = run.zone === 'roofs' || run.zone === 'core';
  app.dataset.equipped = String(run.equipped);
  app.dataset.combat = String(conflict);
  app.classList.toggle('reversing', run.worldRate < 0);
  label($('#section'), job[0]);
  label($('#act-label'), roman + ' / ' + act.toUpperCase() + ' · ' + year);
  label($('#objective'), job[1]);
  toggle($('#origin-ledger'), !conflict);
  const docket = run.coreDestroyed ? 3 : run.plates;
  label($('#origin-state'), ['Printing hand', 'Printing optic', 'Awaiting clock', 'Order void'][docket]);
  [...$('.plate-stamps').children].forEach((stamp, i) => stamp.classList.toggle('void', i < docket));
  const bar = $('#draw-progress');
  toggle(bar, !run.transfer);
  if (run.transfer) {
    label(
      bar.firstElementChild,
      plateNames[run.plates] + ' · ' + Math.round((1 - run.transfer.progress) * 100) + '% withdrawn',
    );
    bar.querySelector('b').style.transform = 'scaleX(' + (1 - run.transfer.progress) + ')';
  }
  label($('#reserve-value'), Math.round(run.reserve * 100) + '%');
  $('.wind-reserve b').style.transform = 'scaleX(' + run.reserve + ')';
  label($('#flow-value'), !run.flow ? 'STOP' : run.rewinding ? 'REV' : '100%');
  for (const bar of $('#flow-meter').children) bar.classList.toggle('on', !!run.flow);
  toggle($('#air-state'), run.player.grounded);
  label($('#air-state'), run.player.airJumpReady ? 'Air jump ready' : 'Air jump spent');
  document
    .querySelectorAll('.integrity i')
    .forEach((x, i) => x.classList.toggle('out', (i * COMBAT.maxHealth) / 3 >= run.health));
  const aim = run.aimHit(run.eye(), run.sight(), true);
  $('#reticle').classList.toggle('target', !!aim.enemy || aim.core);
  $('#reticle').classList.toggle('can-catch', !!run.catchCandidate());
  const remaining = (deadline) => {
    const seconds = run.remainingTime(deadline);
    return seconds ? (Math.ceil(seconds * 10) / 10).toFixed(1) + 's' : 'Ready';
  };
  const rail = remaining(run.railReadyAt),
    rockets = remaining(run.rocketReadyAt);
  const shield = Math.floor(run.shieldCharge + 1e-7);
  label($('#loadout-label'), conflict ? 'NACRE / INDUCTION RAILGUN' : 'NACRE TIMEPIECE');
  label(
    $('#charge-state'),
    !conflict
      ? 'Synchronised'
      : rail !== 'Ready'
        ? 'Cycling · ' + rail
        : run.charge
          ? 'Overcharged'
          : 'Railgun ready',
  );
  label($('#hp-value'), String(Math.ceil(run.health)));
  label($('#gcd-time'), remaining(run.globalReadyAt));
  label($('#rocket-time'), rockets);
  label($('#touch-rail'), rail);
  label($('#touch-rockets'), rockets);
  label($('#touch-shield'), shield + '/' + COMBAT.shieldCapacity);
  label($('#shield-total'), shield + ' / ' + COMBAT.shieldCapacity);
  $('#shield-fill').style.transform = 'scaleX(' + run.shieldCharge / COMBAT.shieldCapacity + ')';
  label($('#collection'), conflict ? run.plates + ' / 2 drawings withdrawn' : 'Origin year 2026');
  const h = hint(job),
    id = h?.join(' ') || '';
  if (lastHint !== id || (h && $('#hint').hidden)) {
    lastHint = id;
    toggle($('#hint'), !h);
    if (h) {
      label($('#hint kbd'), h[0]);
      label($('#hint span'), h[1]);
    }
  }
  const target = job[2],
    dist = Math.round(Math.hypot(target.x - run.player.x, target.z - run.player.z));
  const wp = $('#waypoint'),
    proj = view.project({
      ...target,
      y: target.y + (run.zone === 'roofs' ? 2 : run.zone === 'core' && !run.coreDestroyed ? 0.72 : 0.83),
    });
  toggle(wp, !proj.visible || dist < 3 || run.mode !== 'playing');
  if (!wp.hidden) {
    wp.style.left = proj.x * 100 + '%';
    wp.style.top = proj.y * 100 + '%';
    label(wp.lastElementChild, job[3] + ' · ' + dist + 'm');
  }
}
function escape() {
  if (screen === 'new') {
    closePanel();
    $('#start').focus();
  } else if (screen === 'manual' || screen === 'options') back();
  else if (screen === 'pause') resume();
  else if (run.mode === 'playing') pause();
}
function confirm() {
  if (screen === 'dead') {
    retry();
    return true;
  }
  if (screen === 'pause') {
    resume();
    return true;
  }
  if (!screen && run.mode === 'title') {
    start(!!saved);
    return true;
  }
  return false;
}
$('#start').onclick = () => start(!!saved);
$('#new-run').onclick = () =>
  showPanel(
    'new',
    'NACRE / PERSONNEL',
    'Start a new mission?',
    'This replaces the current checkpoint with a new shift in 2026.',
    null,
    [
      ['Continue current mission', () => start(true)],
      ['Start over', () => start()],
    ],
  );
$('#manual').onclick = () => fieldManual('title');
$('#menu-options').onclick = () => settings('title');
$('#mute').onclick = () => {
  options.muted = !options.muted;
  sound.unlock();
  saveOptions();
};
$('#full').onclick = async () => {
  try {
    if (document.fullscreenElement) await document.exitFullscreen();
    else await app.requestFullscreen();
  } catch {}
};
if (!document.fullscreenEnabled) $('#full').hidden = true;
$('#pause').onclick = pause;
$('#radio-preview').onclick = () => {
  if (radioId || sound.queue.length) {
    sound.clearRadio();
    return;
  }
  sound.unlock();
  sound.clearRadio();
  sound.radio('trace');
};
for (let i = 0; i < 16; i++) $('#flow-meter').append(document.createElement('i'));
[5, 11, 7, 18, 13, 21, 7, 15, 22, 8, 13, 5].forEach((h, i) => {
  const el = document.createElement('i');
  el.style.height = h + 'px';
  el.style.animationDelay = i * -0.078 + 's';
  $('.waveform').append(el);
});
document.addEventListener('keydown', (e) => {
  if (e.key !== 'Tab' || !screen) return;
  const buttons = [...panel.querySelectorAll('button,input,summary,a[href]')];
  if (!buttons.length) return;
  if (e.shiftKey && document.activeElement === buttons[0]) {
    e.preventDefault();
    buttons.at(-1).focus();
  }
  if (!e.shiftKey && document.activeElement === buttons.at(-1)) {
    e.preventDefault();
    buttons[0].focus();
  }
});
saveOptions();
function advance(now = performance.now()) {
  if (now <= simulationTime) return;
  const dt = Math.min(0.12, (now - simulationTime) / 1000);
  simulationTime = now;
  if (run.mode !== 'playing') return;
  const input = control.sample(),
    steps = Math.ceil(dt * 90);
  for (let i = 0; i < steps; i++) run.tick(dt / steps, input);
}
control = new Controls(canvas, run, options, { pause, escape, confirm, advance });
app.classList.toggle('touching', control.touch);
mode();
const frame = (now) => {
  const raw = Math.max(0, (now - displayTime) / 1000);
  displayTime = now;
  const dt = Math.min(0.12, raw);
  advance(now);
  const guard =
    run.inCombat && run.parryingAt()
      ? 'parry'
      : run.inCombat && run.shieldUp && run.shieldCharge > 0
        ? 'up'
        : 'off';
  if (app.dataset.guard !== guard) app.dataset.guard = guard;
  view?.render(dt, run, raw);
  if (run.mode === 'won' && finishCard && view.finaleTime >= 2.55) {
    const show = finishCard;
    finishCard = null;
    show();
  }
  const live = run.mode !== 'paused' && run.mode !== 'dead';
  if (live)
    sound.update(
      dt,
      run.flow,
      run.mode === 'playing',
      run.zone === 'foundry' && !run.introStep && !!run.flow,
      run.worldRate < 0,
    );
  if (run.mode === 'playing') {
    chapterTime = Math.max(0, chapterTime - dt);
    toggle($('#jump-card'), chapterTime === 0);
    noticeTime -= dt;
    hitTime -= dt;
    damageTime -= dt;
    $('#notice').style.opacity = String(Math.max(0, Math.min(1, noticeTime * 3.5)));
    $('#hit-mark').style.opacity = String(Math.max(0, Math.min(1, hitTime * 9)));
    $('#damage-flash').style.opacity = options.comfort ? '0' : String(Math.max(0, damageTime * 1.85));
  } else $('#damage-flash').style.opacity = '0';
  uiClock += dt;
  if (uiClock > 0.075) {
    uiClock = 0;
    updateHUD();
  }
  requestAnimationFrame(frame);
};
displayTime = simulationTime = performance.now();
$('#boot').hidden = true;
requestAnimationFrame(frame);
canvas.addEventListener('webglcontextlost', (e) => {
  e.preventDefault();
  if (run.mode === 'playing') pause();
  $('#boot').hidden = false;
  $('#boot').textContent = 'Graphics connection lost. Waiting for recovery…';
});
canvas.addEventListener('webglcontextrestored', () => {
  $('#boot').hidden = true;
});
