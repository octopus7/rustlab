// Linear data and straight-alpha artwork. All sampling is deterministic.
import { png, noise, fbm, rng, clamp, smooth } from '../../tools/texture.mjs';

const random = rng(197321);
const period = 15;
const sites = Array.from({ length: period ** 2 }, () => ({
  x: 0.09 + random() * 0.82, y: 0.09 + random() * 0.82, key: random(),
}));

// Find a chip and its nearest seam in a periodic, slightly buckled mosaic.
function chip(u, v) {
  const x = (u - Math.floor(u)) * period, y = (v - Math.floor(v)) * period;
  const a = Math.floor(x), b = Math.floor(y);
  let nearest = Infinity, next = Infinity, key = 0;
  for (let j = b - 1; j <= b + 1; ++j) {
    for (let i = a - 1; i <= a + 1; ++i) {
      const site = sites[((j + period) % period) * period + (i + period) % period];
      const d = (i + site.x - x) ** 2 + (j + site.y - y) ** 2;
      if (d < nearest) {
        next = nearest;
        nearest = d;
        key = site.key;
      } else if (d < next) {
        next = d;
      }
    }
  }
  return [key, Math.sqrt(next) - Math.sqrt(nearest)];
}

png(new URL('surface.png', import.meta.url), 512, 512, (u, v) => {
  const x = u + 0.089 * (fbm(u, v, 5, 4, 51) - 0.5);
  const y = v + 0.073 * (fbm(u, v, 6, 4, 90) - 0.5);
  const [key, gap] = chip(x, y);
  const erosion = fbm(x, y, 5, 5, 241);
  const grit = fbm(x, y, 39, 3, 96);
  const seam = 1 - smooth(0.01, 0.078 + grit * 0.062, gap);
  return [0.5 + (erosion - 0.5) * 1.47, seam, key, smooth(0.22, 0.79, grit)];
});

// A piece breaks into a few loosely connected slivers as it cools.
// The silhouette and the pits are shared by all four flipbook frames.
const outline = [[-0.59, 0.22], [-0.39, -0.22], [0.07, -0.8], [0.51, -0.3],
                 [0.38, 0.37], [-0.17, 0.78], [-0.36, 0.38]];
function flake(x, y, frame) {
  let inside = 1;
  for (let i = 0; i < outline.length; ++i) {
    const [a, b] = outline[i], [c, d] = outline[(i + 1) % outline.length];
    inside = Math.min(inside, ((c - a) * (y - b) - (d - b) * (x - a)) / Math.hypot(c - a, d - b));
  }
  const u = x * 0.192 + 0.41, v = y * 0.18 + 0.14;
  const [key, gap] = chip(u, v);
  const grain = fbm(u, v, 19, 4, 7) - 0.5;
  const cut = Math.min(inside + grain * 0.26, 0.14 + key * 0.43 + grain * 0.3 - frame * 0.145);
  const mask = smooth(-0.018, 0.018, cut);
  const rim = 1 - smooth(0, 0.078, cut);
  const crack = 1 - smooth(0.005, 0.074, gap);
  const glint = Math.max(crack, rim);
  const facet = clamp(0.35 + key * 0.59 + grain * 0.5 + (x + y * 0.26 < 0 ? 0.14 : -0.07));
  const cool = frame / 3;
  return [0.95 - cool * 0.48 + glint * 0.56,
          (0.23 + 0.62 * facet) * (1 - 0.74 * cool) + 0.62 * glint,
          0.11 + 0.77 * cool + 0.41 * glint, mask];
}

const motes = Array.from({ length: 9 }, () => {
  const a = random() * 2 * Math.PI, r = 0.1 + 0.55 * random();
  return [Math.cos(a) * r, Math.sin(a) * r, 0.042 + 0.113 * random(), random() * 5];
});

const tile = 160;
png(new URL('sprite.png', import.meta.url), tile * 4, tile * 2, (u, v, i, j) => {
  const frame = Math.floor(i / tile) + 4 * Math.floor(j / tile);
  const x = (u * 4 % 1) * 2 - 1, y = (v * 2 % 1) * 2 - 1;
  const rr = x * x + y * y, feather = 1 - smooth(0.64, 0.96, rr);
  if (frame < 4) return flake(x, y, frame);
  if (frame === 4) {
    // Incandescent pin with a magenta halo.
    const d = Math.abs(x) * 0.87 + Math.abs(y) * 0.63;
    const core = 1 - smooth(0.11, 0.235, d);
    return [1, 0.1 + 0.9 * core, 0.41 + 0.26 * core,
            feather * clamp(core + 0.52 * Math.exp(-rr * 8))];
  }
  if (frame === 5) {
    const flare = Math.exp(-Math.abs(x * y) * 112 - rr * 4.5);
    const center = Math.exp(-rr * 26);
    return [1, 0.45 + 0.55 * center, 0.79, feather * clamp(flare + 0.49 * center)];
  }
  if (frame === 6) {
    // An irregular spray of splinters at the fine end of the size range.
    let a = 0;
    for (const [cx, cy, radius, angle] of motes) {
      const px = (x - cx) / radius, py = (y - cy) / radius;
      const dx = px * Math.cos(angle) + py * Math.sin(angle);
      const dy = py * Math.cos(angle) - px * Math.sin(angle);
      a = Math.max(a, 1 - smooth(0.56, 1.03, 1.66 * Math.abs(dx) + Math.abs(dy)));
    }
    return [0.85, 0.6, 1, a * feather];
  }
  // Filaments of light behind the flakes. The outer fade keeps borders clean.
  const warp = noise(x * 0.44, y * 0.28, 4, 31);
  const w = x + y * 0.32 + (warp - 0.5) * 0.65;
  const plume = fbm(w * 0.66, y * 0.31, 6, 4, 33);
  const fold = Math.exp(-8 * Math.abs(plume - 0.52));
  return [0.68 + 0.32 * fold, 0.26 + 0.38 * fold, 1,
          feather * Math.exp(-3.7 * rr) * (0.12 + 0.77 * fold)];
});
