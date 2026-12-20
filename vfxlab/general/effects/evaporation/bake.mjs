import { png, noise, fbm, rng, clamp, smooth } from '../../tools/texture.mjs';

const sq = x => x * x;
const tau = 2 * Math.PI;

// A film breaks up into separate beads. Wrap even the beads that straddle an edge.
const side = 512;
const beads = new Float32Array(side * side);
const random = rng(30217);
function droplet(cx, cy, r) {
  const ry = r * (1 + 0.45 * random());
  const lean = 0.18 * (random() - 0.5);
  for (let y = Math.floor(cy - ry); y <= cy + ry; y++) {
    const v = (y - cy) / ry;
    for (let x = Math.floor(cx - 1.3 * r); x <= cx + 1.3 * r; x++) {
      const u = ((x - cx) / r - lean * v) / (1 + 0.15 * v);
      const i = ((y + side) % side) * side + ((x + side) % side);
      beads[i] = Math.max(beads[i], Math.sqrt(clamp(1 - u * u - v * v)));
    }
  }
}
for (let i = 0; i < 970; i++) {
  const x = random() * side, y = random() * side;
  const r = 1.2 + 6.7 * random() ** 4;
  droplet(x, y, r);
  if (r > 4.5) droplet(x + r * 0.24, y - r * 2.1, r * 0.35);
}
const bead = (x, y) => beads[((y + side) % side) * side + ((x + side) % side)];
png(new URL('surface.png', import.meta.url), side, side, (u, v, x, y) => {
  const a = fbm(u, v, 6, 4, 29) - 0.5;
  const b = fbm(u, v, 6, 4, 12) - 0.5;
  const film = fbm(u + 0.21 * a, v + 0.18 * b, 4, 6, 43);
  const run = fbm(u + 0.055 * b, v, 13, 4, 105) - 0.5;
  const dx = bead(x - 1, y) - bead(x + 1, y);
  const dy = bead(x, y - 1) - bead(x, y + 1);
  return [
    clamp((film - 0.5) * 1.45 + run * 0.31 + 0.5),
    bead(x, y), 0.5 + 0.96 * dx + 0.19 * a, 0.5 + 0.96 * dy + 0.19 * b,
  ];
});

// Two independent rising jets. Transport density backwards through a succession
// of counter-rotating eddies. Each time slice becomes a straight-alpha tile.
const n = 160, steps = 30;
const frames = [];
const at = (field, x, y) => {
  if (x < 0 || x >= n - 1 || y < 0 || y >= n - 1) return 0;
  const ix = Math.floor(x), iy = Math.floor(y), i = iy * n + ix;
  const a = x - ix, b = y - iy;
  return (field[i] * (1 - a) + field[i + 1] * a) * (1 - b)
    + (field[i + n] * (1 - a) + field[i + n + 1] * a) * b;
};
function jet(seed, direction) {
  const rand = rng(seed);
  const phase = tau * rand();
  const pairs = Array.from({ length: 7 }, (_, i) => ({
    time: -1.05 + 0.315 * i, width: 0.076 + rand() * 0.062,
    skew: rand() - 0.5, turn: 4.8 + rand() * 5,
  }));
  let field = new Float32Array(n * n), next = new Float32Array(n * n);
  const flow = Float32Array.from(field, (_, i) =>
    fbm((i % n) / n, Math.floor(i / n) / n, 8, 4, seed) - 0.5);
  const ticks = 60;
  for (let tick = -ticks; tick < ticks; tick++) {
    const t = tick / ticks;
    const vortices = [];
    for (const p of pairs) {
      const age = t - p.time;
      if (age < 0 || age > 1.55) continue;
      const h = 0.14 + 0.55 * age;
      const cx = 0.5 + direction * (0.065 * Math.sin(6 * p.time + phase) + 0.045 * age);
      for (const sign of [-1, 1]) {
        const r = p.width * (1 + 0.36 * sign * p.skew + 0.34 * age);
        vortices.push({
          x: cx + sign * r, y: h + p.skew * sign * 0.098,
          falloff: 0.75 / (r * r),
          speed: -sign * p.turn * smooth(0, 0.26, age) * smooth(1.55, 0.84, age),
        });
      }
    }
    // Stop feeding the column before the last frame to let its tail lift free.
    const feed = smooth(0.64, 0.12, t);
    const inlet = 0.5 + 0.044 * Math.sin(7 * t + phase) + 0.024 * Math.sin(16 * t);
    for (let j = 0; j < n; j++) {
      const y = (j + 0.5) / n;
      const wave = Math.sin(8 * y - 4.5 * t + phase);
      for (let i = 0; i < n; i++) {
        const x = (i + 0.5) / n, k = j * n + i;
        const turbulence = flow[((j + n - Math.floor(0.48 * tick * n / ticks)) % n) * n + i];
        let vx = direction * (0.09 * wave + 0.055 * y) + 0.21 * turbulence;
        let vy = 0.55 + 0.19 * flow[k] - 0.18 * Math.abs(x - 0.5);
        for (const e of vortices) {
          const dx = x - e.x, dy = y - e.y;
          const distance = (dx * dx + dy * dy) * e.falloff;
          if (distance > 5.5) continue;
          const angle = e.speed * Math.exp(-distance);
          vx -= dy * angle;
          vy += dx * angle;
        }
        const carried = at(field, i - vx * n / ticks, j - vy * n / ticks);
        const decay = 0.996 - 0.012 * y + 0.008 * turbulence;
        let vapor = carried * decay;
        if (y < 0.22 && feed > 0) {
          const d = (x - inlet + 0.049 * flow[k]) / 0.073;
          const source = Math.exp(-sq(d) - sq((y - 0.12) / 0.05));
          const filament = 0.68 + 0.27 * Math.sin(8 * d + phase + 9 * t) + 0.4 * turbulence;
          vapor += (1 - vapor) * source * filament * feed * 0.47;
        }
        next[k] = vapor;
      }
    }
    [field, next] = [next, field];
    if (tick >= 0 && tick % 2 === 0) frames.push(field.slice());
  }
}
jet(373, -1);
jet(182, 1);

