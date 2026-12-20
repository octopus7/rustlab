// A four-second implosion. All distances are metres, with the floor at y = 0.
import { World } from '../../tools/world.mjs';
import { filteredPng as png, rng, noise, fbm, smooth, clamp } from '../../tools/texture.mjs';

const w = new World(import.meta.url, {
  title: 'Implosion',
  description: 'A black core tears stone from the ground. Dust, plasma and branching arcs spiral inward until the core snaps shut.',
  channels: 'R turbulent density / G filament ridges / B mineral grain / A fracture lines',
  accent: [0.19, 0.9, 1],
  layers: ['Event horizon', 'Accretion', 'Uprooted rock', 'Dust wakes', 'Arcs', 'Incandescence', 'Pressure front', 'Light'],
  atlas: [4, 3], curve: [[0, 1], [4, 1]],
});
const {sin, cos, exp, pow, abs, PI, hypot, max, min, sqrt} = Math;
const tau = 2 * PI;
const lerp = (a, b, t) => a + (b - a) * t;
const mix = (a, b, t) => a.map((x, i) => lerp(x, b[i], t));
const add = (a, b) => a.map((x, i) => x + b[i]);
const mul = (a, k) => a.map(x => x * k);
const pulse = (x, k) => exp(-x * x * k);
const window = (u, attack, release) => smooth(0, attack, u) * smooth(1, release, u);
const random = rng(0xd35c3e7);
const range = (a, b) => lerp(a, b, random());
const chance = t => random() < t;
const glow = {add: true};
const ice = [0.075, 1.2, 2.2], amber = [2.5, 0.68, 0.12];
const file = name => new URL(name, import.meta.url);

// A repeating flow field. The accretion sheet stretches it around several
// differentially rotating orbits. Rock faces use the same maps isotropically.
png(file('surface.png'), 512, 512, (u, v) => {
  const x = u + 0.09 * (fbm(u, v, 5, 5, 29) - 0.5);
  const y = v + 0.08 * (fbm(u, v, 4, 5, 68) - 0.5);
  const grain = fbm(u, v, 39, 4, 192);
  const cloud = fbm(x, y, 6, 6, 479);
  const curl = fbm(x + 0.07 * cloud, y - 0.035 * cloud, 13, 5, 72);
  const ridge = pow(1 - abs(2 * curl - 1), 6);
  const vein = 1 - smooth(0.007, 0.041, abs(cloud - 0.48 + 0.07 * (grain - 0.5)));
  return [smooth(0.21, 0.82, cloud), ridge, 0.65 * grain + 0.35 * noise(u, v, 290, 61), vein];
});

