// Bake with node vfxlab/general/effects/lightning/bake.mjs from the repo root.
import { World } from '../../tools/world.mjs';
import { clamp, fbm, noise, filteredPng as png, rng, smooth } from '../../tools/texture.mjs';

const file = name => new URL(name, import.meta.url);
const tau = 2 * Math.PI;
const { cos, sin, exp, abs, hypot, sqrt, min, max, pow } = Math;
const sq = x => x * x;
const bell = x => exp(-sq(x));
const mix = (a, b, t) => a + t * (b - a);
const mul = (v, k) => v.map(x => x * k);
const plus = (v, d) => v.map((x, i) => x + d[i]);
const minus = (v, d) => v.map((x, i) => x - d[i]);
const lerp = (a, b, t) => a.map((x, i) => mix(x, b[i], t));
const unit = v => mul(v, 1 / max(0.0001, hypot(...v)));
const cross = ([x, y, z], [a, b, c]) => [y*c-z*b, z*a-x*c, x*b-y*a];
const range = (r, lo, hi) => mix(lo, hi, r());

// The atlas contains three banks of thunderheads, one dust puff, a corona,
// a contact flare, a pressure front, a glassy burn, rain, sparks, rock,
// spray, two sheet discharges, blowing mist and the tips of ground arcs.
const size = 512;
const field = () => new Float32Array(size * size);

// Construct a relief map of overlapping cloud lobes, then march the shadow
// rays toward the base of the cloud where the lightning will illuminate it.
function billow(seed, round) {
  const r = rng(seed), front = field(), alpha = field(), light = field();
  const lobes = [[0, 0, 0.51]];
  for (let i = 0; i < 20; i++) {
    const theta = i * tau / 20;
    const d = range(r, 0.29, 0.51);
    const x = d * cos(theta), y = d * sin(theta);
    const radius = range(r, 0.22, 0.36);
    lobes.push([x, y, radius]);
    for (let j = 0; j < 5; j++) {
      const a = r() * tau;
      lobes.push([x + radius * 0.72 * cos(a), y + radius * 0.72 * sin(a), radius * range(r, 0.28, 0.51)]);
    }
  }
  for (let j = 0; j < size; j++) for (let i = 0; i < size; i++) {
    const k = j * size + i, u = (i + 0.5) / size, v = (j + 0.5) / size;
    const x = u * 2 - 1, y = v * 2 - 1;
    const a = fbm(u, v, 5, 6, seed + 2) - 0.5;
    const b = fbm(u, v, 5, 6, seed + 10) - 0.5;
    const f = fbm(u + b * 0.1, v - a * 0.13, 10, 6, seed + 19);
    const h = fbm(u + f * 0.08, v - a * 0.07, 23, 5, seed + 26);
    const px = x + 0.28 * b + 0.13 * (h - 0.5);
    const py = y + 0.31 * a + 0.14 * (f - 0.5);
    let d = -1;
    for (const [cx, cy, radius] of lobes) {
      const distance2 = sq(px - cx) + sq(py - cy);
      const reach = radius - d + 0.088;
      if (reach <= 0 || distance2 > reach * reach) continue;
      const distance = radius - sqrt(distance2);
      d = max(d, distance) + 0.022 * sq(max(0, 1 - abs(distance - d) / 0.088));
    }
    d += (f - 0.5) * 0.29 + (h - 0.5) * 0.15;
    const edge = 1 - smooth(0.8, 0.98, hypot(x, y));
    alpha[k] = edge * smooth(-0.085, round ? 0.32 : 0.12, d);
    front[k] = max(0, sqrt(max(0, d)) + f * 0.27 + h * 0.23 + 0.24 * b) * alpha[k];
  }
  for (let j = 0; j < size; j++) for (let i = 0; i < size; i++) {
    const k = j * size + i;
    let shadow = 0;
    for (let s = 2; s < size * 0.55 && j + s < size; s = Math.ceil(s * 1.37)) {
      const x = i + Math.round(s * (round ? -0.8 : 0.42));
      if (x < 0 || x >= size) break;
      const dz = front[k] - front[(j + s) * size + x];
      shadow += clamp(0.55 - dz * size / (s * 2.9)) * 0.39;
    }
    const under = 0.16 + 0.84 * smooth(0.12, 0.83, j / size);
    const scatter = 0.15 + 0.16 * (1 - alpha[k]) + 0.09 * front[k];
    light[k] = clamp(scatter + 0.88 * exp(-shadow) * (round ? 0.9 : under));
  }
  return { alpha, light };
}

