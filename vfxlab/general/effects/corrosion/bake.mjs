import { writeFileSync } from 'node:fs';
import { png, noise, fbm, rng, clamp, smooth } from '../../tools/texture.mjs';

// A jittered lattice keeps both the hollows and the fracture network periodic.
function cavities(period, seed) {
  const random = rng(seed);
  const sites = Array.from({length: period ** 2}, () => ({
    x: random() * 0.74 + 0.13, y: random() * 0.74 + 0.13,
    width: 0.09 + random() ** 1.65 * 0.39, depth: 0.43 + random() * 0.57,
  }));
  return (u, v, raggedness) => {
    const x = (u - Math.floor(u)) * period, y = (v - Math.floor(v)) * period;
    let first = Infinity, second = Infinity, site;
    for (let j = Math.floor(y) - 1; j <= Math.floor(y) + 1; ++j) {
      for (let i = Math.floor(x) - 1; i <= Math.floor(x) + 1; ++i) {
        const point = sites[((j + period) % period) * period + (i + period) % period];
        const d = Math.hypot(i + point.x - x, j + point.y - y);
        if (d < first) {
          second = first;
          first = d;
          site = point;
        } else second = Math.min(d, second);
      }
    }
    const r = first / site.width + raggedness;
    return {
      pit: site.depth * (1 - smooth(0.57, 1.13, r)),
      lip: 1 - smooth(0.04, 0.25, Math.abs(r - 1.07)),
      crack: 1 - smooth(0.005, 0.065, second - first),
    };
  };
}

const width = 512;
const pits = cavities(10, 308), pores = cavities(27, 126);
const maps = Array.from({length: 4}, () => new Float32Array(width ** 2));
const [front, salt, depth, height] = maps;
for (let y = 0; y < width; ++y) {
  for (let x = 0; x < width; ++x) {
    const u = (x + 0.5) / width, v = (y + 0.5) / width;
    const i = x + y * width;
    const wu = u + (fbm(u, v, 5, 5, 51) - 0.5) * 0.088;
    const wv = v + (fbm(u, v, 5, 5, 13) - 0.5) * 0.088;
    const grain = noise(u, v, 343, 18) - 0.5;
    const crumb = fbm(wu, wv, 51, 3, 91) - 0.5;
    const p = pits(wu, wv, crumb * 0.75);
    const m = pores(u, v, grain * 0.4);
    const stain = fbm(wu, wv, 4, 6, 4) - 0.5;
    const streak = fbm(wu * 4, wv, 8, 4, 87) - 0.5;
    const fault = p.crack * smooth(-0.16, 0.1, stain + 0.37 * streak);
    depth[i] = clamp(Math.max(p.pit, m.pit * 0.9, fault * 0.88) + crumb * 0.18);
    front[i] = clamp(0.46 + 1.35 * stain + streak * 0.31 + crumb * 0.66 + depth[i] * 0.28);
    salt[i] = clamp(0.48 + 1.94 * (fbm(wu, wv, 3, 6, 32) - 0.5)
                    + 0.65 * streak + 0.47 * crumb);
    height[i] = 0.35 * front[i] + 0.23 * smooth(0.43, 0.56, salt[i])
              + 0.28 * p.lip + 0.16 * m.lip - 0.65 * depth[i]
              + 0.21 * crumb + 0.063 * grain;
  }
}
png(new URL('surface.png', import.meta.url), width, width, (u, v, x, y) => {
  const i = x + y * width;
  const at = (dx, dy) => height[(x + dx + width) % width + ((y + dy + width) % width) * width];
  const bevel = 0.78 * (at(1, 1) - at(-1, -1)) + 0.41 * (at(3, 2) - at(-3, -2));
  return [front[i], salt[i], depth[i], 0.5 + bevel];
});

