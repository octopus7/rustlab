// Run with Node to rebuild the material, the straight-alpha flipbook and the cast beads.
import { writeFileSync } from 'node:fs';
import { png, fbm, rng, clamp, smooth } from '../../tools/texture.mjs';

const asset = name => new URL(name, import.meta.url);
const tau = 2 * Math.PI;
const sq = x => x * x;
const bell = x => Math.exp(-x * x);

// A periodic sheet of running brass. Distort the material coordinates before cutting
// oxide islands into the flow. The last two channels store the slope of the liquid.
const side = 512;
const height = new Float32Array(side * side);
const liquid = new Float32Array(height.length);
const oxide = new Float32Array(height.length);
for (let y = 0; y < side; y++) {
  for (let x = 0; x < side; x++) {
    const i = y * side + x;
    const u = (x + 0.5) / side;
    const v = (y + 0.5) / side;
    const bend = fbm(u, v, 3, 4, 57) - 0.5;
    const a = u + 0.17 * bend + 0.017 * Math.sin(tau * (v * 2 + bend));
    const b = v + 0.29 * (fbm(u, v, 4, 3, 105) - 0.5);
    const current = fbm(a * 4, b, 3, 4, 47);
    const eddy = fbm(a, b, 9, 5, 519);
    const pits = fbm(a, b, 34, 3, 264);
    const seam = bell((current + 0.23 * (eddy - 0.5) - 0.56) * 17);
    const flow = smooth(0.23, 0.75, current * 0.78 + eddy * 0.22);
    liquid[i] = 0.82 * flow + 0.18 * seam;
    oxide[i] = smooth(0.56, 0.68, 0.73 * eddy + 0.27 * pits + 0.12 * (0.5 - flow));
    height[i] = flow + 0.14 * seam - 0.085 * oxide[i] + 0.08 * eddy;
  }
}
const h = (x, y) => height[((y + side) % side) * side + (x + side) % side];
png(asset('surface.png'), side, side, (u, v, x, y) => {
  const i = y * side + x;
  return [liquid[i], oxide[i],
    0.5 + 1.64 * (h(x - 1, y) - h(x + 1, y)),
    0.5 + 2.3 * (h(x, y - 1) - h(x, y + 1))];
});