// Use tapered, recursively stepped paths for both the sheet lightning in
// the atlas and the channels in 3-D. End points stay fixed on the parent.
function fracture(r, path, depth, displacement) {
  for (let pass = 0; pass < depth; pass++) {
    const out = [path[0]];
    for (let i = 1; i < path.length; i++) {
      const a = path[i - 1], b = path[i], d = minus(b, a);
      const h = range(r, -displacement, displacement);
      const m = lerp(a, b, range(r, 0.33, 0.67));
      m[0] -= h * d[1];
      m[1] += h * d[0];
      if (m.length === 3) m[2] += 0.6 * h * hypot(...d);
      out.push(m, b);
    }
    path = out;
    displacement *= 0.91;
  }
  return path;
}

function filamentMap(seed, count, radial, width) {
  const r = rng(seed), mask = field();
  function line(path, radius, power) {
    for (let i = 1; i < path.length; i++) {
      const a = path[i - 1], b = path[i];
      const dx = b[0] - a[0], dy = b[1] - a[1], length2 = max(0.001, dx*dx + dy*dy);
      const margin = Math.ceil(radius * 4);
      for (let j = max(0, Math.floor(min(a[1], b[1])) - margin); j < min(size, max(a[1], b[1]) + margin); j++) {
        for (let k = max(0, Math.floor(min(a[0], b[0])) - margin); k < min(size, max(a[0], b[0]) + margin); k++) {
          const px = k + 0.5 - a[0], py = j + 0.5 - a[1];
          const u = clamp((px * dx + py * dy) / length2), w = 1 - (i - 1 + u) / (path.length - 1);
          const d = (sq(px - u * dx) + sq(py - u * dy)) / (0.3 + radius * radius * w);
          const q = j * size + k;
          mask[q] = max(mask[q], power * sqrt(w) * (exp(-d) + 0.18 * exp(-0.11 * d)));
        }
      }
    }
  }
  for (let i = 0; i < count; i++) {
    const theta = radial ? (i + 0.44 * r()) * tau / count : (i % 2 ? Math.PI : 0) + range(r, -0.63, 0.63);
    const len = range(r, 0.23, 0.48) * size;
    const path = fracture(r, [[256, 256], [256 + len * cos(theta), 256 + len * sin(theta)]], 6, 0.42);
    line(path, width, 1);
    for (let j = 6; j < path.length; j += 8 + Math.floor(r() * 13)) {
      const a = path[j], phi = theta + range(r, -1.46, 1.46), d = len * range(r, 0.11, 0.49);
      const twig = fracture(r, [a, [a[0] + d * cos(phi), a[1] + d * sin(phi)]], 4, 0.39);
      line(twig, width * 0.6, 0.74);
    }
  }
  return mask;
}

