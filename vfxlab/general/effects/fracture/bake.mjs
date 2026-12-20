import { writeFileSync } from 'node:fs';
import { png, noise, fbm, rng, clamp, smooth } from '../../tools/texture.mjs';

const random = rng(1845);
const tau = 2 * Math.PI;
const file = name => new URL(name, import.meta.url);
const periodic = x => x - Math.round(x);

// Equidistant sites make the main faults meet at one point. Further out the
// cracks fork into irregular plates. Distances wrap across all four edges.
const plates = [];
for (let i = 0; i < 10; i++) {
  const a = (i + random() * 0.64) * tau / 10;
  plates.push([0.5 + 0.078 * Math.cos(a), 0.5 + 0.078 * Math.sin(a), random()]);
}
while (plates.length < 76) {
  const x = random(), y = random();
  if (Math.hypot(x - 0.5, y - 0.5) < 0.167) continue;
  if (plates.every(([u, v]) => Math.hypot(periodic(x - u), periodic(y - v)) > 0.082))
    plates.push([x, y, random()]);
}
const splinters = Array.from({length: 168}, () => [random(), random(), random()]);

function field(x, y, cells) {
  let nearest = 1, second = 1, i0 = 0, i1 = 0;
  for (let i = 0; i < cells.length; ++i) {
    const dx = periodic(x - cells[i][0]), dy = periodic(y - cells[i][1]);
    const d = dx * dx + dy * dy;
    if (d < nearest) {
      second = nearest;
      i1 = i0;
      nearest = d;
      i0 = i;
    } else if (d < second) {
      second = d;
      i1 = i;
    }
  }
  // Distance to the bisector, with a signed bevel pointing across it.
  const a = cells[i0], b = cells[i1];
  const dx = periodic(b[0] - a[0]), dy = periodic(b[1] - a[1]);
  const inv = 1 / Math.hypot(dx, dy);
  return {
    gap: (second - nearest) * 0.5 * inv,
    shade: (0.6 * dx - 0.8 * dy) * inv,
    width: 0.76 + 0.59 * Math.abs(a[2] - b[2]),
    pigment: a[2],
  };
}

png(file('surface.png'), 512, 512, (u, v) => {
  const grit = noise(u, v, 268, 19);
  const grain = fbm(u, v, 27, 4, 3);
  const warp = 0.029 * smooth(0, 0.046, Math.hypot(u - 0.5, v - 0.5));
  const x = u + warp * (fbm(u, v, 12, 5, 43) - 0.5);
  const y = v + warp * (fbm(u, v, 13, 5, 90) - 0.5);
  const main = field(x, y, plates);
  const sub = field(x, y, splinters);
  const d = main.gap / (main.width * (0.69 + grain * 0.64));
  const chip = smooth(0.35, 0.75, grain) * (1 - smooth(0.004, 0.042, d));
  const secondary = (1 - smooth(0, 0.0046, sub.gap)) * (0.19 + 0.69 * chip);
  const fault = Math.max(1 - smooth(0, 0.016, d), secondary);
  const bevel = smooth(0.002, 0.0065, d) * (1 - smooth(0.0065, 0.015, d));
  const facets = 0.14 + 0.68 * main.pigment + 0.18 * sub.pigment;
  return [fault, 0.5 + 0.5 * bevel * main.shade, facets, 0.53 * grain + 0.47 * grit];
});

// Four straight-alpha sprites. Build the star from narrow tapered rays of
// unequal length so that translucency does not turn the impact into a disk.
const rays = Array.from({length: 35}, (_, i) => {
  const a = tau * (i + random()) / 35;
  return [Math.cos(a), Math.sin(a), 0.23 + 0.71 * random(), 0.009 + 0.033 * random()];
});
const flecks = Array.from({length: 13}, (_, i) => {
  const a = random() * tau, r = i === 0 ? 0 : 0.19 + random() * 0.55;
  const t = tau * random();
  return [r * Math.cos(a), r * Math.sin(a), Math.cos(t), Math.sin(t),
    i === 0 ? 0.32 : 0.042 + 0.117 * random()];
});

