import './style.css';
import { View } from './scene.js';
import { Run } from './run.js';
import { Controls } from './controls.js';
import { Sound, lines } from './sound.js';
import { relay, uplink, section, spools } from './course.js';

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
    subtitles: true,
    comfort: matchMedia('(prefers-reduced-motion: reduce)').matches,
    sensitivity: 1,
  },
  read('options', {}),
);
let record = read('fastest-seconds', null),
  screen = '',
  panelReturn = 'title',
  view,
  control,
  radioId = null;
let finishCard = null;
let noticeTime = 0,
  hitTime = 0,
  damageTime = 0,
  uiClock = 0,
  lastHint = '',
  displayTime = 0;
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
    caption.classList.toggle('intercept', line.speaker === 'Heir');
    label($('#radio-speaker'), line.speaker.toUpperCase());
    label($('#radio-channel'), line.speaker === 'Heir' ? '/ INTERCEPT' : '/ DISPATCH');
    label($('#subtitle'), line.text);
  }
  const call = $('#ending-call');
  if (call) toggle(call, !(screen === 'won' && radioId === 'silence' && options.subtitles));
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
function start() {
  if (!view) return;
  closePanel();
  sound.suspend(false);
  sound.clearRadio();
  sound.setRunning(true);
  control.enter();
  run.start();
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
        ['Leap, vault, wall ride', 'Jump beside a lit wall'],
        ['Duck under a main', 'Slide while moving'],
        ['Fire, catch or link', 'Labeled action buttons'],
      ]
    : [
        ['Move / look', ['W A S D', 'Mouse']],
        ['Jump / vault / wall ride', ['Space']],
        ['Slide / crouch', ['Shift', 'C']],
        ['Fire pulse', ['LMB', 'F']],
        ['Catch a nearby pulse', ['RMB', 'Q']],
        ['Trace or cut the signal', ['E']],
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
    'Nacre’s wrist unit slows the street when you stand still. The dial rises as you move. Catch a pulse within 7 m to overcharge your next shot.';
  copy.append(title, instructions);
  plate.append(image, copy);
  body.append(plate, list(bindings));
  addRecoveredSpools(body);
  showPanel(
    'manual',
    'NACRE INDUSTRIES / FIELD ORDERS / 2026',
    'Field manual',
    'Destroy Heir in 2189. First, cut the aerial sending its blueprints to our factories in 2026. Iona at Vesper Radio can trace the signal.',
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
  showPanel('options', 'RECEIVER / CALIBRATION', 'Options', '', group, [['Done', back]]);
}
function pauseMenu() {
  const sp = run.collected.filter(Boolean).length;
  showPanel(
    'pause',
    'CARRIER ON HOLD',
    'Paused',
    section(run.player.z) + ' · ' + duration(run.elapsed, true) + ' · ' + sp + '/3 cipher spools',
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
      notice('Nacre jump · 2026 → 2189', 3.4);
      break;
    case 'restart':
      sound.clearRadio();
      lastHint = '';
      notice(arg ? 'Checkpoint restored' : 'Carrier reconnected', 1.6);
      break;
    case 'emptyCatch':
      notice('Face an incoming pulse when it gets close.', 1.25);
      break;
    case 'catch':
      notice('Pulse caught · emitter overcharged', 1.6);
      break;
    case 'spool':
      notice('Spool recovered · ' + spools[arg].title, 3);
      break;
    case 'checkpoint':
      notice(
        arg === 1 ? 'Signal traced to 2026 · checkpoint saved' : 'Exchange reached · checkpoint saved',
        2.0,
      );
      break;
    case 'notice':
      notice(arg);
      break;
    case 'wallrun':
      notice('Wall ride', 0.83);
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
      mode();
      const better = record === null || run.elapsed < record;
      if (better) {
        record = run.elapsed;
        write('fastest-seconds', record);
      }
      const body = document.createElement('div');
      const call = document.createElement('p');
      call.id = 'ending-call';
      call.hidden = true;
      call.textContent = 'Iona · “' + lines.silence.text + '”';
      body.append(
        call,
        list(
          [
            ['Run time', duration(run.elapsed, true)],
            ['Personal best', duration(record, true)],
            ['Cipher spools', run.collected.filter(Boolean).length + ' / 3'],
            ['Pulses caught', String(run.caught)],
            ['Reconnects', String(run.deaths)],
          ],
          'stat',
        ),
      );
      addRecoveredSpools(body);
      finishCard = () =>
        showPanel(
          'won',
          'SPINDLE NINE / LINK SEVERED',
          'Dead air.',
          'Back in 2026, the printers stop halfway down the page. Your watch holds the last signal it picked up. Heir’s core is still ticking beneath the exchange.',
          body,
          [
            ['Run again', start],
            ['Title screen', titleScreen],
          ],
        );
      break;
    }
  }
}
function hint() {
  const p = run.player,
    t = control.touch;
  if (run.catchCandidate()) return [t ? 'Catch' : 'RMB / Q', 'Catch the incoming pulse'];
  if (!run.unlocked && run.near(relay))
    return run.remaining(1)
      ? [t ? 'Fire' : 'LMB / F', 'Clear the two yard sentries']
      : [t ? 'Use' : 'E', 'Trace Heir’s transmission'];
  if (run.unlocked && run.near(uplink))
    return run.remaining(2)
      ? [t ? 'Fire' : 'LMB / F', 'Clear the exchange sentries']
      : [t ? 'Use' : 'E', 'Cut Heir’s link to 2026'];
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
  if (p.z < -7.2 && p.z > -17.7) return [t ? 'Jump' : 'Space', 'Run and jump at the orange lip'];
  if (p.z < -22 && p.z > -30.2) return [t ? 'Slide' : 'Shift / C', 'Slide under the steam main'];
  if (p.z < -35 && p.z > -53 && run.remaining(1) > 0)
    return [t ? 'Fire / Catch' : 'F / Q', 'Fire at sentries · catch a close pulse'];
  if (run.unlocked && p.z < -65.5 && p.z > -84.5)
    return [t ? 'Jump' : 'Space', 'Jump beside the lit wall and keep moving forward'];
  if (p.z < -101.0 && p.z > -111.6) return [t ? 'Jump' : 'Space', 'Leap to the switchboard'];
  return null;
}
function updateHUD() {
  if (run.mode === 'title') return;
  label($('#timer'), duration(run.elapsed, true));
  label($('#section'), section(run.player.z));
  label(
    $('#objective'),
    !run.unlocked
      ? run.player.z > -37
        ? 'Trace Heir’s signal at the induction relay'
        : run.remaining(1)
          ? 'Clear yard sentries · ' + (2 - run.remaining(1)) + '/2'
          : 'Trace the transmission to 2026'
      : run.player.z > -109
        ? 'Reach Heir’s aerial at Spindle Nine'
        : run.remaining(2)
          ? 'Clear exchange sentries · ' + (3 - run.remaining(2)) + '/3'
          : 'Cut Heir’s link to 2026',
  );
  const f = Math.round(run.flow * 100);
  label($('#flow-value'), String(f).padStart(2, '0') + '%');
  [...$('#flow-meter').children].forEach((i, k) =>
    i.classList.toggle('on', k < Math.max(1, Math.round(run.flow * 16))),
  );
  document
    .querySelectorAll('.integrity i')
    .forEach((x, i) => x.classList.toggle('out', i >= run.health));
  $('#reticle').classList.toggle('target', !!run.aimHit(run.eye(), run.sight(), true).enemy);
  $('#reticle').classList.toggle('can-catch', !!run.catchCandidate());
  label($('#charge-state'), run.charge ? 'Overcharged' : 'Pulse online');
  label($('#collection'), run.collected.filter(Boolean).length + ' / 3 cipher spools');
  const h = hint(),
    id = h?.join(' ') || '';
  if (lastHint !== id || (h && $('#hint').hidden)) {
    lastHint = id;
    toggle($('#hint'), !h);
    if (h) {
      label($('#hint kbd'), h[0]);
      label($('#hint span'), h[1]);
    }
  }
  const target = run.unlocked ? uplink : relay,
    dist = Math.round(Math.hypot(target.x - run.player.x, target.z - run.player.z));
  const wp = $('#waypoint'),
    proj = view.project({ ...target, y: target.y + 2.4 });
  toggle(wp, !proj.visible || dist < 3 || run.mode !== 'playing');
  if (!wp.hidden) {
    wp.style.left = proj.x * 100 + '%';
    wp.style.top = proj.y * 100 + '%';
    label(wp.lastElementChild, (run.unlocked ? 'AERIAL' : 'RELAY') + ' · ' + dist + 'm');
  }
}
function escape() {
  if (screen === 'manual' || screen === 'options') back();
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
    start();
    return true;
  }
  return false;
}
$('#start').onclick = start;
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
  sound.radio('arrival');
  sound.radio('order');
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
  const buttons = [...panel.querySelectorAll('button,input,summary')];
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
try {
  view = new View(canvas, options);
  control = new Controls(canvas, run, options, { pause, escape, confirm });
  app.classList.toggle('touching', control.touch);
  mode();
  const frame = (now) => {
    const raw = Math.max(0, (now - displayTime) / 1000);
    displayTime = now;
    const dt = Math.min(0.12, raw);
    if (run.mode === 'playing') {
      const input = control.sample(),
        steps = Math.max(1, Math.ceil(dt / (1 / 90)));
      for (let i = 0; i < steps; i++) run.tick(dt / steps, input);
    }
    view.render(dt, run, raw);
    if (run.mode === 'won' && finishCard && view.finaleTime >= 2.55) {
      const show = finishCard;
      finishCard = null;
      show();
    }
    const live = run.mode !== 'paused' && run.mode !== 'dead';
    if (live) sound.update(dt, run.flow, run.mode === 'playing');
    if (run.mode === 'playing') {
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
  displayTime = performance.now();
  view.render(0, run);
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
} catch (err) {
  console.error(err);
  $('#boot').hidden = true;
  $('#start').disabled = true;
  showPanel(
    'graphics',
    'RECEIVER OFFLINE',
    'Graphics unavailable',
    'Enable hardware acceleration or open this page in a browser with WebGL 2 support.',
    null,
    [['Try again', () => location.reload()]],
  );
}