function bakeArt() {
  const clouds = [31, 111, 98, 507].map((seed, i) => billow(seed, i === 3));
  const cracks = filamentMap(751, 21, true, 4.5);
  const sheets = [filamentMap(498, 6, false, 2.2), filamentMap(761, 8, false, 2.6)];
  const arcs = filamentMap(14, 14, true, 2.4);
  png(file('sprite.png'), 4 * size, 4 * size, (_, __, i, j) => {
    const tile = Math.floor(i / size) + 4 * Math.floor(j / size);
    const u = (i % size + 0.5) / size, v = (j % size + 0.5) / size;
    const k = (j % size) * size + (i % size);
    const x = 2*u - 1, y = 2*v - 1, d = hypot(x, y), theta = Math.atan2(y, x);
    const edge = 1 - smooth(0.93, 0.99, max(abs(x), abs(y)));
    if (tile < 4) {
      const l = clouds[tile].light[k];
      return [l * 0.93, l * 0.97, l, clouds[tile].alpha[k] * edge];
    }
    let a = 0;
    if (tile === 4) a = 0.75 * bell(d / 0.28) + 0.25 * bell(d / 0.54);
    if (tile === 5) {
      const streak = bell(y / 0.018) * bell(x / 0.55) + 0.2 * bell(y / 0.08) * bell(x / 0.64);
      const diffraction = pow(abs(cos(6 * theta + 0.5)), 28) * bell(d / 0.34);
      a = streak + 0.64 * diffraction + 0.8 * bell(d / 0.24) + bell(d / 0.11);
    }
    if (tile === 6) {
      const f = fbm(u, v, 15, 6, 135);
      const rad = d - 0.78 - 0.12 * (f - 0.5);
      a = (0.52 * bell(rad / 0.034) + 0.27 * bell((rad + 0.065) / 0.077) + 0.52 * bell(rad / 0.009))
        * smooth(0.18, 0.74, f) * (0.57 + 0.43 * noise(theta / tau, d * 0.12, 43));
    }
    if (tile === 7) {
      const mist = fbm(u, v, 27, 5, 85);
      a = (0.45 + mist) * (0.77 * bell(d * 2.8) + 0.95 * cracks[k]);
    }
    if (tile === 8) a = (0.18 + 0.72 * u) * bell(y / 0.34) * smooth(0, 0.48, u) * (1 - smooth(0.82, 0.99, u));
    if (tile === 9) a = 0.29 * bell(d / 0.57) + bell(d / 0.25);
    if (tile === 10) {
      const f = fbm(u, v, 3, 5, 338);
      const cut = max(0.66*x + 0.67*y, -0.78*x - 0.43*y, -y + 0.17*x, y - 0.26*x, x - 0.32*y);
      const l = (0.45 + f) * (0.26 + 0.59 * smooth(-0.33, -0.29, -x*0.37 - y + 0.2*f));
      return [l, l, l, edge * (1 - smooth(0.44, 0.47, cut + 0.23 * (f - 0.5)))];
    }
    if (tile === 11) {
      const angle = Math.atan2(x, 0.94 - y);
      const f = fbm(0.5 + angle / tau, v * 0.07, 81, 4, 24);
      const grit = fbm(u, v, 40, 4, 27);
      a = smooth(0.41, 0.84, f) * smooth(0.19, 0.84, grit) * bell(angle / 0.47) * smooth(-1, 0.81, y);
    }
    if (tile === 12 || tile === 13) a = sheets[tile - 12][k];
    if (tile === 14) {
      const f = fbm(u, v + u * 0.26, 4, 6, 99);
      a = smooth(0.24, 0.79, f) * (1 - smooth(0.17, 0.96, d));
    }
    if (tile === 15) a = arcs[k];
    return [1, 1, 1, a * edge];
  });

  // A repeating emission profile across U, with self-similar side streamers
  // and a separate turbulence channel for distortion along the discharge.
  png(file('surface.png'), size, size, (u, v) => {
    const rough = fbm(u, v, 7, 6, 202);
    const waves = fbm(0.12, v, 8, 5, 121);
    const x = (u - 0.5) * 2 + 0.07 * (waves - 0.5) + 0.035 * (rough - 0.5);
    const split = 0.31 * bell((x - 0.43 * (waves - 0.56)) / 0.041) * smooth(0.37, 0.72, rough);
    return [bell(x / 0.107), bell(x / 0.24) + split,
      bell(x / 0.53) * (0.65 + rough) * (1 - smooth(0.83, 1, abs(2*u - 1))), rough];
  });
}

if (!process.argv.includes('--motion-only')) bakeArt();

const w = new World(import.meta.url, {
  title: 'Lightning Strike',
  description: 'A stepped leader connects with the earth. Return strokes split the sky and throw out veils of hot grit.',
  channels: 'R hot core / G ionized sheath / B corona / A turbulence',
  accent: [0.51, 0.79, 1], atlas: [4, 4],
  layers: ['Thunderheads', 'Wind and rain', 'Lightning', 'Forks', 'Ground arcs', 'Impact', 'Dust and sparks', 'Light'],
  curve: [[0, 1], [4, 1]],
});
const add = { add: true };
const strikes = [
  {
    seed: 440, power: 0.56, reach: 0.23, pulses: [[0.61, 1], [0.72, 0.76], [0.96, 0.53]],
    path: [[-5, 24, -14], [-6.1, 20, -14], [-9, 17, -13], [-8.3, 16.3, -12],
      [-11.9, 13.5, -14], [-10, 13.9, -13], [-12.2, 10.2, -13], [-11.5, 8.9, -13],
      [-12.7, 7, -12], [-12.2, 6.2, -10], [-13, 6.6, -10], [-10.8, 3.2, -11], [-11, 0, -10]],
    forks: [[2, -19, 9, -12], [4, -6.2, 4, -10], [7, -16, 1, -11], [8, -9.3, 2.4, -14]],
  },
  {
    seed: 8891, power: 1, reach: 0.31, pulses: [[1.49, 0.8], [1.66, 1.15], [1.93, 0.7]],
    path: [[-6.6, 23, -3], [-5.5, 20.3, -1], [-5.7, 18.9, 0], [-3.2, 16.4, 0.6],
      [-3.7, 15.8, 0.3], [0.3, 13, -1.2], [-0.9, 13.1, -1.6], [-1.5, 11.4, -1.1],
      [-2.8, 10.3, -0.2], [1.3, 8.5, -0.42], [1, 7.6, -0.35], [2.4, 6.7, 0.4],
      [1.67, 6.45, 0.52], [1.2, 4.3, -0.35], [2.35, 2.8, 0.13], [2, 0, 0]],
    forks: [[1, 7.6, 18.1, -5], [2, -17, 10.2, -5], [3, 10.7, 7.4, -4], [4, -9.6, 6.3, -1],
      [5, 15.2, 4.7, -5], [7, 7.7, 0, -3], [8, -13.7, 3, -6], [9, -3.6, 1.3, 0],
      [11, 5.2, 1.5, 2], [13, -1.8, 0.35, 1]],
  },
  {
    seed: 9924, power: 0.81, reach: 0.27, pulses: [[2.56, 0.87], [2.7, 1], [3.03, 0.68]],
    path: [[11, 23, -6], [9.3, 21, -5], [10.3, 19.4, -5], [7.4, 18, -6],
      [6.5, 16.1, -5], [2.7, 13.9, -5], [3.2, 13, -4], [6.8, 11.2, -3],
      [5.3, 11.3, -3], [6, 8.4, -3], [8.6, 7, -4], [9, 5.2, -3], [8, 4, -3], [8.2, 0, -3]],
    forks: [[2, -4, 14, -7], [3, 17, 7, -8], [5, -8.5, 7, -4], [6, -0.8, 0, -7],
      [8, 1.6, 1.1, -3], [10, 16, 3, -3], [11, 5.5, 1.3, -1]],
  },
];

