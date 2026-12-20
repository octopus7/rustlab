import { png, noise, fbm, rng, clamp, smooth } from '../../tools/texture.mjs';

const tau = 2 * Math.PI;
const random = rng(0xa1c42);

// Periodic bed of jittered mineral grains. Compute each seed only once and
// measure in unwrapped cell coordinates so the boundary also has a bevel.
const period = 84;
const bed = Array.from({ length: period * period }, () =>
  [0.12 + random() * 0.76, 0.12 + random() * 0.76, random(), random()]);

function mineral(u, v) {
  const x = u * period;
  const y = v * period;
  let first = 8, second = 8, shade = 0, glint = 0;
  for (let j = Math.floor(y) - 1; j <= Math.floor(y) + 1; ++j) {
    for (let i = Math.floor(x) - 1; i <= Math.floor(x) + 1; ++i) {
      const cell = bed[((j + period) % period) * period + (i + period) % period];
      const dx = x - i - cell[0];
      const dy = y - j - cell[1];
      const d2 = dx * dx + dy * dy;
      if (d2 < first) {
        second = first;
        first = d2;
        shade = 0.28 + 0.58 * cell[2] - 0.33 * dy - 0.21 * dx;
        glint = cell[3];
      } else {
        second = Math.min(second, d2);
      }
    }
  }
  const core = smooth(0.0, 0.2, Math.sqrt(second) - Math.sqrt(first));
  return [shade * (0.54 + 0.46 * core), glint * (0.85 + 0.15 * core)];
}

png(new URL('surface.png', import.meta.url), 512, 512, (u, v) => {
  const warp = fbm(u, v, 3, 4, 91) - 0.5;
  const erosion = fbm(u + 0.18 * warp, v - 0.14 * warp, 5, 6, 11);
  const [grain, crystal] = mineral(u, v);
  const ripple = v * 11 + warp * 1.83 + 0.19 * Math.sin(tau * u * 2);
  const strata = 0.56 + 0.23 * Math.sin(tau * ripple)
    + 0.115 * Math.sin(2 * tau * ripple) + 0.23 * (noise(u, v, 17, 47) - 0.5);
  return [0.5 + (erosion - 0.5) * 1.5, grain + (random() - 0.5) * 0.16, strata, crystal];
});

// The top row is one dust plume sampled at four stages of turbulent expansion.
// Advect a shared noise field to maintain identifiable wisps between frames.
function plume(x, y, phase) {
  const r = Math.hypot(x, y);
  const a = 0.64 * phase * Math.exp(-2.5 * r * r);
  const u = 0.5 + 0.42 * (x * Math.cos(a) + y * Math.sin(a));
  const v = 0.5 + 0.42 * (y * Math.cos(a) - x * Math.sin(a)) + 0.036 * phase;
  const warp = fbm(u, v, 6, 4, 1) - 0.5;
  const billows = fbm(u + 0.14 * warp, v + 0.17 * warp, 7, 6, 31);
  const lint = fbm(u - 0.06 * warp, 2 * v, 26, 3, 24);
  const feathers = (billows - 0.5) * 0.8 + (lint - 0.5) * 0.34;
  const mass = 1 - smooth(0.05, 0.85, r - feathers - 0.045 * phase);
  const alpha = mass * smooth(0.17, 0.7, billows + 0.33 * (lint - 0.5))
    * (1 - smooth(0.71, 0.95, r));
  const value = 0.61 - 0.19 * y + 0.44 * feathers;
  return [value * 1.16, value, 0.90 * value, alpha];
}

// The lower row contains four different grain distributions, all with
// independently shaded facets. Bake to tiles first to keep the work local.
const side = 128;
const tiles = Array.from({ length: 4 }, () =>
  Array.from({ length: side * side }, () => [0.71, 0.6, 0.42, 0]));

function grain(tile, x, y, r, value, stretch = 1) {
  const theta = random() * tau;
  const c = Math.cos(theta), s = Math.sin(theta);
  const warm = 0.69 + 0.28 * random();
  const extent = Math.ceil(r * stretch * 1.4 + 1);
  for (let j = Math.max(0, Math.floor(y - extent)); j <= Math.min(127, y + extent); ++j) {
    for (let i = Math.max(0, Math.floor(x - extent)); i <= Math.min(127, x + extent); ++i) {
      const dx = (i + 0.5 - x) / r;
      const dy = (j + 0.5 - y) / (r * stretch);
      const a = dx * c + dy * s;
      const b = dy * c - dx * s;
      const d = Math.max(Math.abs(a) * 1.2, Math.abs(b), 0.69 * Math.abs(a + b), 0.83 * Math.abs(a - b));
      const alpha = (1 - smooth(0.92 - 0.5 / r, 1.0 + 0.5 / r, d))
        * (1 - smooth(56, 62, Math.hypot(i - 63.5, j - 63.5)));
      if (!alpha) continue;
      const facet = Math.floor(3 * (0.29 * dx + 0.51 * dy)) / 3;
      const light = clamp(value * (0.87 - facet * 0.73 + 0.12 * random()));
      const pixel = tiles[tile][j * side + i];
      const opacity = alpha + (1 - alpha) * pixel[3];
      const rgb = [light, light * warm, light * warm * warm];
      for (let k = 0; k < 3; k++) pixel[k] += (rgb[k] - pixel[k]) * alpha / opacity;
      pixel[3] = opacity;
    }
  }
}

// Long granular stream, loose spray, single quartz chip, packed sediment.
for (let i = 0; i < 88; ++i) {
  const r = random() ** 1.4;
  const y = 10 + 106 * random();
  const x = 64 + (random() + random() - 1) * (17 + y * 0.27);
  grain(0, x, y, 1.4 + r * 3.8, 0.42 + 0.52 * random(), 1.44);
}
for (let i = 0; i < 17; ++i) {
  const a = tau * random(), r = 52 * Math.sqrt(random());
  grain(1, 64 + r * Math.cos(a), 64 + r * Math.sin(a), 2 + random() * 5, 0.57 + 0.43 * random());
}
grain(2, 63, 63, 39, 0.9);
grain(2, 97, 75, 11, 0.71);
grain(2, 43, 100, 5, 0.91);
for (let i = 0; i < 650; ++i) {
  const a = tau * random(), r = 54 * random() ** 0.65;
  const x = 64 + r * Math.cos(a), y = 64 + r * Math.sin(a);
  grain(3, x, y, 1.1 + (1 - r / 74) * random() * 7, 0.56 + 0.39 * random() - (y - 64) / 225);
}
png(new URL('sprite.png', import.meta.url), 4 * side, 2 * side, (u, v, x, y) => {
  const column = Math.floor(x / side);
  if (y < side) return plume((x % side + 0.5) / 64 - 1, (y + 0.5) / 64 - 1, column / 3);
  return tiles[column][(y - side) * side + x % side];
});
