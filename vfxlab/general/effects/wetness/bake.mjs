import { png, fbm, rng, clamp, smooth } from '../../tools/texture.mjs';

// A periodic height field. Draw the head and the thinning wake of each
// runnel together so the normals wrap continuously across the sheet.
const side = 512;
const height = new Float32Array(side * side);
const water = new Float32Array(side * side);
const at = (x, y) => (y & 511) * side + (x & 511);
const random = rng(0x8ad5);
const sq = x => x * x;
const bell = x => Math.exp(-x * x);
for (let i = 0; i < 530; i++) {
  const cx = side * random(), cy = side * random();
  const r = i < 44 ? 7 + 8 * random() : i < 162 ? 3.3 + random() * 4 : 1.4 + 2.1 * random();
  const h = r * (0.86 + 0.44 * random());
  const phase = 6.28 * random();
  const wake = i < 30 ? (3 + 9 * random()) * r : 0;
  const rise = 0.32 + random() * 0.22;
  const from = Math.floor(cy - Math.max(h, wake) - 2);
  for (let y = from; y < cy + h + 2; y++) {
    const dy = (y - cy) / h;
    const trail = wake ? clamp((cy - y) / wake) : 0;
    const neck = 0.26 + 0.08 * Math.sin(phase - dy * 2.36) + 0.04 * Math.sin(dy * 4.8);
    const width = r * (1 - 0.18 * smooth(0, 1, -dy));
    const drift = r * ((0.08 + trail * 0.34) * Math.sin(phase + dy * 0.93) + 0.7 * trail * Math.cos(phase));
    const x0 = cx + drift;
    for (let x = Math.floor(x0 - r - 2); x < x0 + r + 2; x++) {
      const dx = (x - x0) / width;
      const cap = 1 - sq(dx) - sq(dy);
      const tail = 1 - sq(dx / neck);
      const flow = wake ? smooth(0.02, 0.35, -dy) * (1 - smooth(0.45, 1.0, trail)) : 0;
      const idx = at(x, y);
      const dome = Math.sqrt(Math.max(0, cap));
      const lip = neck * flow * Math.max(0, tail);
      height[idx] = Math.max(height[idx], rise * r * Math.max(dome, lip));
      water[idx] = Math.max(water[idx], smooth(-1.7 / r, 0.26, cap) * (0.69 + 0.31 * dome),
        smooth(-0.6, 0.4, tail) * Math.sqrt(flow) * 0.72);
    }
  }
}
const sample = (x, y) => height[at(x, y)];
png(new URL('surface.png', import.meta.url), side, side, (u, v, x, y) => {
  const warp = fbm(u, v, 4, 4, 38);
  const film = fbm(u + 0.095 * warp, v, 7, 5, 13);
  const channel = fbm(u * 4 + 0.15 * warp, v, 5, 4, 112);
  const nx = (sample(x - 1, y) - sample(x + 1, y)) * 0.5 + 0.21 * (channel - 0.5);
  const ny = (sample(x, y - 1) - sample(x, y + 1)) * 0.5 + 0.13 * (film - 0.5);
  const length = Math.hypot(nx, ny, 1);
  return [0.5 + nx * 0.5 / length, 0.5 + ny * 0.5 / length, water[at(x, y)],
    0.24 * warp + 0.42 * film + 0.34 * channel];
});

