// Rebuild the linear material, 3 x 2 particle atlas and crystal mesh with node bake.mjs.
import { writeFileSync } from 'node:fs';
import { png, noise, fbm, rng, clamp, smooth } from '../../tools/texture.mjs';

const out = name => new URL(name, import.meta.url);
const tau = 2 * Math.PI;
const frost = rng(51721);
const size = 512;
const wrap = (x, y) => ((y + size) % size) * size + ((x + size) % size);
const rime = new Float32Array(size * size);

// Rasterise tapered needles across tile boundaries. The fine growth on
// adjacent barbs shares the same axes, like hoarfrost on a cold window.
function needle(x, y, angle, len, width, weight) {
  const dx = Math.cos(angle) * len, dy = Math.sin(angle) * len;
  const x0 = Math.floor(x + Math.min(dx, 0) - width - 1);
  const y0 = Math.floor(y + Math.min(dy, 0) - width - 1);
  const x1 = x + Math.max(dx, 0) + width + 1;
  const y1 = y + Math.max(dy, 0) + width + 1;
  for (let j = y0; j <= y1; ++j) {
    for (let i = x0; i <= x1; ++i) {
      const px = i + 0.5 - x, py = j + 0.5 - y;
      const f = clamp((px * dx + py * dy) / (len * len));
      const d = Math.hypot(px - dx * f, py - dy * f);
      const a = width * (1 - 0.78 * f);
      const index = wrap(i, j);
      rime[index] = Math.max(rime[index], weight * (1 - smooth(a - 0.55, a + 0.88, d)));
    }
  }
}

function fern(x, y, angle, len, depth) {
  needle(x, y, angle, len, 0.57 + depth * 0.73, 0.67 + depth * 0.16);
  if (!depth || len < 13) return;
  for (let d = 4 + 5 * frost(); d < len - 4; d += 4 + 7 * frost()) {
    for (const side of [-1, 1]) {
      if (frost() < 0.15) continue;
      const t = d + 2.5 * frost();
      const next = angle + side * (tau / 6 + (frost() - 0.5) * 0.17);
      const reach = Math.min(len - d, len * 0.48) * (0.44 + 0.64 * frost());
      fern(x + Math.cos(angle) * t, y + Math.sin(angle) * t, next, reach, depth - 1);
    }
  }
}

for (let i = 0; i < 12; ++i) {
  const x = (i % 4 + frost()) * size / 4;
  const y = (Math.floor(i / 4) + frost()) * size / 3;
  const a = frost() * tau;
  for (let arm = 0; arm < 6; ++arm) {
    if (arm && frost() < 0.48) continue;
    fern(x, y, a + arm * tau / 6, (arm ? 36 : 90) + 61 * frost(), 2);
  }
}

// Each piece of ice has its own optical slope. Use distances to the
// bisectors of the two closest seeds for the narrow bevels between pieces.
const cells = 8;
const sites = Array.from({ length: cells * cells }, () => ({
  x: 0.1 + 0.8 * frost(), y: 0.1 + 0.8 * frost(),
  dx: frost() - 0.5, dy: frost() - 0.5, clarity: frost(),
}));
function facet(u, v) {
  const x = u * cells, y = v * cells;
  let a = Infinity, b = Infinity, near, nx, ny, mx, my;
  for (let j = Math.floor(y) - 1; j <= Math.floor(y) + 1; ++j) {
    for (let i = Math.floor(x) - 1; i <= Math.floor(x) + 1; ++i) {
      const point = sites[((j + cells) % cells) * cells + ((i + cells) % cells)];
      const dx = i + point.x - x, dy = j + point.y - y;
      const d = dx * dx + dy * dy;
      if (d < a) {
        b = a; mx = nx; my = ny;
        a = d; nx = dx; ny = dy; near = point;
      } else if (d < b) {
        b = d; mx = dx; my = dy;
      }
    }
  }
  const span = Math.hypot(nx - mx, ny - my);
  const edge = (b - a) * size / (2 * span * cells);
  const bevel = 0.32 * (1 - smooth(0, 4.2, edge)) / span;
  return [
    (0.46 + 0.54 * near.clarity) * (1 - smooth(0.2, 1.8, edge)),
    0.5 + 0.68 * near.dx + (mx - nx) * bevel,
    0.5 + 0.68 * near.dy + (my - ny) * bevel,
  ];
}

png(out('surface.png'), size, size, (u, v, x, y) => {
  const cloud = fbm(u, v, 5, 5, 62) - 0.5;
  const grain = noise(u, v, 291, 86);
  const warp = fbm(u, v, 9, 5, 24) - 0.5;
  const [crack, nx, ny] = facet(u + 0.028 * warp, v + 0.035 * cloud);
  const spine = rime[wrap(x, y)];
  let bloom = 0;
  for (let j = -3; j <= 3; j++) {
    for (let i = -3; i <= 3; i++) bloom += rime[wrap(x + i, y + j)] / 49;
  }
  const dust = smooth(0.72, 0.95, grain) * (0.18 + bloom + 0.33 * cloud);
  return [
    spine * (0.64 + grain * 0.25) + bloom * 0.54 + dust,
    crack * smooth(-0.27, 0.11, cloud + warp * 0.34) + dust * 0.4,
    nx + cloud * 0.39 + (grain - 0.5) * 0.09,
    ny + warp * 0.39 + (grain - 0.5) * 0.09,
  ];
});