const chips = Array.from({length: 37}, (_, i) => {
  const a = range(0, tau), d = range(0, 0.81), b = range(0, PI);
  return [d * cos(a), d * sin(a), cos(b), sin(b), i < 4 ? range(0.07, 0.15) : range(0.014, 0.067)];
});
const spoke = Array.from({length: 93}, (_, i) => {
  const a = tau * (i + random()) / 93;
  return [cos(a), sin(a), range(0.17, 0.95), range(0.0025, 0.012)];
});
function brush(id, x, y) {
  const r = hypot(x, y), h = abs(y);
  const round = smooth(0.98, 0.8, r);
  const edge = smooth(0.986, 0.972, max(abs(x), h));
  const white = a => [1, 1, 1, a * edge];
  if (id === 0) return white((0.24 * pulse(r, 5) + 0.76 * pulse(r, 20)) * round);
  if (id === 1) { // Broad tail on the left, hot point on the right.
    const t = (x + 1) * 0.5;
    return white((pulse(h, 64) + 0.18 * pulse(h, 7)) * pow(t, 1.6) * smooth(1, 0.93, t));
  }
  if (id === 2) { // Lightning. Keep the trough between branches dark.
    return white((0.82 * pulse(h, 95) + 0.17 * pulse(h, 12) + 0.026 * pulse(h, 4))
      * (0.83 + 0.32 * noise(x, y, 15, 1)));
  }
  if (id === 3) return white(round * (pulse(r, 25) + 0.74 * pulse(r, 8)
    + 0.85 * (pulse(h, 560) + pulse(x, 610)) * (1 - r) ** 2));
  if (id === 4 || id === 5) {
    // Backlight the high-frequency edge of an eroded dust cloud.
    const f = fbm(0.46 * x, 0.46 * y, 5, 6, id * 71);
    const g = fbm(0.4 * x + 0.18 * f, 0.4 * y, 10, 5, id * 31);
    const d = 0.71 - r + 1.11 * (f - 0.5) + 0.69 * (g - 0.5);
    const l = clamp(0.6 + 0.58 * (g - 0.5) - 0.32 * y - 0.48 * d + 0.26 * pulse(d - 0.12, 44));
    return [l, l, l, round * smooth(-0.14, 0.47, d) * (0.41 + 0.47 * g)];
  }
  if (id === 6) {
    let a = 0;
    for (const [cx, cy, c, s, b] of chips) {
      const u = ((x - cx) * c + (y - cy) * s) / b;
      const v = ((y - cy) * c - (x - cx) * s) / b;
      a = max(a, 1 - smooth(0.77, 1.08, max(abs(v * 1.76 + u * 0.3), u + v * 0.55, -u + v)));
    }
    return white(a * round);
  }
  if (id === 7) return white((pulse(h, 510) * 0.75 + 0.25 * pulse(h, 61))
    * (0.37 * pulse(x, 4) + 0.63 * pulse(x, 19) + 0.05 * pulse(abs(x) - 0.51, 310)));
  if (id === 8) {
    const t = (x + 1) * 0.5;
    const f = fbm(x * 0.12, y * 0.55, 9, 5, 28);
    const v = y + (f - 0.5) * 0.49;
    const g = fbm(x * 0.24, v * 0.71, 13, 5, 325);
    return white(1.37 * smooth(0, 0.8, t) * smooth(1, 0.81, t)
      * smooth(0.19, 0.8, g) * pulse(v, 5 + 19 * t));
  }
  if (id === 9) {
    const a = Math.atan2(y, x) / tau;
    const f = fbm(a, r, 7, 5, 42), g = fbm(a * 2, r * 8, 21, 4, 22);
    const d = r - 0.78 + (f - 0.5) * 0.1;
    return white(round * (pulse(d, 2900) * 0.65 + pulse(d, 127) * 0.68) * smooth(0.15, 0.84, g + f * 0.17));
  }
  if (id === 10) {
    const a = Math.atan2(y, x) / tau, d = r - 0.68 + 0.03 * (fbm(a, r, 7, 5) - 0.5);
    return white(round * (pulse(d, 2100) * 0.91 + pulse(d, 143) * 0.24)
      * (0.49 + 0.68 * fbm(a * 4, r, 5, 4, 21)));
  }
  let a = 0;
  for (const [c, s, length, width] of spoke) {
    const t = (x * c + y * s) / length;
    if (t > 0 && t < 1) a += (1 - t) ** 2 * pulse((x * s - y * c) / width, 1);
  }
  return white(round * a);
}
png(file('sprite.png'), 1024, 768, (u, v, x, y) =>
  brush(Math.floor(u * 4) + 4 * Math.floor(v * 3), (x % 256 + 0.5) / 128 - 1, (y % 256 + 0.5) / 128 - 1));

// First tension, slow draw, runaway collapse, then a short afterimage.
const close = 2.92;
const crush = t => smooth(2.47, close, t);
const field = t => (0.18 + 0.82 * smooth(0.03, 1.51, t)) * smooth(2.98, 2.83, t);
const radius = t => 0.012 + (0.53 * smooth(0.04, 0.56, t) + 0.71 * smooth(0.45, 1.56, t)
  + 0.05 * sin(t * 8) * smooth(0.33, 1.3, t) + 0.09 * smooth(1.95, 2.56, t)) * (1 - crush(t) ** 1.75);
