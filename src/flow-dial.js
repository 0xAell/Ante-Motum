import * as T from 'three';

const SWEEP = Math.PI * 1.38;
const DIAL_RADIUS = 0.0597;

// Both images are static. Only the needle mesh rotates, so movement never uploads a new texture.
function makeTexture(size, paint) {
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = size;
  const ctx = canvas.getContext('2d');
  ctx.translate(size / 2, size / 2);
  ctx.scale(size / 512, size / 512);
  paint(ctx);
  const texture = new T.CanvasTexture(canvas);
  texture.colorSpace = T.SRGBColorSpace;
  texture.anisotropy = 4;
  return texture;
}

function dialFace(ctx) {
  const paper = ctx.createRadialGradient(-42, -55, 10, 0, 0, 257);
  paper.addColorStop(0, '#fff1c8');
  paper.addColorStop(0.78, '#e6d4a7');
  paper.addColorStop(0.96, '#c7b58f');
  paper.addColorStop(1, '#746d5a');
  ctx.fillStyle = paper;
  ctx.fillRect(-256, -256, 512, 512);
  ctx.lineWidth = 3;
  ctx.strokeStyle = '#5e5445';
  ctx.beginPath();
  ctx.arc(0, 0, 233, 0, Math.PI * 2);
  ctx.stroke();
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  for (let tick = 0; tick <= 40; tick++) {
    const angle = (tick / 40 - 0.5) * SWEEP;
    const x = Math.sin(angle),
      y = -Math.cos(angle);
    const major = tick % 10 === 0;
    const inner = major ? 174 : tick % 2 === 0 ? 191 : 201;
    ctx.strokeStyle = tick >= 34 ? '#ab412a' : '#343732';
    ctx.lineWidth = major ? 6 : 3;
    ctx.beginPath();
    ctx.moveTo(x * inner, y * inner);
    ctx.lineTo(x * 216, y * 216);
    ctx.stroke();
    if (major) {
      ctx.fillStyle = ctx.strokeStyle;
      ctx.font = 'bold 36px Arial, sans-serif';
      ctx.fillText(String(tick * 2.5), x * 139, y * 139);
    }
  }
  ctx.fillStyle = '#38423a';
  ctx.font = 'bold 40px Arial, sans-serif';
  ctx.fillText('FLOW', 0, 87);
  ctx.font = 'bold 17px monospace';
  ctx.fillText('NACRE  /  2026', 0, 121);
  ctx.fillStyle = '#32796e';
  ctx.font = 'bold 23px monospace';
  ctx.fillText('REV', -113, 132);
  ctx.fillRect(-42, 145, 84, 3);
}

function dialNeedle(ctx) {
  ctx.beginPath();
  ctx.moveTo(0, -194);
  ctx.lineTo(10, -12);
  ctx.lineTo(7, 58);
  ctx.lineTo(-7, 58);
  ctx.lineTo(-10, -12);
  ctx.closePath();
  ctx.fillStyle = '#a62f27';
  ctx.fill();
  ctx.lineWidth = 2;
  ctx.strokeStyle = '#64251f';
  ctx.stroke();
  ctx.beginPath();
  ctx.arc(0, 0, 20, 0, Math.PI * 2);
  ctx.fillStyle = '#383b35';
  ctx.fill();
  ctx.beginPath();
  ctx.arc(-2, -2, 11, 0, Math.PI * 2);
  ctx.fillStyle = '#bd9656';
  ctx.fill();
}

// Glove-local coordinates put the movement readout inside the generated brass bezel.
export function fitFlowDial(receiver) {
  const face = new T.Mesh(
    new T.CircleGeometry(DIAL_RADIUS, 64).rotateX(-Math.PI / 2),
    new T.MeshBasicMaterial({ map: makeTexture(512, dialFace), toneMapped: false }),
  );
  face.position.set(0.0034, 0.17165, -0.0615);
  face.name = 'Time-flow scale';
  receiver.add(face);
  const needle = new T.Mesh(
    new T.PlaneGeometry(DIAL_RADIUS * 2, DIAL_RADIUS * 2).rotateX(-Math.PI / 2),
    new T.MeshBasicMaterial({
      map: makeTexture(256, dialNeedle),
      transparent: true,
      depthWrite: false,
      toneMapped: false,
    }),
  );
  needle.name = 'Time-flow needle';
  needle.position.y = 0.0008;
  face.add(needle);
  const angle = (flow) => (0.5 - flow) * SWEEP;
  needle.rotation.y = angle(0.035);
  return (flow, dt) => {
    needle.rotation.y += (angle(flow) - needle.rotation.y) * (1 - Math.exp(-15 * dt));
  };
}
