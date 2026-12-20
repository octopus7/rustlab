// Rebuild the linear material and straight-alpha atlas with node bake.mjs.
import { png, noise, fbm, rng, clamp, smooth } from '../../tools/texture.mjs';

// Tileable Voronoi plates. Precompute the bisectors for each cell so that
// fracture width stays consistent even where two seeds land close together.
function plates(cols, rows, seed) {
  const random = rng(seed);
  const cells = Array.from({ length: cols * rows }, () => ({
    x: 0.10 + random() * 0.80, y: 0.10 + random() * 0.80,
    relief: random(), edges: [],
  }));
  const cell = (i, j) => cells[((j + rows) % rows) * cols + (i + cols) % cols];
  for (let j = 0; j < rows; ++j) {
    for (let i = 0; i < cols; ++i) {
      const a = cell(i, j);
      for (let dy = -2; dy <= 2; ++dy) {
        for (let dx = -2; dx <= 2; ++dx) {
          if (!dx && !dy) continue;
          const b = cell(i + dx, j + dy);
          const x = dx + b.x - a.x, y = dy + b.y - a.y;
          const length = Math.hypot(x, y);
          a.edges.push({ x: x / length, y: y / length, d: length / 2 });
        }
      }
    }
  }
  return (u, v) => {
    const x = cols * (u - Math.floor(u)), y = rows * (v - Math.floor(v));
    const i = Math.floor(x), j = Math.floor(y);
    let nearest = Infinity, localX, localY, owner;
    for (let row = j - 2; row <= j + 2; ++row) {
      for (let col = i - 2; col <= i + 2; ++col) {
        const candidate = cell(col, row);
        const dx = x - col - candidate.x, dy = y - row - candidate.y;
        const d = dx * dx + dy * dy;
        if (d < nearest) {
          nearest = d;
          owner = candidate;
          localX = dx;
          localY = dy;
        }
      }
    }
    let distance = Infinity, slope;
    for (const plane of owner.edges) {
      const d = plane.d - localX * plane.x - localY * plane.y;
      if (d < distance) {
        distance = d;
        slope = 0.63 * plane.x - 0.77 * plane.y;
      }
    }
    return { distance, slope, relief: owner.relief };
  };
}

const crust = plates(12, 8, 726);
const chips = plates(29, 16, 441);
png(new URL('surface.png', import.meta.url), 512, 512, (u, v) => {
  const x = u + 0.051 * (fbm(u, v, 6, 6, 3) - 0.5) + 0.008 * (noise(u, v, 85, 62) - 0.5);
  const y = v + 0.075 * (fbm(u, v, 4, 6, 13) - 0.5) + 0.011 * (noise(u, v, 70, 37) - 0.5);
  const plate = crust(x, y), split = chips(x, y);
  const grain = fbm(x * 7, y, 19, 3, 48);
  const dust = noise(u, v, 388, 120);
  const wear = fbm(x, y, 12, 5, 139);
  const field = fbm(x, y, 3, 5, 77);
  const d = plate.distance / (0.028 + 0.072 * wear + 0.018 * dust);
  const small = split.distance / (0.031 + 0.046 * grain);
  const exposed = 1 - smooth(0.09, 1.04, d);
  const branch = (1 - smooth(0.0, 1.0, small)) * smooth(0.24, 0.67, wear);
  const ember = Math.max(0.81 * exposed + 0.26 * Math.exp(-d * 0.92), 0.78 * branch);
  const lip = Math.exp(-((d - 1.43) ** 2) * 3.2) * (0.47 + 0.42 * plate.slope);
  const cut = smooth(0.56, 1.67, d) * (1 - 0.66 * branch);
  const relief = cut * (0.19 + 0.3 * plate.relief + 0.24 * grain + 0.19 * dust)
    + 0.38 * lip;
  const ash = cut * smooth(0.40, 0.82, wear + 0.21 * (split.relief - 0.5))
    * (0.08 + 0.54 * grain + 0.39 * dust) + 0.66 * lip * wear;
  const heat = 0.5 + 1.44 * (field - 0.5) + 0.33 * (wear - 0.5);
  return [ember, relief, ash, heat];
});