// Six-fold plate, small reflection, rolling vapour, loose powder, chipped
// prism and the initial bloom. Keep straight RGB outside the alpha contour.
function flake(x, y, r) {
  const angle = Math.atan2(y, x);
  const a = Math.abs(angle - Math.round(angle * 6 / tau) * tau / 6);
  const u = Math.cos(a) * r, v = Math.sin(a) * r;
  const fork = (start, length, width) =>
    Math.max(Math.abs(u - start - 0.58 * v) - width, v - length);
  const dist = Math.min(
    Math.max(v - 0.042 + 0.027 * u, u - 0.903),
    Math.abs(0.86 * u + 0.5 * v - 0.24) - 0.018,
    fork(0.33, 0.186, 0.026), fork(0.47, 0.242, 0.026),
    fork(0.64, 0.142, 0.018), fork(0.74, 0.074, 0.012),
    Math.abs(u - 0.875) + 1.26 * v - 0.046,
  );
  const solid = 1 - smooth(-0.009, 0.011, dist);
  const alpha = solid + 0.33 * Math.exp(-16 * Math.abs(dist)) + 0.51 * Math.exp(-57 * r * r);
  return [0.67 + 0.28 * solid, 0.93, 1, alpha];
}

const snow = rng(988);
const dust = Array.from({ length: 19 }, () => {
  const a = snow() * tau, r = Math.sqrt(snow()) * 0.82;
  return [Math.cos(a) * r, Math.sin(a) * r, 0.02 + snow() ** 2 * 0.075];
});
png(out('sprite.png'), 768, 512, (u, v, i, j) => {
  const id = Math.floor(i / 256) + 3 * Math.floor(j / 256);
  const x = (i % 256 + 0.5) / 128 - 1, y = (j % 256 + 0.5) / 128 - 1;
  const r = Math.hypot(x, y);
  if (r > 0.985) return [0.76, 0.94, 1, 0];
  const margin = 1 - smooth(0.76, 0.976, r);
  if (id === 0) return flake(x, y, r);
  if (id === 1) {
    const rays = Math.exp(-66 * Math.min(Math.abs(x), Math.abs(y)) - r * 2.6);
    const point = Math.exp(-100 * r * r);
    return [0.67 + point, 0.92 + point, 1, margin * (rays + point + 0.28 * Math.exp(-10 * r * r))];
  }
  if (id === 2) {
    const bend = 0.19 * Math.sin(x * 4.6 + y * 2.4) + 0.51 * (fbm(u, v, 11, 4, 47) - 0.5);
    const density = fbm(x * 0.35, (y + bend) * 0.52, 6, 6, 44);
    const eddies = fbm(x * 0.21 + density * 0.067, (y + bend) * 0.51, 11, 5, 32);
    const cloud = smooth(0.27, 0.83, density * 0.46 + eddies * 0.54);
    return [0.48 + cloud * 0.28, 0.76 + cloud * 0.19, 1, cloud * (1 - smooth(0.18, 0.94, r))];
  }
  if (id === 3) {
    let alpha = 0;
    for (const [px, py, scale] of dust) {
      const d = (Math.abs(x - px) + 0.81 * Math.abs(y - py)) / scale;
      alpha += 0.78 * (1 - smooth(0.13, 0.97, d)) + 0.22 * Math.exp(-d * d * 0.45);
    }
    return [0.83, 0.96, 1, alpha * margin];
  }
  if (id === 4) {
    const ridge = x - 0.31 * y;
    const d = Math.max(ridge - 0.29 + 0.26 * y, -ridge - 0.18 + y * 0.14,
                       -0.64 - y - ridge * 0.59, y - 0.77 + ridge * 0.76);
    const edge = 1 - smooth(0.006, 0.043, Math.min(Math.abs(ridge), Math.abs(d)));
    const base = ridge < 0 ? 0.12 : (y < x * 0.99 - 0.38 ? 0.93 : 0.52);
    return [base + edge, 0.45 + base * 0.59 + edge, 1, 1 - smooth(-0.012, 0.012, d)];
  }
  const beams = Math.pow(Math.abs(Math.cos(3 * Math.atan2(y, x))), 37) * Math.exp(-5.1 * r);
  return [0.35 + 0.63 * Math.exp(-29 * r * r), 0.89, 1,
          margin * (beams + Math.exp(-37 * r * r) + 0.43 * Math.exp(-5.4 * r * r))];
});

// Two intergrown hexagonal crystals. The bevel height varies from face to
// face, leaving a long and a short highlight as the crystal turns.
const vertices = [], faces = [];
function prism(height, radius, lean, azimuth) {
  const base = vertices.length + 1;
  for (let ring = 0; ring < 3; ring++) {
    for (let i = 0; i < 6; i++) {
      const a = azimuth + tau * i / 6;
      const y = [0, 0.17, 0.69 + Math.cos(a + 0.9) * 0.133][ring] * height;
      const r = [0.74, 1, 0.72][ring] * radius;
      vertices.push([Math.cos(a) * r + y * lean, y, Math.sin(a) * r * 0.83]);
      const p = base + i + 6 * ring, q = base + (i + 1) % 6 + 6 * ring;
      if (ring < 2) faces.push([p, p + 6, q], [q, p + 6, q + 6]);
      else faces.push([p, base + 18, q]);
    }
  }
  vertices.push([height * lean + 0.18 * radius, height, -0.16 * radius]);
  for (let i = 1; i < 5; i++) faces.push([base, base + i, base + i + 1]);
}
prism(1, 0.158, 0.017, 0.17);
prism(0.55, 0.091, -0.46, 0.47);
writeFileSync(out('mesh.obj'), [
  ...vertices.map(p => 'v ' + p.map(v => v.toFixed(6)).join(' ')),
  ...faces.map(f => 'f ' + f.join(' ')), '',
].join('\n'));