function pulse(t, [when, energy], rise = 0.02, decay = 0.093) {
  return energy * smooth(when - rise, when + 0.01, t) * exp(-max(0, t - when - 0.024) / decay);
}
for (const s of strikes) {
  s.hit = s.pulses[0][0];
  s.start = s.hit - s.reach;
  s.end = s.pulses.at(-1)[0] + 0.43;
  s.ground = s.path.at(-1);
  s.energy = (t, fall) => s.power * s.pulses.reduce((a, p) => a + pulse(t, p, 0.013, fall), 0);
}

// Stable camera, with a small damped recoil on each physical impact.
w.camera(t => {
  const pan = sin(t * tau / 4), approach = sq(sin(t * tau / 8));
  const kick = strikes.reduce((k, s) => {
    const age = max(0, t - s.hit);
    return k + s.power * 0.17 * sin(age * 47) * exp(-age * 10);
  }, 0);
  return {
    eye: [-2.7 * pan, 3.86 - 0.49 * approach, 33.4 - 2.6 * approach],
    aim: [-1.6 * pan, 9.65 - 0.77 * approach + kick, 0],
    fov: 46.3 - approach, roll: kick * 0.014,
  };
});

// Crossed strips stay visible from the side while sharing the full path.
// Each strip has continuous joints, including the tight reverse bends.
function channels() {
  const vertices = [], uv = [], triangles = [];
  const round = x => Math.round(x * 100000) / 100000;
  function path(points, radius, taper, begin, end) {
    const up = [0, -0.18, 1];
    for (let side = 0; side < 2; side++) {
      let last = null;
      for (let i = 0; i < points.length; i++) {
        const u = i / (points.length - 1);
        const axis = unit(minus(points[min(points.length-1, i+1)], points[max(i-1, 0)]));
        const frame = unit(cross(axis, up));
        let dir = side ? unit(cross(axis, frame)) : frame;
        if (last && hypot(...plus(dir, last)) < 1.4) dir = mul(dir, -1);
        last = dir;
        const width = radius * pow(1 - u * taper, 0.59) * (1 + 0.088 * sin(i * 1.13 + points[i][0]));
        const j = vertices.length;
        for (let k = 0; k <= 1; k++) {
          vertices.push(plus(points[i], mul(dir, width * (2*k-1))).map(round));
          uv.push([k, round(mix(begin, end, u))]);
        }
        if (i) triangles.push([j-2, j-1, j], [j, j-1, j+1]);
      }
    }
  }
  return { path, mesh: () => w.mesh(vertices, triangles, uv) };
}