const center = t => [0, 2.02 + 0.96 * smooth(-0.12, 1.89, t) + 0.07 * sin(t * 4.5) - 0.24 * crush(t), 0];
const spin = t => 1.02 * t + 0.53 * t ** 2 + 2.4 * crush(t);
const discTilt = t => [0.52 + 0.057 * sin(2.7 * t), 0, 0.32 - 0.091 * sin(3.6 * t)];
function orbit(t, r, a, h = 0) {
  const [x, , z] = discTilt(t);
  const i = r * cos(a), j = h * cos(x) - r * sin(a) * sin(x);
  return add(center(t), [i * cos(z) - j * sin(z), i * sin(z) + j * cos(z), h * sin(x) + r * sin(a) * cos(x)]);
}
w.camera(t => {
  const arc = 0.35 - t * 0.193;
  const dolly = 11.91 - 2.29 * smooth(0, 2.86, t) + 1.53 * smooth(2.91, 3.8, t);
  const shock = 0.097 * pulse(t - 2.99, 78) + 0.013 * field(t);
  return {
    eye: [sin(arc) * dolly + shock * cos(43 * t), 1.14 + 1.48 * smooth(0, 3.27, t)
      + shock * sin(t * 67), dolly * cos(arc)],
    aim: [0, center(t)[1] - 0.23 + 0.13 * sin(2.6 * t), 0],
    fov: 42.3 - 2.1 * smooth(0.4, 2.84, t) + 3.1 * smooth(2.86, 3.14, t),
    roll: 0.021 * sin(2 * t) + shock * sin(61 * t) * 0.33,
  };
});

// Sphere and disc are independent so the black core occludes the rear
// accretion streams, dust, arcs and rocks with the ordinary scene depth.
function globe() {
  const vertices = [[0, -1, 0]], faces = [], rows = 34, cols = 80;
  const at = (i, j) => 1 + (i - 1) * cols + j % cols;
  for (let i = 1; i < rows; i++) {
    const a = PI * (i / rows - 0.5);
    for (let j = 0; j < cols; j++) {
      const b = tau * j / cols;
      vertices.push([cos(a) * cos(b), sin(a), cos(a) * sin(b)]);
      if (i === 1) faces.push([0, at(i, j), at(i, j + 1)]);
      else faces.push([at(i-1,j), at(i,j), at(i-1,j+1)], [at(i,j), at(i,j+1), at(i-1,j+1)]);
    }
  }
  const top = vertices.push([0, 1, 0]) - 1;
  for (let j = 0; j < cols; j++) faces.push([top, at(rows-1, j+1), at(rows-1,j)]);
  return w.mesh(vertices, faces);
}
function annulus() {
  const vertices = [], faces = [], uv = [], cols = 100, rows = 14;
  for (let i = 0; i <= rows; i++) {
    const r = lerp(0.93, 3.83, (i / rows) ** 1.3);
    for (let j = 0; j <= cols; j++) {
      const a = tau * j / cols;
      const b = vertices.length;
      vertices.push([r * cos(a), 0, r * sin(a)]);
      uv.push([j / cols, r]);
      if (i * j) faces.push([b-1, b, b-cols-2], [b, b-cols-1, b-cols-2]);
    }
  }
  return w.mesh(vertices, faces, uv);
}
const sphere = globe(), disc = annulus();
for (const mode of [0, 1, 2]) {
  w.track(mode === 2 ? 1 : 0, 'mesh', 0.025, close, 107, t => ({
    p: center(t), s: radius(t) * (mode === 1 ? 2.32 : 1),
    r: mode === 2 ? discTilt(t) : [0, 0, 0],
    a: mode === 0 ? 1 : smooth(0.04, 0.4, t),
    fx: [mode, spin(t), field(t), crush(t)],
  }), {mesh: mode === 2 ? disc : sphere, add: mode !== 0});
}