function sprite(index, x, y) {
  const r = Math.hypot(x, y);
  const fade = 1 - smooth(0.87, 0.99, r);
  if (index === 0) {
    let a = 0.75 * Math.exp(-19 * r * r);
    for (const [c, s, length, width] of rays) {
      const h = (x * c + y * s) / length;
      if (h < 0 || h > 1) continue;
      a += (1 - smooth(0, (1 - h) * width + 0.003, Math.abs(x * s - y * c)))
        * (1 - smooth(0.35, 1, h));
    }
    return [1, 1, 1, clamp(a) * fade];
  }
  if (index === 1) {
    const n = fbm(x * 0.31, y * 0.31, 7, 6, 27);
    const dust = fbm(x * 0.37, y * 0.37, 15, 5, 65);
    const depth = 0.78 - r + (n - 0.5) * 0.86 + (dust - 0.5) * 0.44;
    const light = clamp(0.45 + dust * 0.58 - 0.45 * y - 0.3 * depth);
    return [light, light, light, fade * smooth(-0.09, 0.55, depth) * (0.47 + n * 0.49)];
  }
  if (index === 2) {
    let a = 0;
    for (const [u, v, c, s, size] of flecks) {
      const h = ((x - u) * c + (y - v) * s) / size;
      const w = ((x - u) * s - (y - v) * c) / size;
      const d = Math.max(1.31 * h + 0.6 * w, -h - 0.58 * w,
        2.3 * w - h * 0.19, -2.46 * w - h * 0.56);
      a = Math.max(a, 1 - smooth(0.86, 1.06, d));
    }
    return [1, 1, 1, a * fade];
  }
  const drift = fbm(x * 0.39, y * 0.39, 6, 5, 56);
  const erosion = fbm(x * 0.27, y * 0.27, 14, 4, 88);
  const d = r + 0.16 * (drift - 0.5) - 0.78;
  const arc = 1 - smooth(0, 0.034, Math.abs(d));
  const trail = smooth(-0.26, 0.0, d) * (1 - smooth(0.0, 0.07, d));
  return [1, 1, 1, fade * smooth(0.32, 0.68, erosion) * (0.83 * arc + 0.39 * trail)];
}

png(file('sprite.png'), 512, 512, (u, v, x, y) =>
  sprite(Math.floor(u * 2) + 2 * Math.floor(v * 2),
    ((x % 256) + 0.5) / 128 - 1, ((y % 256) + 0.5) / 128 - 1));

// Broken plate with a knife edge, a bevel, and a thicker uneven back.
// The perimeter runs counterclockwise when seen from +Z.
const rim = [
  [-0.17, 0, 0.01], [0.16, 0.066, -0.035], [0.33, 0.26, -0.018],
  [0.224, 0.7, 0.023], [0.059, 1, -0.004], [-0.237, 0.618, -0.04],
  [-0.322, 0.477, 0.014], [-0.292, 0.195, 0.028],
];
const n = rim.length;
const front = rim.map(([x, y], i) => [0.79 * x, 0.12 + 0.78 * y, 0.078 + 0.04 * (i % 3) / 2]);
const verts = [...rim, ...front, [-0.065, 0.34, 0.158], [0.08, 0.48, -0.134]];
const obj = verts.map(p => 'v ' + p.map(c => c.toFixed(5)).join(' '));
for (let i = 1; i <= n; ++i) {
  const j = i % n + 1;
  obj.push(`f ${i} ${j} ${j+n}`, `f ${i} ${j+n} ${i+n}`,
    `f ${i+n} ${j+n} ${2*n+1}`, `f ${j} ${i} ${2*n+2}`);
}
writeFileSync(file('mesh.obj'), obj.join('\n') + '\n');