function buildBolt(s) {
  const r = rng(s.seed);
  const bolt = channels(), forks = channels(), twigs = channels(), ground = channels();
  const main = fracture(r, s.path, 3, 0.23);
  const scale = 0.68 + 0.32 * s.power;
  bolt.path(main, 0.54 * scale, 0.12, 0, 1);
  for (const [i, x, y, z] of s.forks) {
    const head = s.path[i], tail = [x, y, z];
    const begin = i / (s.path.length-1), length = hypot(...minus(tail, head));
    const end = min(1, begin + length / 24);
    const width = (y === 0 ? 0.34 : range(r, 0.18, 0.28)) * scale;
    const points = fracture(r, [head, tail], length > 7 ? 5 : 4, 0.37);
    forks.path(points, width, y === 0 ? 0.58 : 0.972, begin, end);
    for (let j = 3; j < points.length - 3; j += 4 + Math.floor(r() * 5)) {
      const a = points[j], start = mix(begin, end, j / (points.length - 1));
      const d = length * range(r, 0.23, 0.56);
      const theta = Math.atan2(y - head[1], x - head[0]) + (r() < 0.48 ? -1 : 1) * range(r, 0.45, 1.13);
      const b = plus(a, [cos(theta)*d, sin(theta)*d, range(r, -1.4, 1.4)]);
      b[1] = max(0.1, b[1]);
      const path = fracture(r, [a, b], 4, 0.39);
      twigs.path(path, width * 0.55, 0.98, start, min(1, start + d / 21));
      if (d > 2.6) {
        const c = path[6], angle = theta + range(r, -1.33, 1.33);
        const tip = plus(c, [cos(angle)*d*0.51, sin(angle)*d*0.51, range(r, -0.4, 0.4)]);
        twigs.path(fracture(r, [c, tip], 3, 0.32), width * 0.3, 0.98, start + 0.06, min(1, start + 0.16));
      }
    }
  }
  // Occasional interrupted side streamers zigzag along the main channel.
  for (let j = 2; j < main.length - 6; j += 2 + Math.floor(r() * 6)) {
    const a = main[j], start = j / (main.length - 1), d = range(r, 1.12, 4.17);
    const theta = range(r, -Math.PI, 0.15);
    const b = plus(a, [d * cos(theta), d * sin(theta), range(r, -0.7, 0.7)]);
    b[1] = max(0.17, b[1]);
    const bend = lerp(a, b, 0.53);
    bend[1] += range(r, -0.55, 0.62);
    const road = fracture(r, [a, bend, r() > 0.26 ? b : main[j+6]], 3, 0.3);
    twigs.path(road, range(r, 0.092, 0.17), 0.96, start, min(1, start + d / 24));
  }
  // Short airborne arcs hit the ground in a second, wider footprint.
  for (let j = 0; j < 13; j++) {
    const theta = tau * (j + 0.6 * r()) / 13, d = scale * range(r, 3.1, 8.1);
    const arc = fracture(r, [[0, 0.28], [0.51*d, range(r, 0.61, 1.97)], [d, 0.04]], 4, 0.39)
      .map(([x, y]) => plus(s.ground, [x*cos(theta), max(0.05, y), x*sin(theta)]));
    ground.path(arc, range(r, 0.106, 0.2), 0.94, 0, 1);
  }
  for (const [channel, layer, color, fall, profile] of [
    [bolt, 2, [10.7, 12.6, 15.6], 0.098, 1],
    [forks, 3, [3.53, 5.41, 10.33], 0.076, 0.8],
    [twigs, 3, [0.86, 1.6, 4.13], 0.058, 0.6],
    [ground, 4, [4.28, 7.43, 12.2], 0.052, 0.74],
  ]) {
    const atGround = layer === 4, begin = atGround ? s.hit - 0.013 : s.start;
    w.track(layer, 'mesh', begin, s.end, 84, t => {
      const lead = smooth(s.start, s.hit, t) * 1.028 - 0.021 + 0.06*smooth(s.hit, s.hit + 0.025, t);
      const last = s.pulses.filter(([time]) => t >= time - 0.013).at(-1);
      const age = last ? t - last[0] : -1;
      const advance = atGround ? min(1.1, age * 13) : lead;
      const leader = (atGround ? 0 : 0.128) * (1 - smooth(s.hit, s.hit + 0.035, t));
      const energy = s.energy(t, fall) + s.power * leader;
      const c = mul(color, energy * (1 - smooth(s.end - 0.15, s.end, t)));
      return { c, fx: [advance, atGround ? -1 : max(-1, 1 - age*19), profile, 0] };
    }, { mesh: channel.mesh(), add: true });
  }
}
for (const strike of strikes) buildBolt(strike);

const sheets = [
  [0.23, -8, 19.6, -7, 0.64], [0.44, -12, 20.6, -8, 0.47],
  [1.24, -5, 20.5, -3, 0.56], [1.69, -3, 20.1, -3, 0.52],
  [2.31, 6, 20.3, -5, 0.48], [2.74, 9, 19.4, -5, 0.33],
  [3.52, 13, 20.1, -7, 0.62],
];