// Different cuts of basalt. Staggered bevels on both ends give a tumbling
// fragment a changing silhouette and catch the tiny glints of core light.
function basalt(i) {
  const vertices = [], faces = [], count = 5 + i % 4;
  const cuts = Array.from({length: count}, (_, j) => [
    (j + range(-0.24, 0.24)) * tau / count, range(0.39, 0.61), range(-0.15, 0.15),
  ]);
  for (const [h, s, phase] of [[-0.39, 0.63, -0.1], [-0.16, 1, 0], [0.24, 0.92, 0.13], [0.46, 0.58, 0.17]]) {
    for (const [a, b, j] of cuts) {
      const d = b * s * range(0.85, 1.18);
      vertices.push([cos(a + phase) * d + h * 0.23, h + j + range(-0.048, 0.048), sin(a + phase) * d]);
    }
  }
  for (let j = 0; j < count; j++) {
    const k = (j + 1) % count;
    for (let layer = 0; layer < 3; layer++) {
      const a = count * layer + j, b = count * layer + k;
      faces.push([a, a + count, b], [b, a + count, b + count]);
    }
    if (j > 0 && k !== 0) faces.push([0, j, k], [3*count, 3*count+k, 3*count+j]);
  }
  return w.mesh(vertices, faces);
}
const rocks = Array.from({length: 8}, (_, i) => basalt(i));
function pull(t0, t1, distance, angle, lift, sweep, height = 0.03) {
  // Slow vertical unseating, a moment of suspension and then a plunge.
  return t => {
    const u = clamp((t - t0) / (t1 - t0));
    const d = (1 - 0.14 * u - 0.86 * u ** 2.62) ** 0.68;
    const a = angle - sweep * (0.26 * u + 0.74 * u ** 3.15);
    const y = lerp(center(t)[1], height, d) + lift * sin(PI * u ** 1.34);
    return [d * distance * cos(a), y, d * distance * sin(a)];
  };
}
const floorQuad = [-0.5 * PI, 0, 0];
const heroes = [
  // start, arrival, radius, azimuth, loft, sweep, size
  [0.39, 2.41, 5.84, 3.87, 3.63, 1.3, 1.07],
  [0.81, 2.83, 4.72, 0.58, 2.89, 1.2, 1.12],
  [0.51, 2.64, 5.32, -0.17, 4.23, 1.52, 0.81],
  [1.02, 2.53, 4.41, 2.92, 0.86, 0.94, 0.8],
  [0.04, 1.46, 5.32, 3.68, 2.56, 1.18, 0.78],
  [0.22, 1.63, 5.87, 0.42, 1.6, 1.42, 0.88],
  [1.58, 2.87, 6.18, 3.37, 1.24, 1.36, 0.93],
  [1.76, 2.88, 6.68, -0.31, 3.39, 1.22, 1.01],
];
for (let i = 0; i < 192; i++) {
  const big = i < 48;
  const t1 = range(0.87, 2.9);
  const [start, end, dist, angle, lift, sweep, size] = heroes[i] ?? [
    max(0.015, t1 - range(0.68, 1.92)), t1, range(3.34, 7.04), range(0, tau),
    range(0.17, big ? 3.83 : 5.73), range(0.71, 1.68), big ? range(0.25, 0.57) : range(0.06, 0.25),
  ];
  const pos = pull(start, end, dist, angle, lift, sweep, -size * 0.27);
  const dims = mul([range(0.82, 1.43), range(0.34, 0.97), range(0.61, 1.24)], size);
  const axis = [range(-4, 4), range(-8, 0), range(-5, 5)];
  const base = [range(-0.46, 0.46), angle, range(-0.22, 0.36)];
  // Keep the large right-hand slab turning across the line of sight.
  if (i === 1) {
    dims[0] *= 0.91;
    dims[1] *= 1.84;
    axis[0] -= 1.18;
    axis[2] -= 2.39;
  }
  const stone = mul([0.116, 0.109, 0.103], range(0.49, 1.27)), seed = random();
  const mesh = rocks[i % rocks.length];
  w.track(2, 'mesh', start, end, big ? 24 : 14, (t, u) => ({
    p: pos(t), s: mul(dims, (0.18 + 0.82 * smooth(0, 0.14, u)) * (1 - 0.85 * smooth(0.78, 1, u))),
    r: add(base, mul(axis, u * (0.29 + 0.71 * u))), c: stone,
    fx: [3, center(t)[1], field(t), seed],
  }), {mesh});
  if (big) {
    w.track(2, 'plane', start, end, 12, (t, u) => {
      const [x, y, z] = pos(t);
      return {p: [x + 0.22*y, 0.016, z + 0.15*y], s: size * 2.65 + max(y, 0) * 0.54, r: floorQuad, c: [0, 0, 0],
        a: 0.89 * window(u, 0.12, 0.74) * exp(-1.7 * max(y, 0))};
    });
    const tint = cos(angle) > 0 ? [0.42, 0.62, 0.73] : [0.75, 0.54, 0.41];
    for (let k = 0; k < 2; k++) {
      w.track(3, 'beam', start, end, 15, (t, u) => {
        const lead = pos(t), tail = pos(t - (k ? 0.18 : 0.32));
        const s = size * (1 + u);
        return {p: tail, q: lead, frame: k ? 6 : 8, c: k ? [0.025, 0.023, 0.024] : tint,
          s: [1.43*s, 0.81*s, 1], a: (k ? 0.78 : 0.46) * window(u, 0.16, 0.76)};
      });
    }
    const turn = range(-2.16, 2.16);
    w.track(3, 'sprite', start, min(end, start + 1.11), 10, (t, u) => {
      const [x, , z] = pos(start);
      return {p: [x * (1 - 0.37*u*u), 0.094 + 0.52*u, z * (1 - 0.37*u*u)],
        s: size * (1.51 + 3.89 * u), r: [0, 0, turn * u], c: [0.37, 0.31, 0.29],
        a: 0.78 * window(u, 0.19, 0.39), frame: 4 + i % 2};
    });
  }
}