// Flake silhouettes have a ragged mineral face, a broken edge and a dark fold.
// The first two atlas tiles use distinct cuts. The other two carry dust and grit.
const cuts = [
  [[-0.62,-0.14],[-0.28,-0.66],[0.19,-0.49],[0.46,-0.06],
   [0.23,-0.03],[0.29,0.28],[-0.15,0.56],[-0.48,0.26]],
  [[-0.45,-0.62],[0.18,-0.51],[0.55,-0.07],[0.48,0.37],
   [0.26,0.23],[-0.12,0.69],[-0.19,0.23],[-0.52,0.08]],
];
function signedEdge(points, x, y) {
  let inside = false, dist = Infinity;
  let [a,b] = points.at(-1);
  for (const [c,d] of points) {
    const dx = c - a, dy = d - b;
    const t = clamp(((x - a) * dx + (y - b) * dy) / (dx * dx + dy * dy));
    dist = Math.min(dist, Math.hypot(x - a - t * dx, y - b - t * dy));
    if ((b > y) !== (d > y) && x < a + (y - b) * dx / dy) inside = !inside;
    a = c;
    b = d;
  }
  return inside ? dist : -dist;
}

const random = rng(173);
const grit = Array.from({length: 4}, (_, frame) =>
  Array.from({length: [9, 7, 32, 58][frame]}, () => {
    const a = random() * 2 * Math.PI, r = Math.sqrt(random()) * 0.77;
    return {x: r * Math.cos(a), y: r * Math.sin(a),
            width: 0.013 + random() ** 2 * (frame < 2 ? 0.095 : 0.047),
            shade: 0.28 + 0.72 * random()};
  }));
png(new URL('sprite.png', import.meta.url), 256, 256, (u, v) => {
  const frame = Math.floor(2 * u) + 2 * Math.floor(2 * v);
  const x = (u * 2 % 1) * 2 - 1, y = (v * 2 % 1) * 2 - 1;
  const f = fbm(u, v, 13, 5, 27) - 0.5, n = noise(u, v, 128, 81) - 0.5;
  let alpha = 0, shade = 1;
  if (frame < 2) {
    const d = signedEdge(cuts[frame], x, y) + 0.23 * f + 0.028 * n;
    const fold = smooth(-0.05, 0.015, x - 0.46 * y + 0.22 * f);
    shade = 0.73 + 0.85 * f + 0.15 * n - 0.44 * fold + 0.53 * (1 - smooth(0.0, 0.082, d));
    alpha = smooth(-0.014, 0.018, d);
  } else if (frame === 2) {
    const r = Math.hypot(x, 1.1 * y);
    alpha = (1 - smooth(0.05, 0.94, r)) * clamp(0.47 + 1.27 * f + 0.18 * n);
    shade = 0.71 + 0.84 * f;
  }
  for (const g of grit[frame]) {
    const d = Math.abs(x - g.x) + Math.abs(y - g.y) * 0.74;
    const a = 1 - smooth(g.width - 0.012, g.width + 0.012, d);
    if (a > alpha) {
      alpha = a;
      shade = g.shade;
    }
  }
  return [shade, shade * (0.95 + 0.24 * f), shade * (0.81 + 0.39 * f), alpha];
});

// Closed, thin sheet bent up at the tip. The two side edges tear independently.
const sheet = [
  [-0.13,0.00,0.00], [0.08,0.02,0.00],
  [-0.31,0.20,0.02], [0.27,0.26,0.02],
  [-0.26,0.47,0.05], [0.14,0.43,0.04],
  [-0.17,0.56,0.08], [0.30,0.52,0.06],
  [-0.26,0.75,0.15], [0.26,0.71,0.12],
  [-0.17,0.90,0.25], [0.08,0.83,0.20],
  [-0.01,1.00,0.39], [0.07,0.96,0.35],
];
const back = sheet.length;
const obj = [];
for (const offset of [0, -0.036]) {
  for (const [x,y,z] of sheet) obj.push(`v ${x} ${y} ${(z + offset).toFixed(3)}`);
}
function quad(a,b,c,d) {
  obj.push(`f ${a} ${b} ${c}`, `f ${a} ${c} ${d}`);
}
function wall(a,b) {
  quad(a, a + back, b + back, b);
}
for (let i = 1; i < back - 1; i += 2) {
  quad(i, i + 1, i + 3, i + 2);
  quad(i + back, i + 2 + back, i + 3 + back, i + 1 + back);
  wall(i + 2, i);
  wall(i + 1, i + 3);
}
wall(1,2);
wall(back,back - 1);
writeFileSync(new URL('mesh.obj', import.meta.url), obj.join('\n') + '\n');