// The storm deck has depth. Back banks remain pale in the rain curtain
// while nearer scud rolls above the intersections of the brighter forks.
function atmosphere() {
  const r = rng(512311);
  for (const [count, z, y, width, height, tint] of [
    [8, -28, 28.6, 39, 23, [0.21, 0.27, 0.4]],
    [8, -14, 22.8, 30, 17.8, [0.12, 0.17, 0.27]],
    [7, -6.8, 23.9, 22, 15, [0.063, 0.09, 0.17]],
    [9, -1.4, 18.7, 14.4, 5.9, [0.099, 0.15, 0.24]],
  ]) {
    for (let i = 0; i < count; i++) {
      const x = (i + 0.5 - count / 2) * width * 0.46 + range(r, -1, 1);
      const h = y + range(r, -1.6, 1.5);
      const depth = z - i * width * 0.028 + (h-y) * 0.18;
      const frame = (i + Math.floor(height)) % 3;
      const theta = range(r, -0.22, 0.23), phase = r() * tau;
      const sx = width * range(r, 0.92, 1.29), sy = height * range(r, 0.89, 1.25);
      const opacity = height < 8 ? 0.61 : 0.985;
      w.track(0, 'sprite', 0, 4, 128, t => {
        const sway = (t * tau / 4) + phase;
        const p = [x + 0.84 * sin(sway), h + 0.24 * cos(sway), depth];
        const radiance = strikes.reduce((sum, s) => {
          const dx = x - s.path[0][0];
          return sum + bell(dx / (7.4 + width*0.13)) * s.energy(t + 0.012, 0.135);
        }, 0);
        const charge = sheets.reduce((sum, [when, cx, , , power]) =>
          sum + bell((x-cx) / 7.7) * pulse(t, [when, power], 0.12, 0.104), 0);
        const flash = (0.67 * radiance + 1.4 * charge) * (0.41 + 0.59 * smooth(-27, -2, depth));
        return { p, s: [sx * (1 + 0.046 * sin(sway)), sy, 1], r: [0, 0, theta + 0.081 * cos(sway)],
          frame, a: opacity, c: plus(tint, mul([0.41, 0.7, 1.46], flash)) };
      });
    }
  }
  for (const [i, [time, x, y, z, energy]] of sheets.entries()) {
    const start = time - 0.15, end = time + 0.36;
    const size = range(r, 16.1, 23.8), angle = range(r, -0.26, 0.19);
    for (const frame of [4, 12 + (i % 2)]) {
      const glow = frame === 4;
      w.track(0, 'sprite', start, end, 27, (t, u) => ({
        p: [x, y, z], frame, s: [size, size * (glow ? 0.65 : 0.46), 1],
        r: [0, 0, angle], c: glow ? [0.22, 0.46, 1.4] : [2.78, 4.39, 7.6],
        a: pulse(t, [time, energy], glow ? 0.13 : 0.04, glow ? 0.1 : 0.052) * (1 - smooth(0.73, 1, u)),
      }), add);
    }
  }
  // Distant precipitation forms long, feathered veils instead of bright
  // lines. Only close drops resolve as individual motion-blurred streaks.
  for (let i = 0; i < 28; i++) {
    const x = range(r, -36, 36), depth = range(r, -31, -18);
    const width = range(r, 7.4, 21.3), opacity = range(r, 0.34, 0.69);
    const height = range(r, 25.9, 36.8), y = range(r, 6.8, 13.7);
    const angle = range(r, 0.17, 0.27);
    w.track(1, 'sprite', 0, 4, 12, t => ({
      frame: 14, p: [x + 1.2 * sin(t * tau / 4), y + 0.4 * cos(t * tau / 4), depth],
      r: [0, 0, angle], c: [0.054, 0.085, 0.16], a: opacity, s: [width, height, 1],
    }));
  }
  for (let i = 0; i < 1040; i++) {
    const z = range(r, -13, 17), depth = 31 - z;
    const x = range(r, -0.89, 0.78) * depth, h = 4.8 + depth * 0.72;
    const speed = range(r, 20, 32), time = range(r, -1.58, 4);
    const from = max(0, time), end = min(4, time + h / speed);
    if (end - from < 0.01) continue;
    const slope = range(r, 0.14, 0.24), width = range(r, 0.036, 0.098);
    const len = range(r, 0.46, 1.47), power = range(r, 0.044, 0.22);
    w.track(1, 'beam', from, end, 4, (t, u) => {
      const y = h - speed * (t-time), p = [x + slope * (h-y), y, z];
      const f = strikes.reduce((sum, s) => sum + s.energy(t, 0.14) * bell((p[0] - s.ground[0]) / 11), 0);
      return { frame: 8, p, q: plus(p, [slope * len, -len, -0.06]), s: [width * 0.51, width, 1],
        c: [0.58, 0.8, 1.29], a: clamp(power * (0.57 + 1.42*f) * smooth(0, 0.23, u) * (1 - smooth(0.81, 1, u))) };
    }, add);
  }
}
atmosphere();