// Floor pressure, airborne dust pockets and wind-torn entrainment wakes.
w.track(3, 'plane', 0, 3.64, 36, t => ({
  p: [0, 0.018, 0], s: 14, r: floorQuad, c: [0.004, 0.006, 0.008],
  a: smooth(0.02, 0.75, t) * smooth(3.64, 2.79, t) * 0.86,
}));
for (let i = 0; i < 151; i++) {
  const end = range(0.59, 2.93), start = max(0, end - range(0.61, 1.61));
  const a = range(0, tau), dist = range(3.21, 8.95), size = range(0.61, 2.38);
  const p = pull(start, end, dist, a, range(0.04, 1.1), range(0.64, 1.08), range(0.02, 0.41));
  const tint = mix([0.64, 0.32, 0.19], [0.16, 0.51, 0.72], smooth(-2, 2, cos(a) * dist));
  const cold = mul([0.27, 0.24, 0.21], range(0.46, 1.42));
  const turn = range(-1.97, 1.97), opacity = range(0.22, 0.64);
  if (i % 3) {
    w.track(3, 'sprite', start, end, 14, (t, u) => ({
      p: p(t), s: size * (0.38 + 1.18 * sin(PI * u)), frame: 4 + i % 2,
      r: [0, 0, a + u * turn], c: mix(cold, tint, 0.69 * u * u), a: opacity * window(u, 0.25, 0.62),
    }));
  } else {
    w.track(3, 'beam', start, end, 14, (t, u) => ({
      p: p(t - 0.23), q: p(t), frame: 8, c: mix(cold, tint, u * u),
      a: window(u, 0.18, 0.84) * 0.72, s: [size, size * 0.47, 1],
    }));
  }
}

