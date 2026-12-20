// Angular discharges are laid out in texels. The surface wraps each stroke,
// including its corona, so even the fine return branches cross UV seams.
import { png, rng, clamp, smooth, fbm } from '../../tools/texture.mjs';

const random = rng(0xade901);
const field = n => new Float32Array(n * n);

function stroke(dst, path, width, strength, wrap = false, taper = 0) {
  const n = Math.sqrt(dst.length);
  const border = Math.ceil(3 * width);
  for (let i = 1; i < path.length; i++) {
    const [x, y] = path[i - 1], [u, v] = path[i];
    const dx = u - x, dy = v - y;
    const len2 = Math.max(dx * dx + dy * dy, 1e-6);
    for (let j = Math.floor(Math.min(y, v)) - border; j <= Math.max(y, v) + border; j++) {
      for (let k = Math.floor(Math.min(x, u)) - border; k <= Math.max(x, u) + border; k++) {
        if (!wrap && (j < 0 || j >= n || k < 0 || k >= n)) continue;
        const px = k + 0.5 - x, py = j + 0.5 - y;
        const t = clamp((px * dx + py * dy) / len2);
        const w = 1 - taper * (i - 1 + t) / (path.length - 1);
        const d2 = (px - t * dx) ** 2 + (py - t * dy) ** 2;
        const level = strength * Math.sqrt(w) * Math.exp(-d2 / (width * width * w + 0.28));
        const idx = (j & (n - 1)) * n + (k & (n - 1));
        dst[idx] = Math.max(dst[idx], level);
      }
    }
  }
}

// Offset the intermediate vertex perpendicular to each parent segment.
function fracture(points, depth, amount) {
  for (let pass = 0; pass < depth; pass++) {
    const next = [points[0]];
    for (let i = 1; i < points.length; i++) {
      const [x, y] = points[i - 1], [u, v] = points[i];
      const t = 0.33 + random() * 0.34;
      const h = (2 * random() - 1) * amount;
      next.push([x + t * (u - x) - h * (v - y), y + t * (v - y) + h * (u - x)], points[i]);
    }
    points = next;
    amount *= 0.86;
  }
  return points;
}

// The long channels travel between periodic copies of one strike point.
const main = field(512), branches = field(512), corona = field(512);
for (const route of [
  [[108, 136], [165, 283], [145, 267], [122, 440], [58, 518], [108, 648]],
  [[108, 136], [234, 60], [347, 119], [315, 83], [493, 173], [620, 136]],
  [[122, 440], [303, 379], [398, 269], [371, 275], [493, 173]],
  [[303, 379], [384, 471], [385, 461], [347, 631]],
]) {
  const path = fracture(route, 4, 0.26);
  stroke(main, path, 3.0, 1, true);
  stroke(corona, path, 15, 1, true);
  for (let i = 4; i < path.length; i += 6 + Math.floor(random() * 7)) {
    const [x, y] = path[i], [a, b] = path[i - 3];
    const r = 37 + random() * 84;
    const theta = Math.atan2(y - b, x - a) + (random() < 0.5 ? -1 : 1) * (0.53 + random());
    const fork = fracture([[x, y], [x + r * Math.cos(theta), y + r * Math.sin(theta)]], 4, 0.33);
    stroke(branches, fork, 2.17, 1, true, 0.97);
    stroke(corona, fork, 9, 0.56, true, 0.92);
    const [cx, cy] = fork[7];
    const twig = fracture([[cx, cy], [cx - 0.36 * r * Math.sin(theta), cy + 0.36 * r * Math.cos(theta)]], 3, 0.32);
    stroke(branches, twig, 1.64, 0.84, true, 0.95);
  }
}

png(new URL('surface.png', import.meta.url), 512, 512, (u, v, x, y) => {
  const i = y * 512 + x;
  return [main[i], branches[i], corona[i], fbm(u, v, 5, 4, 93)];
});

// Each atlas frame stores white-hot centres and colder, transparent edges.
const frames = Array.from({length: 8}, () => ({core: field(256), glow: field(256)}));
function wire(index, points, width, power, taper = 0) {
  const { core, glow } = frames[index];
  stroke(core, points, width, power, false, taper);
  stroke(glow, points, width * 3.9, power, false, taper);
}

// A broad conducting ribbon and a thinner split return stroke. Both span U.
wire(0, [[0,128], [57,123], [91,136], [85,130], [143,120], [176,135], [232,125], [256,128]], 10.8, 1);
wire(0, [[57,123], [85,108], [71,105], [101,66], [114,70], [132,31]], 5, 0.88, 0.95);
wire(0, [[176,135], [184,166], [207,154], [207,187], [239,205]], 4, 0.86, 0.97);
wire(1, [[0,128], [82,130], [116,111], [103,121], [174,140], [213,122], [256,128]], 7.4, 1);
wire(1, [[49,130], [81,167], [75,169], [98,193], [134,150], [159,149], [174,140]], 4.4, 0.83, 0.38);
wire(1, [[116,111], [157,97], [142,76], [175,69], [203,33]], 3.8, 0.8, 0.94);

// Three related exposures. The front advances along the same bent arms,
// then leaves small isolated tips after the central flash has gone out.
for (const [angle, length] of [[0.32, 113], [1.1, 81], [2.2, 94], [3.06, 107], [4.29, 116], [5.39, 62]]) {
  const ray = fracture([[128, 128], [128 + length * Math.cos(angle), 128 + length * Math.sin(angle)]], 3, 0.36);
  const [x, y] = ray[4];
  const fork = fracture([[x, y], [x + 33 * Math.cos(angle - 0.8), y + 33 * Math.sin(angle - 0.8)]], 2, 0.32);
  wire(2, ray.slice(0, 6), 6, 1, 0.89);
  wire(3, ray, 4.7, 1, 0.92);
  wire(3, fork, 3, 0.85, 0.93);
  wire(4, ray.slice(3), 3.8, 0.94, 0.92);
  wire(4, fork.slice(2), 2.6, 0.8, 0.87);
}

// Ejected sliver, hot pin on polished metal, and a diffuse contact pool.
wire(5, [[128,76], [128,192], [135,219]], 18, 1, 0.98);
wire(5, [[128,76], [128,37]], 17, 1, 0.96);
for (const [x, y] of [[18,128], [238,128], [128,52], [128,204]]) {
  wire(6, [[128,128], [x,y]], 6.5, 1, 0.99);
}

png(new URL('sprite.png', import.meta.url), 1024, 512, (u, v, x, y) => {
  const index = (x >> 8) + (y >> 8) * 4;
  const a = x % 256, b = y % 256, i = b * 256 + a;
  const r2 = (a - 127.5) ** 2 + (b - 127.5) ** 2;
  let core = frames[index].core[i], glow = frames[index].glow[i];
  if (index === 2 || index === 6 || index === 7) {
    core = Math.max(core, Math.exp(-r2 / (index === 7 ? 850 : 260)));
    glow = Math.max(glow, Math.exp(-r2 / (index === 7 ? 4200 : 1420)));
  }
  const border = smooth(0.5, 6, Math.min(a, b, 255 - a, 255 - b));
  const heat = smooth(0, 0.9, core);
  return [0.20 + 0.80 * heat, 0.33 + 0.67 * heat, 1, border * (0.75 * core + 0.25 * glow)];
});