function illuminate(s) {
  const end = s.end + 0.12;
  for (const [radius, color, decay] of [[18, [0.21, 0.48, 1.38], 0.19], [5.6, [2.6, 4.1, 7.2], 0.113]]) {
    w.track(7, 'light', s.hit-0.04, end, 72, t => ({
      p: plus(s.ground, [0, 0.47, 0]), s: radius, c: mul(color, s.energy(t, decay)),
    }));
  }
  w.track(7, 'flash', s.hit-0.04, end, 65, t => ({
    c: mul([0.036, 0.066, 0.14], s.energy(t, 0.053)),
  }));
  for (const [, x, y, z] of s.forks) {
    if (y > 0) continue;
    w.track(7, 'light', s.hit-0.04, s.end, 57, t => ({
      p: [x, 0.23, z], s: 5.7, c: mul([0.73, 1.27, 3.3], s.energy(t, 0.11)),
    }));
    w.track(4, 'sprite', s.hit-0.04, s.end, 48, t => ({
      frame: 5, p: [x, 0.37, z], s: [6.1, 3, 1], c: mul([1.34, 2.52, 6.1], s.energy(t, 0.076)),
    }), add);
  }
  // Localized light spilling along the channel. Wider at the cloud base.
  for (let i = 1; i < s.path.length - 1; i += 2) {
    const p = s.path[i], atCloud = i < 3;
    w.track(2, 'sprite', s.start, s.end, 62, t => {
      const arrival = s.start + s.reach * i / (s.path.length-1);
      const precursor = 0.09 * smooth(arrival-0.015, arrival+0.068, t) * (1 - smooth(s.hit, s.hit+0.04, t));
      const energy = s.energy(t, 0.085) + precursor;
      return { p, frame: 4, s: atCloud ? [17, 9, 1] : [5.5, 6.5, 1],
        c: mul(atCloud ? [0.28, 0.53, 1.32] : [0.048, 0.17, 0.55], energy) };
    }, add);
  }
}