// Split a discharge recursively in material coordinates. Every joint of
// a branch shares its parent's movement as the source rock accelerates.
function discharge(start, end, anchor, strength) {
  const tint = anchor(start)[0] > range(-0.48, 0.48) ? [1.61, 4.57, 7.4] : [6.12, 2.25, 0.56];
  const flash = u => window(u, 0.12, 0.49) * (1 - 0.62 * pulse(u - 0.36, 132));
  const clip = t => mix(anchor(t), center(t), smooth(2.71, 2.93, t) ** 2);
  const jitter = scale => mul([range(-1, 1), range(-1, 1), range(-1, 1)], scale);
  const main = [];
  function strike(begin, finish, levels, amplitude, width, branch) {
    const points = [begin];
    function split(a, b, n, k) {
      if (n === 0) { points.push(b); return; }
      const bias = range(0.32, 0.67), drift = jitter(k), tremor = jitter(k * 0.46), phase = range(0, tau);
      const middle = (t, u) => {
        const mid = mix(a(t, u), b(t, u), bias);
        const p = add(mid, add(drift, mul(tremor, sin(phase + 11*u))));
        p[1] = max(0.027, p[1]);
        return p;
      };
      split(a, middle, n-1, 0.58*k);
      split(middle, b, n-1, 0.58*k);
    }
    split(begin, finish, levels, amplitude);
    if (!branch) main.push(...points);
    for (let j = 1; j < points.length; j++) {
      const k = j / (points.length - 1);
      const scale = width * range(0.8, 1.15) * (branch ? 1 - 0.76*k : 0.62 + 0.38*k);
      const segments = branch ? 1 : 2;
      const phase = 89.27*start + j*19.49;
      for (let part = 0; part < segments; part++) {
        w.track(4, 'beam', start, end, 8, (t, u) => {
          const left = points[j-1](t, u), right = points[j](t, u);
          const bend = add(mix(left, right, 0.51), mul([sin(phase), cos(phase), sin(phase*3)], 0.064 + 0.028*sin(phase + 12*u)));
          const p = part === 0 ? left : bend, q = part === segments - 1 ? right : bend;
          return {p: mix(p, q, -0.055), q: mix(q, p, -0.055), s: scale, frame: 2,
            c: tint, a: flash(u) * (branch ? 0.46 : 1)};
        }, glow);
      }
    }
  }
  strike(clip, t => center(t), 4, 0.84, 0.262 * strength, false);
  for (const j of [3, 6, 9]) {
    const fork = jitter(range(0.52, 1.27));
    strike(main[j], (t, u) => add(main[j+2](t, u), fork), 2, 0.26, 0.14 * strength, true);
  }
  w.track(4, 'sprite', start, end, 8, (t, u) => ({
    p: clip(t), s: 1.32 * strength, c: tint, a: flash(u), frame: 3,
  }), glow);
  w.track(4, 'light', start, end, 8, (t, u) => ({
    p: add(clip(t), [0, 0.35, 0]), s: 1.72 * strength, c: tint, a: flash(u) * 0.67,
  }));
}
for (const [i, t] of [1.58, 1.61, 2.08, 2.29, 0.74, 1.16, 2.46, 2.53].entries()) {
  discharge(t, t + 0.26, pull(...heroes[i].slice(0, 6), -heroes[i][6]*0.27), 1.23);
}
for (const [i, t] of [0.21, 0.52, 0.89, 1.04, 1.33, 1.63, 1.84, 2.06, 2.23, 2.47, 2.59, 2.69, 2.73].entries()) {
  const a = range(0.21, 1.07), sign = i % 2 ? 1 : -1;
  const r = range(3.27, 5.79);
  const source = s => [sign * r * cos(a + s - t), 0.042, r * sin(a + s - t) - 1.58];
  discharge(t, min(2.91, t + 0.205), source, 0.95);
}

// Ionised fragments skim the warped spin plane while the innermost
// particles shear into bright streaks. Sample a short distance back along
// each orbit instead of aiming the beam at the geometric centre.
for (let i = 0; i < 394; i++) {
  const end = range(0.33, 2.94), start = max(0.028, end - range(0.37, 1.18));
  const a = range(0, tau), distance = range(3.32, 8.41);
  const height = range(-2.8, 3.26), sweep = range(0.58, 2.51);
  const width = range(0.03, 0.155), phase = range(0, tau), hot = chance(0.33);
  const tint = mul(chance(0.46) ? amber : ice, range(0.39, 1.54));
  const pos = t => {
    const u = clamp((t - start) / (end - start));
    const d = (1 - u ** 1.68) * (1 - 0.97 * crush(t));
    const angle = a - sweep * u * (0.41 + 0.59 * u * u);
    const h = d * (height + 0.17 * sin(phase + 7 * u));
    const p = orbit(t, radius(t) * 0.82 + d * distance, angle, h);
    p[1] = max(0.04, p[1]);
    return p;
  };
  // Suppress emissive specks inside the empty axial tunnel through the
  // vortex, while retaining actual overlapping fragments and trails.
  const heat = t => {
    const [x, y, z] = pos(t);
    const axis = hypot(x, y - center(t)[1] + 0.11*z);
    return smooth(0.42 * radius(t), 0.94 * radius(t), axis);
  };
  const lag = range(0.014, 0.068);
  w.track(5, 'beam', start, end, 14, (t, u) => ({
    p: pos(max(t - lag, start)), q: pos(t), frame: 1, s: [width*0.59, width*1.32, 1],
    a: window(u, 0.27, 0.86) * heat(t), c: tint,
  }), glow);
  if (hot) {
    w.track(5, 'sprite', start, end, 14, (t, u) => ({
      p: pos(t), s: width * 1.64, frame: 3, c: mul(tint, 1.67), a: window(u, 0.21, 0.82) * heat(t),
    }), glow);
  }
}

