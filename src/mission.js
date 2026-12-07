import { bench, heart, jumpGate, printer, relay, returnGate, section, uplink } from './course.js';

import { consoleAt, galleries } from './bell-foundry.js';

export const plateNames = ['Left hand', 'Optical array'];
export const SEALS = 3;
export const acts = {
  foundry: ['I', 'Receiving', '2026'],
  roofs: ['II', 'Dead Air', '2189'],
  bells: ['III', 'The Bell Foundry', '2189'],
  core: ['IV', 'The First Machine', '2189'],
  return: ['V', 'Carbon Copy', '2026'],
};

// This also drives the physical waypoint. Changing the world state changes the orders.
export function assignment(run) {
  if (run.zone === 'foundry') {
    return [
      ['Drawing office', 'Inspect the sheet from 2189', printer, 'PRINTER', 'Read the incoming drawing'],
      ['Instrument bench', 'Fit the Nacre timepiece', bench, 'TIMEPIECE', 'Strap on the timepiece'],
      [
        'Transfer floor',
        'Step into the ring and jump to 2189',
        jumpGate,
        'TRANSFER',
        'Jump forward 163 years',
      ],
    ][run.introStep];
  }
  if (run.zone === 'return')
    return [
      'Drawing office',
      'Check the printer in your own time',
      printer,
      'PRINTER',
      'Read the last sheet',
    ];
  if (run.zone === 'bells') {
    const g = galleries[run.checkpoint],
      left = run.bellRemaining,
      end = run.checkpoint === galleries.length - 1;
    return [
      g.name,
      left
        ? g.order + ' · ' + left + (left === 1 ? ' hostile' : ' hostiles')
        : end
          ? 'Sever the outgoing signal at the final gate'
          : 'Open the shutter at the signal wheel',
      consoleAt(run.checkpoint),
      left ? 'INTERLOCK' : 'SIGNAL WHEEL',
      end ? 'Sever the signal' : 'Open shutter',
    ];
  }
  if (run.zone === 'core') {
    if (run.coreDestroyed)
      return [
        'Return ring',
        'Go back to the foundry in 2026',
        returnGate,
        'RETURN',
        'Jump back to 2026',
      ];
    return run.seals
      ? [
          'Heir’s chamber',
          'Wind Heir’s pulses back into its palm · ' + run.seals + ' seals left',
          heart,
          'PALM',
          'Move with rewind held as a gold pulse leaves the palm',
        ]
      : [
          'Heir’s chamber',
          'Fire into the open clock in Heir’s palm',
          heart,
          'HEART',
          'Aim at the clock and fire',
        ];
  }
  const place = section(run.player.z);
  if (run.plates === 2)
    return [place, 'Take the lift under Spindle Nine', uplink, 'LIFT', 'Descend to the Bell Foundry'];
  const first = run.plates === 0,
    station = first ? relay : uplink;
  const label = first ? 'INDUCTION' : 'SPINDLE NINE';
  if (run.transfer)
    return [
      place,
      'Wind the drawing back into its spool',
      station,
      label,
      'Move with rewind held to withdraw the ' + plateNames[run.plates].toLowerCase(),
    ];
  if (run.near(station, 25) && run.remaining(run.plates + 1))
    return [place, 'Clear the sentries guarding the drawing', station, label, 'Clear the sentries'];
  return [
    place,
    first ? 'Intercept the hand drawing at Induction' : 'Intercept the optic at Spindle Nine',
    station,
    label,
    'Tap the outgoing drawing',
  ];
}