// Last four tiles are a diffuse veil, small rolling puff, water bead and pin light.
png(new URL('sprite.png', import.meta.url), 8 * n, 8 * n, (_, __, x, y) => {
  const frame = Math.floor(x / n) + 8 * Math.floor(y / n);
  const i = x % n, j = n - 1 - y % n;
  const u = (i + 0.5) / n, v = (j + 0.5) / n;
  const rim = smooth(0.025, 0.26, Math.min(u, 1 - u)) * smooth(0.028, 0.21, Math.min(v, 1 - v));
  if (frame < frames.length) {
    const f = frames[frame];
    const t = (frame % steps) / steps;
    const w = v - t * 0.64;
    const curl = fbm(u + t * 0.045, w, 9, 4, 33) - 0.5;
    const drift = fbm(u - t * 0.071, w + 0.1 * curl, 6, 4, 91) - 0.5;
    const px = i + n * (0.062 + 0.12 * v) * curl;
    const py = j + n * (0.074 + 0.15 * v) * drift;
    const d = at(f, px, py);
    const slope = at(f, px - 2, py + 3) - at(f, px + 2, py - 3);
    const light = clamp(0.78 + 0.31 * v - 0.16 * d - 0.48 * slope);
    const mist = 1 + 0.53 * drift + 0.64 * (noise(u, w, 23, 47) - 0.5);
    const fade = smooth(0.98, 0.58, v + drift * 0.21);
    return [0.87 * light, 0.95 * light + 0.045, light + 0.14, clamp(d * 1.15 * mist) * rim * fade];
  }
  const dx = u * 2 - 1, dy = v * 2 - 1, r = Math.hypot(dx, dy);
  if (frame < 62) {
    const swirl = 3.5 * Math.exp(-r * r * 4);
    const a = Math.atan2(dy, dx) + swirl;
    const texture = fbm(r * Math.cos(a), r * Math.sin(a), 3, 5, 911);
    const w = frame === 60 ? 0.12 : 0.54;
    return [0.85, 0.94, 1, smooth(0.91, 0.03, r + w * (0.5 - texture)) * texture * rim];
  }
  if (frame === 62) {
    const rad = Math.hypot(dx, dy * 0.92);
    const edge = Math.exp(-sq((rad - 0.53) / 0.077));
    const spec = Math.exp(-sq((dx + 0.21) / 0.17) - sq((dy - 0.25) / 0.15));
    const drop = smooth(0.65, 0.5, rad);
    return [0.63 + spec, 0.84 + spec, 1, drop * (0.21 + 0.61 * edge + spec)];
  }
  return [1, 1, 1, (Math.exp(-sq(r * 3.7)) + 0.17 * Math.exp(-sq(r * 1.8))) * smooth(0.96, 0.55, r)];
});