function contact(s) {
  const r = rng(s.seed + 100);
  const k = 0.58 + 0.42*s.power;
  const plane = [-Math.PI / 2, r() * tau, 0];
  const foot = y => plus(s.ground, [0, y, 0]);
  const stop = min(4, s.hit + 2.36);
  w.track(5, 'plane', s.hit, stop, 24, (t, u) => ({
    frame: 7, p: foot(0.016), r: plane, s: 11.8*k, c: [0.009, 0.013, 0.023],
    a: 0.89 * smooth(0, 0.06, u) * (1 - smooth(0.69, 1, u)),
  }));
  for (const [frame, width, height, y, color] of [
    [4, 8.5, 6.6, 0.65, [0.49, 1.39, 3.48]],
    [5, 16.7, 6.1, 0.54, [1.47, 2.16, 4.18]],
    [5, 6.9, 8.7, 0.4, [2.75, 3.13, 4.7]],
    [15, 9.8, 7.5, 0.38, [2.46, 4.1, 8.2]],
  ]) {
    w.track(5, 'sprite', s.hit-0.06, s.end, 81, t => {
      const e = s.energy(t, frame === 4 ? 0.164 : 0.087);
      const g = k*(0.76 + 0.24 * e);
      return { p: foot(y), s: [width*g, height*g, 1], frame, c: mul(color, e) };
    }, add);
  }
  w.track(4, 'plane', s.hit-0.02, s.end, 74, t => ({
    frame: 15, p: foot(0.038), r: plane, s: 19*k, c: mul([2, 3.55, 8], s.energy(t, 0.118)),
  }), add);
  w.track(5, 'plane', s.hit-0.02, s.end, 54, t => ({
    frame: 4, p: foot(0.029), r: [-Math.PI/2, 0, 0], s: [12*k, 17*k, 1],
    c: mul([0.18, 0.54, 1.49], s.energy(t, 0.145)),
  }), add);
  for (const [index, [time, power]] of s.pulses.entries()) {
    const rotation = [-Math.PI / 2, r()*tau, 0];
    w.track(5, 'plane', time, time + 0.56, 21, (t, u) => ({
      frame: 6, p: foot(0.057), r: rotation, s: k * (1.9 + 29*(1 - sq(1-u))),
      c: mul([0.49, 1.17, 2.9], power), a: smooth(0, 0.05, u) * pow(1 - u, 2.12),
    }), add);
    // Conical jets frame the blue point of contact and disappear before
    // the heavier material falls back into the disturbed ground.
    for (let i = 0; i < 8; i++) {
      const tilt = range(r, -1.16, 1.16), h = range(r, 2.4, 6.4)*k;
      const start = time + range(r, 0, 0.041), life = range(r, 0.18, 0.41);
      w.track(5, 'sprite', start, start+life, 8, (t, u) => {
        const size = h * (0.22 + 0.78 * (1-sq(1-u)));
        return { frame: 11, p: plus(s.ground, [-0.41*size*sin(tilt), 0.42*size*cos(tilt), 0.22]),
          s: [0.63*size, size, 1], r: [0, 0, tilt], c: mul([0.88, 1.83, 3.98], power),
          a: smooth(0, 0.11, u)*sq(1-u) };
      }, add);
    }
    // The hot points have fast drag. The darker fragments follow lower
    // ballistic arcs and tumble until they hit the surface.
    const count = Math.round(k * (index === 0 ? 151 : 85));
    for (let i = 0; i < count; i++) {
      const chip = i % 6 === 0, warm = r() < 0.43;
      const theta = i * 2.39996, speed = range(r, 4, 27) * k;
      const gravity = 9.81, vy = range(r, 1.65, 11.3)*k, drag = chip ? 0.61 : 2.4;
      const start = time + range(r, 0, 0.076);
      const life = min(range(r, 0.33, 1.11), 2*vy/gravity, 4-start);
      const width = chip ? range(r, 0.1, 0.39) : range(r, 0.071, 0.247);
      const spin = range(r, -13, 13), bright = range(r, 0.4, 1.4);
      const color = chip ? [0.05, 0.072, 0.1] : warm ? [8.1, 1.96, 0.2] : [1.26, 2.59, 5];
      const pos = dt => {
        const d = speed * (1-exp(-dt*drag)) / drag;
        return plus(s.ground, [d*cos(theta), 0.09 + vy*dt - 0.5*gravity*dt*dt, d*sin(theta)]);
      };
      w.track(6, chip ? 'sprite' : 'beam', start, start+life, 8, (t, u) => {
        const dt = t - start, p = pos(dt);
        const c = mul(color, bright*(chip ? 1 : 1.39-0.9*u));
        return { p, q: chip ? p : pos(max(0, dt - 0.035)), frame: chip ? 10 : 8,
          s: [width, chip ? width*0.61 : width*0.26, 1], r: [0, 0, spin*dt],
          c, a: smooth(0, 0.083, u) * (1-smooth(0.51, 1, u)) };
      }, { add: !chip });
      if (!chip && bright > 1.1) {
        w.track(6, 'sprite', start, start+life, 8, (t, u) => ({
          frame: 9, p: pos(t-start), s: width*1.24, c: mul(color, bright),
          a: smooth(0, 0.12, u) * (1 - smooth(0.46, 1, u)),
        }), add);
      }
    }
  }
  // Slower, backlit terrestrial dust. Some of it stays low in a shallow
  // expanding ring, some boils up as steam for the last part of the shot.
  for (let i = 0; i < 54; i++) {
    const steam = i % 3 === 0, angle = tau * i / 54 + range(r, -0.17, 0.17);
    const dist = k * (steam ? range(r, 0.6, 3.3) : range(r, 3.6, 10.2));
    const height = steam ? range(r, 1.8, 5.4) : range(r, 0.38, 1.42);
    const start = s.hit + r() * (steam ? 0.46 : 0.18);
    const end = min(4, start + (steam ? range(r, 1.23, 1.99) : range(r, 0.64, 1.23)));
    const radius = range(r, 1.4, 4.8), theta = r() * tau;
    w.track(6, 'sprite', start, end, 17, (t, u) => {
      const d = dist * (1 - pow(1-u, 3.3)), g = radius * (0.21 + 1.1*sqrt(u));
      const e = s.energy(t, 0.16) * (1 - smooth(1, 11, d));
      const c = plus(steam ? [0.27, 0.34, 0.45] : [0.1, 0.094, 0.13], mul([0.55, 1.03, 2.13], e));
      return { p: plus(s.ground, [d*cos(angle) + 1.2*u*u, 0.12 + u*height, d*sin(angle)]),
        frame: steam && i%2 ? 14 : 3, s: [g, g*(steam ? 1.18 : 0.66), 1],
        c, a: (steam ? 0.47 : 0.8) * smooth(0, 0.12, u) * (1 - smooth(0.18, 1, u)), r: [0, 0, theta + 1.12*u] };
    });
  }
}

for (const strike of strikes) {
  illuminate(strike);
  contact(strike);
}

w.save();