// The coordinates in each tile run from -1 to 1. Form a rounded meniscus between
// the reservoir, neck and bulb, then derive a normal from the entire silhouette.
const join = (a, b, r) => Math.min(a, b) - 0.25 * r * sq(clamp(1 - Math.abs(a - b) / r));
const oval = (x, y, w, h) => (Math.hypot(x / w, y / h) - 1) * Math.min(w, h);
const pendant = (x, y, frame) => {
  const t = frame / 7;
  const rise = smooth(0, 3, frame);
  const neck = 1 - smooth(3, 6, frame);
  const cy = -0.58 + 1.15 * t;
  const cx = 0.066 * Math.sin(4 * t);
  const cap = oval(x, y + 0.765, 0.395 - 0.22 * t, 0.142 - 0.046 * t);
  const bulb = oval(x - cx, y - cy, 0.228 + 0.077 * rise, 0.205 + 0.117 * rise);
  const f = clamp((y + 0.74) / (cy + 0.74));
  const dx = x - cx * f - 0.035 * Math.sin(4 * f) * rise;
  const width = 0.019 + 0.142 * neck + 0.083 * sq(2 * f - 1);
  const stem = Math.max(Math.abs(dx) - width, -0.78 - y, y - cy);
  if (frame === 7) return Math.min(cap, bulb);
  return join(join(cap, stem, 0.115), bulb, 0.16);
};
const flying = (x, y, frame) => {
  const k = [1, 0.53, 0.15, 0][frame - 8];
  const bulb = oval(x, y - 0.15 * k, 0.61 - 0.14 * k, 0.56 + 0.055 * k);
  if (!k) return bulb;
  const neck = oval(x + 0.065 * k, y + 0.295 * k, 0.205 * k, 0.52 * k);
  return join(bulb, neck, 0.16);
};
const puddle = (x, y, frame) => {
  // Foreshortening is baked into the billboard so the lip remains visible near eye level.
  const t = (frame - 12) / 2;
  const rim = oval(x, y, 0.53 + 0.18 * t, 0.208 - 0.086 * t);
  const lobe = oval(x + 0.45 + 0.16 * t, y - 0.055, 0.17 + 0.07 * t, 0.079);
  const tongue = oval(x - 0.42 - 0.22 * t, y + 0.032, 0.18, 0.073);
  const shape = join(join(rim, lobe, 0.07), tongue, 0.068);
  return shape + 0.016 * Math.sin(21 * x + 17 * y) + 0.01 * Math.sin(34 * x - 22 * y);
};
const artwork = (x, y, frame) => {
  if (frame === 15) {
    const r = Math.hypot(x, y);
    const halo = (0.46 * bell(2.4 * r) + 0.54 * bell(5.8 * r)) * (1 - smooth(0.7, 0.98, r));
    return [1, 0.35 + 0.45 * halo, 0.19, halo];
  }
  const field = frame < 8 ? pendant : frame < 12 ? flying : puddle;
  const d = field(x, y, frame);
  const edge = 1 - smooth(-0.018, 0.012, d);
  if (d > 0.21) return [0, 0, 0, 0];
  const a = field(x + 0.004, y, frame) - field(x - 0.004, y, frame);
  const b = field(x, y + 0.004, frame) - field(x, y - 0.004, frame);
  const radius = frame < 8 ? 0.30 : frame < 12 ? 0.56 : 0.18;
  const radial = clamp(1 + d / radius);
  const r = radial / Math.max(0.00001, Math.hypot(a, b));
  const nx = a * r, ny = b * r;
  const nz = Math.sqrt(1 - sq(radial));
  const ry = -2 * ny * nz;
  const horizon = 0.5 + 0.5 * Math.tanh((ry - 0.14 - 0.21 * nx) * 12);
  const stripe = bell((ry - 0.63 + 0.23 * nx) * 8);
  const highlight = Math.exp(-sq((nx + 0.35) * 6) - sq((ny + 0.53) * 10));
  const rim = bell((radial - 0.86) * 9);
  const moving = 0.5 + 0.5 * Math.sin(13 * x - 9 * y + frame * 0.82 + 4 * nx);
  const heat = (0.32 + 0.4 * nz + 0.16 * moving) * (frame < 12 ? 1 : 1 - 0.25 * (frame - 12));
  const gleam = highlight + 0.54 * stripe * horizon + 0.19 * rim;
  const hot = heat * (1 - 0.89 * radial ** 5) * (0.68 + 0.32 * horizon);
  const fringe = bell(Math.max(d, 0) * 18);
  const alpha = edge + (1 - edge) * 0.24 * fringe;
  return [0.09 + 1.09 * hot + gleam, 0.79 * hot * hot + 0.86 * gleam,
    0.19 * hot ** 3 + gleam ** 2, alpha];
};
const tile = 128;
png(asset('sprite.png'), tile * 4, tile * 4, (u, v, x, y) => {
  const sx = 2 * (u * 4 % 1) - 1, sy = 2 * (v * 4 % 1) - 1;
  const rgba = artwork(sx, sy, Math.floor(x / tile) + 4 * Math.floor(y / tile));
  rgba[3] *= 1 - smooth(0.88, 0.96, Math.max(Math.abs(sx), Math.abs(sy)));
  return rgba;
});

// Closed, slightly lopsided brass globule. Single vertices at the poles avoid
// zero-area triangles and keep the normals valid even for tiny falling beads.
const random = rng(5411);
const rings = [[0.026, 0.127], [0.096, 0.225], [0.21, 0.307], [0.34, 0.331],
  [0.47, 0.313], [0.61, 0.245], [0.735, 0.164], [0.84, 0.105], [0.94, 0.075], [0.983, 0.045]];
const segments = 12;
const obj = ['v 0 0 0'];
for (const [y, radius] of rings) {
  for (let j = 0; j < segments; j++) {
    const angle = tau * j / segments;
    const r = radius * (1 + 0.024 * Math.cos(3 * angle + y * 6) + 0.014 * (random() - 0.5));
    const x = r * Math.cos(angle) + 0.066 * y ** 3;
    const z = r * Math.sin(angle) * 0.945;
    obj.push(`v ${x.toFixed(6)} ${y} ${z.toFixed(6)}`);
  }
}
obj.push('v 0.066 1 0');
const pole = obj.length;
const vertex = (i, j) => 2 + i * segments + j % segments;
for (let j = 0; j < segments; j++) {
  obj.push(`f 1 ${vertex(0, j)} ${vertex(0, j + 1)}`);
  for (let i = 1; i < rings.length; i++) {
    const a = vertex(i - 1, j), b = vertex(i, j);
    const c = vertex(i, j + 1), d = vertex(i - 1, j + 1);
    obj.push(`f ${a} ${b} ${c}`, `f ${a} ${c} ${d}`);
  }
  obj.push(`f ${pole} ${vertex(rings.length - 1, j + 1)} ${vertex(rings.length - 1, j)}`);
}
writeFileSync(asset('mesh.obj'), obj.join('\n') + '\n');
