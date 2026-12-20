import { png, noise, fbm, rng, clamp, smooth } from '../../tools/texture.mjs';

// Rolled mill scale breaks into long, irregular plates. Repeat the sites at
// the boundary so both the oxide and the exposed seams wrap continuously.
const rand = rng(41571);
const cols = 9, rows = 17;
const sites = Array.from({length: rows * cols}, () => [
  0.09 + 0.82 * rand(), 0.09 + 0.82 * rand(), rand()
]);
function millScale(u, v) {
  const x = (u - Math.floor(u)) * cols;
  const y = (v - Math.floor(v)) * rows;
  let first = 10, second = 10, oxide = 0;
  for (let j = Math.floor(y) - 1; j <= Math.floor(y) + 1; j++) {
    for (let i = Math.floor(x) - 1; i <= Math.floor(x) + 1; i++) {
      const site = sites[((j + rows) % rows) * cols + (i + cols) % cols];
      const d = (i + site[0] - x) ** 2 + (j + site[1] - y) ** 2;
      if (d < first) {
        second = first;
        first = d;
        oxide = site[2];
      } else {
        second = Math.min(second, d);
      }
    }
  }
  return [Math.sqrt(second) - Math.sqrt(first), oxide];
}

png(new URL('surface.png', import.meta.url), 512, 512, (u, v) => {
  const curl = fbm(u, v, 4, 5, 114) - 0.5;
  const warp = fbm(u, v, 6, 5, 26) - 0.5;
  const x = u + 0.115 * curl + 0.021 * warp;
  const y = v + 0.087 * warp - 0.035 * curl;
  const [gap, oxide] = millScale(x, y);
  const heat = fbm(x, y, 3, 5, 412);
  const pits = fbm(x, y, 22, 4, 417);
  const lines = noise(3 * u, 40 * v + 0.36 * warp, 6, 621);
  const brushed = 0.55 * lines + 0.45 * noise(2 * x, 13 * y, 10, 788);
  const exposed = 1 - smooth(0.012, 0.125, gap);
  const fractures = exposed * smooth(0.21, 0.54, pits + 0.34 * curl);
  const flakes = smooth(0.57, 0.88, 0.46 * oxide + 0.54 * pits + 0.11 * brushed);
  return [
    clamp(1.55 * (heat - 0.5) + 0.5 + 0.25 * (pits - 0.5)),
    fractures,
    flakes * (1 - exposed),
    brushed
  ];
});

const gauss = (x, y) => Math.exp(-x * x - y * y);
const halo = (x, y) => 0.64 * gauss(x * 3.6, y * 3.6) + 0.36 * gauss(x * 1.9, y * 1.9);

// The four stages keep the grain at a fixed pivot. Only its wake shrinks.
function spark(x, y, frame) {
  const age = frame / 3;
  const dx = x - 0.13 * y * y;
  const head = gauss(dx * 5.6, (y + 0.13) * 6.0);
  const trail = gauss(dx / (0.12 - 0.052 * y), (y - 0.023) / (0.53 - 0.18 * age));
  const wake = trail * (1 - smooth(0.48, 0.91, y)) * smooth(-0.32, -0.05, y);
  const hot = clamp(1.63 * head + 0.77 * wake);
  const aura = halo(dx * 0.90, (y + 0.076) * 0.88);
  return [
    1,
    (0.075 + 0.79 * hot) * (1 - 0.88 * age),
    (0.006 + 0.74 * head) * (1 - age) ** 2,
    clamp(hot + 0.22 * aura)
  ];
}

function scaleChip(x, y) {
  const r = Math.hypot(x, y);
  const theta = Math.atan2(y, x);
  const outline = 0.23 + 0.036 * Math.cos(theta * 3) - 0.038 * Math.sin(theta * 5 + 0.51);
  const core = 1 - smooth(0.58 * outline, outline, r);
  return [1, 0.10 + 0.86 * core, 0.012 + 0.45 * core, clamp(core + 0.33 * halo(x, y))];
}

function glint(x, y) {
  const spike = (u, v) => Math.exp(-3.0 * Math.abs(u) - 58 * Math.abs(v));
  const cross = spike(x, y) + 0.67 * spike(y * 1.8, x);
  const star = 0.14 * (spike(x + y, y - x) + spike(y - x, x + y));
  const core = gauss(12 * x, 12 * y);
  const light = clamp(cross + star + core);
  return [1, 0.16 + 0.75 * light, 0.02 + 0.9 * core, clamp(light + 0.18 * halo(x, y))];
}

// Wisps of hot air rising from a fitting. Two sheared contours enclose a
// translucent interior, leaving the underlying metal and sparks readable.
function convection(x, y) {
  const h = (1 - y) / 2;
  const eddy = fbm(x * 0.38, y * 0.21, 5, 5, 177) - 0.5;
  const swirl = Math.sin(11.7 * h + eddy * 1.5) * h;
  const q = x + 0.35 * swirl + (0.12 + 0.44 * h) * eddy;
  const radius = 0.12 + 0.31 * h;
  const edges = Math.exp(-14 * Math.abs(Math.abs(q) - radius));
  const smoke = gauss(q / radius, 1.36 * y);
  const mask = smooth(0.02, 0.30, h) * (1 - smooth(0.37, 0.95, h));
  const strength = (0.34 * edges + 0.43 * smoke) * clamp(0.71 + 1.71 * eddy);
  return [1, 0.21 - 0.19 * h, 0.012, strength * mask];
}

png(new URL('sprite.png', import.meta.url), 1024, 512, (u, v) => {
  const index = Math.floor(4 * u) + 4 * Math.floor(2 * v);
  const x = 2 * ((4 * u) % 1) - 1;
  const y = 2 * ((2 * v) % 1) - 1;
  let rgba;
  if (index < 4) rgba = spark(x, y, index);
  else if (index === 4) rgba = scaleChip(x, y);
  else if (index === 5) rgba = glint(x, y);
  else if (index === 6) rgba = [1, 0.82, 0.65, halo(x, y)];
  else rgba = convection(x, y);
  rgba[3] *= 1 - smooth(0.78, 0.96, Math.max(Math.abs(x), Math.abs(y)));
  return rgba;
});