// Each translucent drop has a dark optical core, a reflected skylight,
// and a smaller, brighter inverted crescent opposite the main catchlight.
function drop(x, y) {
  const r = Math.hypot(x, y);
  const edge = 1 - smooth(0.96, 1.015, r);
  const sky = bell((y + 0.45 - 0.24 * x * x) * 5) * (1 - smooth(0.6, 0.84, r));
  const rim = bell((r - 0.895) * 15) * clamp(0.53 - x * 0.28 - y * 0.46);
  const lens = bell((Math.hypot(x - 0.16, y - 0.06) - 0.59) * 8.8) * smooth(0.04, 0.5, y);
  const flash = bell(7 * (x + 0.39)) * bell(10 * (y + 0.49)) + bell(15 * (x - 0.38)) * bell(18 * (y + 0.72));
  const light = 0.57 * sky + 0.91 * rim + 0.92 * lens + 1.6 * flash;
  return [0.027 + light * 0.91, 0.14 + light, 0.26 + light + 0.24 * sky,
    edge * clamp(0.34 + light * 0.85 + 0.39 * smooth(0.61, 0.97, r))];
}

function rings(x, y, radius) {
  const angle = Math.atan2(y, x);
  const r = Math.hypot(x, 1.7 * y);
  const ripple = 0.021 * Math.cos(angle * 6) + 0.014 * Math.sin(angle * 13);
  const d = r - radius - ripple;
  const shine = 0.72 + 0.17 * Math.cos(angle * 5 + 1.2) + 0.11 * Math.sin(angle * 9);
  const crest = bell(d * 40) * shine + 0.72 * bell((d + 0.17) * 46) * (1 - 0.78 * shine);
  return [0.17 + crest * 0.73, 0.49 + crest * 0.49, 0.88 + 0.11 * crest, crest];
}

// A four-frame splash: curved jets break free at the tips, then fall
// while a widening wave overtakes the hollow at the point of impact.
const jets = Array.from({length: 9}, (_, i) => ({
  slope: (i - 4) * 0.175 + 0.053 * random(),
  peak: 0.27 + 0.49 * random(),
  width: 0.018 + 0.026 * random(),
}));
function splash(x, y, phase) {
  const wave = rings(x, (y - 0.07) * 3.25, 0.23 + phase * 0.57);
  let foam = 0, bead = wave;
  for (const jet of jets) {
    const h = jet.peak * phase * (1.86 - 1.32 * phase);
    const tip = jet.slope * (0.48 + 0.67 * phase);
    const q = (0.06 - y) / h;
    const px = tip * (0.45 + 0.24 * q + 0.31 * q * q);
    const width = jet.width * (1.87 - 1.17 * clamp(q));
    const stream = bell((x - px) / width) * smooth(-0.18, 0.1, q) *
      (1 - smooth(0.91 - 0.85 * phase * phase, 1 - 0.76 * phase * phase, q));
    foam = Math.max(foam, stream);
    if (Math.abs(x - tip) < jet.width * 1.26 && Math.abs(y - 0.06 + h) < jet.width * 1.6) {
      const cap = drop((x - tip) / (jet.width * 1.18), (y - 0.06 + h) / (jet.width * 1.54));
      if (cap[3] > bead[3]) bead = cap;
    }
  }
  return bead[3] >= foam ? bead : [0.16 + 0.48 * foam, 0.54 + 0.3 * foam, 1, foam];
}

const size = 192;
png(new URL('sprite.png', import.meta.url), 4 * size, 2 * size, (u, v, col, row) => {
  const frame = Math.floor(col / size) + Math.floor(row / size) * 4;
  const x = 2 * ((col % size) + 0.5) / size - 1;
  const y = 2 * ((row % size) + 0.5) / size - 1;
  if (frame === 0) return drop(x / 0.89, y / 0.89);
  if (frame === 1) {
    const width = 0.8 * (1 - 0.72 * smooth(0, 0.83, -y));
    return drop(x / width, y / 0.92);
  }
  if (frame === 2) {
    if (y > 0.29) return drop(x / 0.66, (y - 0.61) / 0.298);
    const trail = bell(5.6 * x) * smooth(-0.91, -0.42, y) * (1 - smooth(0.15, 0.31, y));
    return [0.64, 0.91, 1, trail * 0.76];
  }
  if (frame === 3) return rings(x, y, 0.85);
  return splash(x, y, 0.21 + (frame - 4) * 0.31);
});