// The first four tiles show the same broken chip losing heat. Its silhouette
// erodes along the grain as the incandescence retreats into the cracks.
function coal(x, y, frame) {
  const cut = fbm(0.35 * x, 0.35 * y, 11, 4, 61);
  const radius = Math.hypot(1.23 * x + 0.23 * y, 0.89 * y);
  const a = Math.atan2(y, x);
  const distance = radius - 0.51 + 0.104 * Math.sin(3 * a + 0.5)
    + 0.055 * Math.sin(7 * a) + 0.17 * (cut - 0.5) + 0.026 * frame;
  const body = 1 - smooth(-0.022, 0.022, distance);
  const seam = 1 - smooth(0.025, 0.11, Math.abs(x + 0.13 * y - 0.47 * (cut - 0.5)));
  const glow = clamp(0.71 + 0.59 * cut + 0.31 * seam - 0.41 * frame + distance * 0.46);
  const shine = glow ** 3;
  const flake = 0.056 * cut + 0.025 * smooth(-0.085, 0.0, distance);
  return [glow + flake * 0.28, 0.43 * shine + flake * 0.5, 0.095 * shine + flake, body];
}

function ash(x, y, frame) {
  const grain = fbm(x * 0.82, y * 0.24, 8, 3, 81);
  const shard = (px, py, scale) => {
    const r = Math.max(Math.abs(px + 0.32 * py) * 1.19,
      Math.abs(py - 0.35 * px) * 0.93, (Math.abs(px) + Math.abs(py)) * 0.79);
    return 1 - smooth(scale - 0.028, scale + 0.028, r + 0.26 * (grain - 0.5));
  };
  const scale = shard(x + frame * 0.08, y - frame * 0.04, 0.37 - 0.081 * frame);
  const flecks = Math.max(shard(x - 0.38 - frame * 0.17, y + 0.34, 0.135),
    shard(x + 0.38, y - 0.39 - frame * 0.13, 0.096));
  const tone = 0.15 + 0.55 * grain + 0.26 * smooth(-0.12, 0.09, 0.47 * y - x);
  return [tone, tone, tone, Math.max(scale, flecks)];
}

// Advect one density field around two opposing eddies. All eight frames
// share fine structure, so the edges evolve without jumping between seeds.
function smoke(x, y, t) {
  let px = x, py = y + 0.23 * t;
  for (const [cx, cy, spin] of [[-0.36, 0.19, 1.8], [0.26, -0.34, -2.16]]) {
    const dx = px - cx, dy = py - cy;
    const a = spin * (0.44 + 0.71 * t) * Math.exp(-3.55 * (dx * dx + dy * dy));
    px = cx + Math.cos(a) * dx - Math.sin(a) * dy;
    py = cy + Math.sin(a) * dx + Math.cos(a) * dy;
  }
  const wx = px * 0.24 + 0.23 * (fbm(px * 0.2, py * 0.2, 6, 4, 24) - 0.5);
  const wy = py * 0.24 + 0.19 * (fbm(px * 0.2, py * 0.2, 6, 4, 99) - 0.5);
  const cloud = fbm(wx, wy, 9, 5, 48);
  const lace = fbm(wx, wy, 24, 4, 145);
  const outline = 1 - smooth(0.1, 0.38, Math.abs(cloud - 0.54) * 2.3);
  const radius = Math.hypot(1.11 * x, y);
  const body = 1 - smooth(0.06, 0.91, radius + (0.48 - cloud) * 0.71);
  const opacity = body * (0.14 + 0.66 * smooth(0.27, 0.77, cloud) + 0.24 * outline * lace);
  const shade = 0.22 + 0.53 * cloud + 0.19 * lace + 0.11 * outline - 0.13 * y;
  return [shade, shade, shade, opacity];
}

png(new URL('sprite.png', import.meta.url), 512, 512, (u, v) => {
  const frame = Math.floor(v * 4) * 4 + Math.floor(u * 4);
  const x = (u * 4 % 1) * 2 - 1, y = (v * 4 % 1) * 2 - 1;
  const radius = Math.hypot(x, y);
  let rgba;
  if (frame < 4) rgba = coal(x, y, frame);
  else if (frame < 6) rgba = ash(x, y, frame - 4);
  else if (frame === 6) {
    const hot = 1 - smooth(0.066, 0.242, Math.hypot(x + 0.28 * y, y * 0.81));
    rgba = [1, 0.26 + 0.74 * hot, 0.12 + 0.88 * hot, hot + 0.39 * Math.exp(-6 * radius)];
  } else if (frame === 7) {
    rgba = [1, 1, 1, Math.exp(-6.48 * radius * radius)];
  } else rgba = smoke(x, y, (frame - 8) / 7);
  rgba[3] *= 1 - smooth(0.83, 0.98, radius);
  return rgba;
});