// A series of shrinking pressure fronts reads against the stationary floor.
for (let i = 0; i < 8; i++) {
  const end = 0.69 + i*0.315, start = max(0, end - 0.83);
  w.track(6, 'plane', start, end, 19, (t, u) => ({
    p: [0, 0.033, 0], s: 1.06 + 16.6 * (1 - u ** 1.86), r: [-PI/2, 0.45*i + u, 0],
    c: [0.16, 0.58, 0.93], a: 0.37 * window(u, 0.34, 0.78), frame: 9,
  }), glow);
}
for (const side of [-1, 1]) {
  w.track(7, 'light', 0, close, 64, t => ({
    p: [side * 1.65 * radius(t), 1.23 * radius(t), 0], s: 4.65 + 1.93 * radius(t),
    c: mul(side > 0 ? ice : amber, 1.36 + 0.31 * sin(t * 18 + side)),
    a: field(t) * smooth(0, 0.49, t) * smooth(close, 2.78, t),
  }));
}
for (const t0 of [0.24, 0.95, 1.65, 2.37, 2.7]) {
  w.track(7, 'flash', t0, t0 + 0.16, 5, (t, u) => ({
    c: [0.027, 0.051, 0.088], a: window(u, 0.2, 0.21),
  }));
}

// Snap shut. The last light hangs briefly in the vacuum before the dust
// settles. A dim, expanding echo opposes the strong inward movement.
const origin = center(close);
for (const [frame, scale, life, tint] of [
  [0, 5.1, 0.51, [2.4, 4.9, 6.4]], [3, 3.21, 0.68, [11, 10, 8]],
  [7, 17.4, 0.69, [3, 5, 8]], [11, 11.7, 0.32, [1.8, 3, 5]],
]) {
  w.track(6, 'sprite', 2.835, 2.835 + life, 25, (t, u) => {
    const k = scale * (0.47 + 0.53 * smooth(2.84, 2.96, t)) * (1 - 0.93 * u);
    return {p: origin, frame, s: [k, frame === 7 ? 0.076*k : k, 1],
      c: tint, a: smooth(2.835, close, t) * smooth(1, 0.18, u) ** 2};
  }, glow);
}
w.track(6, 'sprite', 2.917, 3.52, 24, (t, u) => ({
  p: origin, frame: 10, s: 0.23 + 13.9 * (1 - (1-u) ** 2),
  c: [0.37, 1.05, 1.47], a: (1-u) ** 3,
}), glow);
w.track(7, 'flash', 2.86, 3.14, 15, (t, u) => ({
  c: [0.27, 0.39, 0.46], a: window(u, 0.22, 0.23) ** 2,
}));
w.track(7, 'light', 2.83, 3.61, 25, (t, u) => ({
  p: origin, s: 10, c: [4, 8, 9], a: window(u, 0.14, 0.15) ** 4,
}));
for (let i = 0; i < 71; i++) {
  const a = range(0, tau), r = range(0.38, 4.35), drift = range(-0.82, -0.16);
  const height = range(0.13, 1.13), size = range(0.81, 2.12), spin = range(-1.2, 1.2);
  w.track(3, 'sprite', range(2.59, 2.97), range(3.38, 4), 10, (t, u) => {
    const d = r * (0.6 + 0.91*u);
    return {p: [d*cos(a + drift*u), height * sin(PI*u), d*sin(a + drift*u)], frame: 4 + i%2,
      s: size * (0.46 + 1.52*u), r: [0, 0, a + spin*u], a: 0.49 * window(u, 0.31, 0.48),
      c: mix([0.54, 0.64, 0.73], [0.23, 0.19, 0.16], smooth(2.98, 3.36, t))};
  });
}
for (let i = 0; i < 133; i++) {
  const a = range(0, tau), d = range(0.13, 3.45), y = range(-1.86, 2.96);
  const seed = range(0, tau), size = range(0.03, 0.16), tint = chance(0.5) ? amber : ice;
  w.track(5, 'sprite', range(2.87, 2.99), range(3.28, 4), 9, (t, u) => {
    const r = d * (1 - exp(-3.96*u));
    const x = a - 0.36 * u;
    return {p: add(origin, [r*cos(x), y*(1 - exp(-3.13*u)) - 1.84*u*u, r*sin(x)]),
      s: size * (1 - u*0.41), frame: 3, c: mul(tint, 2.27),
      a: window(u, 0.11, 0.46) * (0.72 + 0.25*sin(seed + 21*u))};
  }, glow);
}

// The last material to reach the horizon is stretched almost radially.
// Time the front ends together and let the tails catch up over 40–90 ms.
for (let i = 0; i < 127; i++) {
  const a = tau * (i + random()) / 127, tilt = range(-0.76, 0.76);
  const end = range(2.805, 2.927), start = end - range(0.15, 0.39);
  const width = range(0.039, 0.159), reach = range(4.1, 9.8);
  const tint = mul(cos(a) > 0 ? ice : amber, range(0.28, 1.27));
  const lag = range(0.17, 0.43);
  const path = (t, u) => {
    const b = a - 0.34 * u*u, d = radius(t) * 0.86 + reach * (1 - u**1.54);
    const p = add(center(t), [cos(b)*d, sin(b)*d, tilt*d]);
    p[1] = max(p[1], 0.05);
    return p;
  };
  w.track(6, 'beam', start, end, 8, (t, u) => ({
    p: path(t, max(0, u-lag)), q: path(t, u), c: tint, s: [0.16*width, width, 1],
    frame: 1, a: 0.79 * window(u, 0.55, 0.82),
  }), glow);
}
for (let i = 0; i < 2; i++) {
  w.track(6, 'sprite', 2.525 + 0.1*i, 2.894 + 0.022*i, 19, (t, u) => {
    const s = 2.9 * radius(t) + (8.2 - 3.5*i) * (1 - u*u);
    return {p: center(t), s: [s, s*(0.79 + 0.22*i), 1], r: [0, 0, 0.31 + 0.17*u],
      frame: 10, a: 0.28 * window(u, 0.53, 0.95), c: i ? [0.83, 1.4, 1.61] : [0.23, 0.59, 0.99]};
  }, glow);
}

// Residual grit is no longer supported. A few chips fall through the
// ground haze and skip once before sinking below the loose surface.
for (let i = 0; i < 26; i++) {
  const t0 = range(2.72, 2.88), a = range(0, tau), r = range(1.3, 4.45);
  const size = range(0.065, 0.21), h = range(0.42, 1.74);
  const impact = sqrt(2 * h / 9.81), rebound = 0.45 * impact;
  const t1 = min(4, t0 + impact + rebound + 0.14);
  const speed = range(-1.3, 0.43), spin = range(-8, 8);
  const p = t => {
    const dt = t - t0, d = r + speed * dt, bounce = dt - impact;
    const y = bounce < 0 ? h - 4.905 * dt * dt : max(0, 4.905 * bounce * (rebound - bounce));
    return [d*cos(a), y + size * (0.23 - smooth(impact+rebound, t1-t0, dt)), d*sin(a)];
  };
  w.track(2, 'mesh', t0, t1, 17, (t, u) => ({
    p: p(t), s: mul([1.3, 0.82, 0.71], size * max(0.01, smooth(0, 0.12, u))), c: [0.096, 0.09, 0.081],
    r: [spin*u, a, spin*u*0.62], fx: [3, origin[1], 0.29 + 2.61 * pulse(t-close, 110), i/26],
  }), {mesh: rocks[i % rocks.length]});
}
w.save();
