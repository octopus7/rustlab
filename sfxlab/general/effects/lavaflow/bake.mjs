import { World } from '../../tools/world.mjs';
import { filteredPng as png, rng, noise, fbm, smooth, clamp } from '../../tools/texture.mjs';

const w = new World(import.meta.url, {
  title: 'Lava Flow',
  description: 'A vent feeds a sinuous river down a terraced basalt slope. Thick lobes creep onto the plain and buckle into cooling glass.',
  channels: 'R ropy folds / G heat / B fractured basalt / A fine cracks',
  accent: [1, 0.43, 0.09],
  atlas: [3, 2],
  layers: ['Ravine', 'Talus', 'Lava river', 'Lava toes', 'Rafts', 'Spatter', 'Vapour', 'Radiance'],
  curve: [[0, 1], [4, 1]],
});
const {sin, cos, exp, max, min, abs, sqrt, hypot, PI, floor} = Math;
const tau = 2 * PI, random = rng(0x64727a);
const range = (a, b) => a + random() * (b - a);
const packed = vs => vs.map(v => v.map(x => Math.round(x * 1e5) / 1e5));
const file = name => new URL(name, import.meta.url);

// Cooling pāhoehoe folds across the current. Sample several broken crests
// at once so the compression is irregular rather than a train of stripes.
const cells = Array.from({length: 361}, () => [range(0.08, 0.92), range(0.08, 0.92), random()]);
function shards(u, v) {
  const x = (u - floor(u)) * 19, y = (v - floor(v)) * 19;
  let f = 5, g = 5, chip = 0;
  for (let j = floor(y) - 1; j <= floor(y) + 1; ++j) {
    for (let i = floor(x) - 1; i <= floor(x) + 1; ++i) {
      const site = cells[((j + 19) % 19) * 19 + (i + 19) % 19];
      const d = (i + site[0] - x) ** 2 + (j + site[1] - y) ** 2;
      if (d < f) {
        g = f; f = d; chip = site[2];
      } else g = min(g, d);
    }
  }
  return [sqrt(g) - sqrt(f), chip];
}
png(file('surface.png'), 1024, 1024, (u, v) => {
  const a = fbm(u, v, 3, 5, 63) - 0.5, b = fbm(u, v, 5, 6, 39) - 0.5;
  const x = u + a * 0.078 + b * 0.034;
  const y = v + (fbm(u, v, 5, 6, 134) - 0.5) * 0.137 + a * 0.087;
  const current = fbm(x * 3, y, 4, 6, 78);
  const slag = fbm(x, y, 21, 5, 822);
  const pores = fbm(u, v, 109, 4, 984);
  const fold = (v + 0.107 * a + 0.042 * b + 0.019 * current + 0.011 * slag);
  const wrinkle = (k, offset) => (1 - abs(sin(PI * (fold * k + offset)))) ** 0.53;
  const ridges = 0.67 * wrinkle(15, 0.04) + 0.33 * wrinkle(43, 0.32 * b);
  const [gap, mineral] = shards(x + 0.009 * slag, y - 0.013 * slag);
  const cracks = (1 - smooth(0.006, 0.107, gap)) * (0.48 + 0.52 * smooth(0.22, 0.67, slag));
  const stone = 0.27 * mineral + 0.33 * slag + 0.4 * pores
    - 0.18 * cracks - 0.12 * smooth(0.66, 0.86, noise(x, y, 235, 824));
  return [
    1.33 * ridges - 0.056 + 0.21 * (slag - 0.5),
    0.5 + 1.66 * (current - 0.5) + 0.57 * (slag - 0.5) + 0.27 * (pores - 0.5),
    0.52 + 1.55 * (stone - 0.5),
    cracks,
  ];
});
png(file('sprite.png'), 768, 512, (u, v) => {
  const f = floor(3 * u) + 3 * floor(2 * v);
  const x = 2 * ((3 * u) % 1) - 1, y = 2 * ((2 * v) % 1) - 1;
  const d = hypot(x, y), gutter = 1 - smooth(0.77, 0.965, d);
  if (f < 3) {
    const age = f / 2;
    const curl = fbm(0.38 * x, 0.31 * y + 0.074 * age, 4, 6, 987) - 0.5;
    const billow = fbm(0.42 * x + 0.157 * curl, 0.33 * y + 0.09 * age, 6, 6, 873);
    const fine = fbm(0.37 * x - 0.13 * curl, 0.43 * y + 0.23 * billow, 14, 5, 7);
    const opacity = smooth(0.19 + age * 0.13, 0.75, billow + 0.43 * fine - 0.84 * d * d);
    const lit = 0.11 + 0.53 * fine + 0.4 * billow + 0.19 * y;
    return [lit, lit ** 1.3, lit ** 1.55, gutter * opacity * (0.1 + fine)];
  }
  if (f === 3) return [1, 1, 1, gutter * (0.69 * exp(-5 * d * d) + 0.31 * exp(-22 * d * d))];
  if (f === 4) {
    const core = 1 - smooth(0.086, 0.23, d + 0.029 * cos(17 * x + 2.3));
    return [1, 0.14 + 0.77 * core, 0.055 + 0.31 * core, gutter * (core + 0.49 * exp(-10 * d * d))];
  }
  const q = exp(-2.88 * x * x - 15.81 * y * y);
  return [1, 0.17 + 0.79 * q, 0.036 + 0.15 * q, gutter * q];
});

// s measures distance down the ridge. d is the cross-stream offset.
// Bed, rocks, drifting rafts, light sources and lava share these coordinates.
const bend = s => 0.52 * sin(1.55 * s + 0.13) + 0.158 * sin(2.81 * s) + 0.137 * cos(0.61 * s + 1);
const breadth = s => 0.776 + 0.116 * sin(2.19 * s + 1.75) + 0.063 * cos(4.4 * s)
  + 0.285 * smooth(4.98, 6.62, s);
const height = s => 0.009 + 1.84 * (1 - smooth(0.15, 6.6, s)) + 0.69 * (1 - smooth(0.48, 1.6, s))
  + 0.56 * (1 - smooth(3.4, 4.24, s)) + 0.39 * (1 - smooth(4.9, 5.65, s));
const arrival = s => 0.053 + 0.244 * s - 0.154 * smooth(0.9, 2, s) - 0.098 * smooth(3.3, 4.6, s)
  + 0.123 * max(0, s - 6.35) ** 1.65;
const rough = (s, d) => fbm(0.105 * s, d * 0.14, 6, 5, 491);
function bed(s, d) {
  const r = abs(d), w = breadth(s);
  const n = rough(s, d);
  const rim = smooth(0.82 * w, 1.47 * w, r) * (1 - smooth(5.36, 6.94, s));
  const crater = 1 - smooth(-0.91, -0.32, s);
  const ridge = rim * (0.17 + 0.48 * n + 0.27 * crater + 0.17 * cos(2.1 * s + d)) * (d > 0 ? 0.23 : 1);
  const cliff = smooth(0.9, 1.7, r) * (0.95 + 1.11 * n);
  const drop = 1 - smooth(d > 0 ? 0.65 : 1.21, 4.4 + 0.45 * sin(s + d), r + 0.48 * (n - 0.5));
  const tail = smooth(-3.98, -1.14, s + 0.27 * sin(d * 4));
  const slope = height(s) + 0.083 * (n - 0.5) + ridge + 0.39 * crater + cliff * (n - 0.39);
  const apron = smooth(5.89, 6.73, s);
  const low = (slope + 0.09) * drop * tail * (1 - apron) - 0.09 * (1 - apron) - 0.074 * apron;
  return max(-0.092, low + 0.071 * smooth(1.6, 2.6, r) * (n - 0.56));
}
function point(s, d, y) {
  const a = s - 4.19, b = d + bend(s);
  return [1.015 * a - 0.566 * b, y, 0.519 * a + 0.8 * b];
}
function onBed(s, d, rise = 0) {
  return point(s, d, max(bed(s, d), 0) + rise);
}
w.camera(t => {
  const lead = smooth(0, 2.86, t), turn = smooth(0, 4, t);
  return {
    eye: [-2.32 + 2.72 * turn, 7.62 - 0.97 * turn, 10.43 + 0.59 * lead],
    aim: [-0.89 + 0.85 * lead, 2.13 - 0.44 * lead, -0.09 + 0.26 * lead],
    fov: 37.9 + 1.15 * lead,
  };
});

// Densify the channel floor relative to the shoulders and avoid regular
// diagonals on the broken slopes. Winding faces up on both banks.
function grid(length, width, sample) {
  const v = [], uv = [], tri = [];
  for (let i = 0; i <= length; ++i) {
    for (let j = 0; j <= width; ++j) {
      const [p, st] = sample(i / length, 2 * j / width - 1);
      const c = v.length, b = c - width - 1;
      v.push(p); uv.push(st);
      if (i > 0 && j > 0) {
        if ((j + i) % 2) tri.push([b - 1, b, c - 1], [b, c, c - 1]);
        else tri.push([b - 1, b, c], [b - 1, c, c - 1]);
      }
    }
  }
  return w.mesh(packed(v), tri, packed(uv));
}
const hill = grid(111, 52, (u, v) => {
  const s = -4.12 + u * 11.07 + range(-0.031, 0.031);
  const d = 2.29 * v + 2.84 * v ** 3 + range(-0.029, 0.029);
  return [point(s, d, bed(s, d)), [s, d / breadth(s)]];
});
w.track(0, 'mesh', 0, 4, 1, () => ({}), {mesh: hill});

// The main channel splits where the gradient flattens. The shader exposes
// only the part flooded so far, and rolls the skin over the advancing nose.
const tongues = [
  {start: -0.48, end: 8.37, width: 1, side: 0, delay: 0, length: 164, slices: 31},
  {start: 5.56, end: 8.09, width: 0.463, side: -1.29, delay: 0.138, length: 47, slices: 15},
  {start: 5.74, end: 8.72, width: 0.41, side: 1.04, delay: 0.206, length: 51, slices: 15},
  {start: 6.12, end: 7.47, width: 0.36, side: -1.96, delay: 0.36, length: 27, slices: 12},
];
for (const tongue of tongues) {
  const {start, end, width, side, delay, length, slices} = tongue;
  const mesh = grid(length, slices, (u, v) => {
    const s = start + (end - start) * u;
    const toe = smooth(6.34, 8.59, s);
    const center = side * smooth(-0.35, 0.78, u);
    const fork = side === 0 ? 1 - 0.34 * toe : 1 + 0.11 * sin(s * 7.3 + side * 2);
    const round = sqrt(1 - smooth(end - 0.59, end + 0.045, s) ** 2);
    const d = center + v * breadth(s) * width * fork * round;
    const floorY = max(0, bed(s, d));
    return [point(s, d, floorY), [s, v]];
  });
  w.track(side === 0 ? 2 : 3, 'mesh', 0, 4, 1, () => ({
    fx: [side === 0 ? 2 : 3, start, end, delay],
  }), {mesh});
}

// Fractured columnar scoria and flat flakes. Split upper edges catch sky,
// while faces oriented toward the river receive orange bounce light.
function boulder(n, top, bevel) {
  const v = [[0, top + 0.12, 0]], uv = [[0, 1]], tri = [];
  const rim = Array.from({length: n}, (_, i) => {
    const a = tau * (i + range(-0.22, 0.22)) / n, d = range(0.75, 1.21);
    return [d * cos(a), d * sin(a), range(-0.23, 0.25)];
  });
  for (const [scale, h, sharp] of [[bevel, top, 0.48], [1, top * 0.52, 1], [0.935, -1.34, 1]]) {
    for (let i = 0; i < n; ++i) {
      const [x, z, chip] = rim[i];
      const y = h + chip;
      const k = v.length, l = k - i + (i + 1) % n;
      v.push([x * scale + h * 0.118, y, z * scale]);
      uv.push([sharp, y]);
      if (sharp < 1) tri.push([0, l, k]);
      else tri.push([k - n, l, k], [k - n, l - n, l]);
    }
  }
  return w.mesh(packed(v), tri, packed(uv));
}
const rocks = Array.from({length: 13}, () => boulder(floor(range(5, 9)), range(0.53, 1.3), range(0.57, 0.86)));
const pick = () => rocks[floor(random() * rocks.length)];
for (let i = 0; i < 116; ++i) {
  const bank = i % 2 ? 1 : -1;
  const s0 = range(-1.29, 7.12);
  const shoulder = i < 69 ? range(1.02, 1.77) : range(1.73, 3.86);
  const count = floor(range(1.91, 4.12));
  const scale = range(0.18, 0.61) * (1 - 0.51 * smooth(4.21, 6.96, s0));
  for (let j = 0; j < count; ++j) {
    const s = s0 + range(-0.29, 0.29);
    const d = (shoulder + range(-0.15, 0.23)) * bank * breadth(s);
    const size = scale * (j === 0 ? 1 : range(0.18, 0.73)) * (bank > 0 ? 0.74 : 0.96);
    const heightScale = size * range(0.56, 1.56) * (bank > 0 ? 0.57 : 0.91);
    const lean = range(-0.35, 0.35), yaw = range(0, tau);
    const variation = range(0.71, 1.21);
    const p = onBed(s, d, -0.112 * heightScale);
    const stretch = range(0.66, 1.44);
    w.track(1, 'mesh', 0, 4, 1, () => ({
      p, r: [lean, yaw, 0.21 * sin(yaw)],
      s: [size, heightScale, size * stretch],
      fx: [1, s, d / breadth(s), variation],
    }), {mesh: pick()});
  }
}

// Floating fragments pick up speed in each chute and accumulate towards
// the foot of the slope. Their pitch follows the bed gradient at each key.
for (let i = 0; i < 47; ++i) {
  const begin = range(0.02, 2.67);
  const offset = range(-0.84, 0.84);
  const speed = range(2.05, 3.93) * (1 - 0.22 * abs(offset));
  const size = range(0.073, 0.247);
  const thickness = size * range(0.28, 0.59), phase = range(0, tau);
  const stop = range(6.27, 7.98);
  const extent = range(0.61, 1.37);
  w.track(4, 'mesh', begin, 4, 75, t => {
    const age = t - begin;
    const freeze = smooth(2.36, 3.94, t);
    const drag = clamp((t - 2.29) / 1.37);
    const travel = max(0, age - 0.685 * drag * drag - max(0, t - 3.66));
    const s = min(stop, 0.02 + speed * travel + 0.36 * smooth(0, 0.48, age));
    const v = offset + 0.038 * sin(4 * t + phase);
    const d = v * breadth(s) * (1 - 0.34 * smooth(6.34, 8.59, s));
    const depth = (0.311 - 0.161 * v ** 2) * (1 - 0.39 * freeze) * (1 - 0.3 * smooth(6.41, 8.41, s));
    const rise = smooth(0, 0.14, age);
    const tilt = Math.atan2(height(s - 0.064) - height(s + 0.064), 0.128);
    const emerge = smooth(-0.04, 0.17, t - arrival(s) - 0.22 * v ** 2);
    const p = onBed(s, d, (depth + 0.037 * sin(7.6 * t + phase) + 0.16) * rise * emerge - 0.16);
    return {
      p, r: [0.11 * sin(t * 5 + phase), -0.48 + 0.24 * cos(phase + age * 2), -tilt],
      s: [size * extent, thickness, size],
      fx: [4, phase, freeze, s],
    };
  }, {mesh: pick()});
}

// Viscous spatter from the feed vent and from the two breaks in slope.
// Every droplet has a corresponding ballistic streak of hot material.
const add = {add: true};
const bead = (() => {
  const v = [], uv = [], tri = [];
  for (const [y, r] of [[-1,0.003],[-0.4,0.69],[0.18,1],[0.73,0.73],[1,0.003]]) {
    for (let j = 0; j < 6; ++j) {
      const a = tau * j / 6, k = v.length, l = k - j + (j + 1) % 6;
      v.push([r * cos(a), y, r * sin(a)]);
      uv.push([r, y]);
      if (k >= 6) tri.push([k - 6, k, l], [k - 6, l, l - 6]);
    }
  }
  return w.mesh(packed(v), tri, packed(uv));
})();
const blastSites = [[0.04, 0.05, 2.78, 0.97], [1.54, 0.59, 2.42, 0.42],
  [4.17, 1.04, 2.58, 0.57], [5.69, 1.53, 2.92, 0.37]];
for (const [s0, start, end, lift] of blastSites) {
  const count = s0 < 1 ? 47 : 19;
  for (let i = 0; i < count; ++i) {
    const s = s0 + range(-0.15, 0.15), d = range(-0.52, 0.52);
    const born = range(start, end), span = range(0.39, 0.92) * sqrt(lift);
    const h = 1.29 * span ** 2, stride = range(0.15, 0.85) * lift;
    const sx = s + stride, dx = d + range(-0.37, 0.37);
    const p = onBed(s, d, 0.19), q = onBed(sx, dx, 0.09);
    const a = range(0, tau), r = range(0.016, 0.069) * sqrt(lift);
    const path = u => [p[0] + (q[0] - p[0]) * u, p[1] + (q[1] - p[1]) * u + 4 * h * u * (1 - u), p[2] + (q[2] - p[2]) * u];
    w.track(5, 'mesh', born, born + span, 12, (t, u) => ({
      p: path(u), s: [r, r * (1 + 1.41 * abs(2 * u - 1)), r],
      r: [0.21 * sin(a + 5 * u), a + u, -0.18 - 2.77 * u],
      fx: [5, a, u, 0],
    }), {mesh: bead});
    w.track(5, 'beam', born, born + span, 12, (t, u) => ({
      p: path(u), q: path(max(0, u - 0.069)),
      s: [r * 3.93, r * 0.9, 1], c: [5.37, 1.11, 0.051], frame: 5,
      a: smooth(0, 0.14, u) * (1 - smooth(0.82, 1, u)),
    }), add);
  }
}

for (let i = 0; i < 406; ++i) {
  const s = range(-0.09, 7.54), v = range(-0.92, 0.92);
  const d = v * breadth(s), p = onBed(s, d, 0.193);
  const born = range(arrival(s) + 0.23 * v ** 2 + 0.072, 3.59);
  const span = range(0.57, 1.72), phase = range(0, tau);
  const r = range(0.037, 0.146), speed = range(0.44, 1.83), drift = range(0.32, 1.25);
  w.track(5, 'sprite', born, min(born + span, 4), 9, t => {
    const age = t - born, u = age / span;
    const k = smooth(0, 0.16, u) * (1 - smooth(0.61, 1, u));
    return {
      p: [p[0] + age * drift + 0.12 * sin(6 * age + phase),
        p[1] + age * speed * (1 - 0.33 * u),
        p[2] + 0.32 * sin(phase + age * 2.8)],
      r: [0, 0, phase + u * 3.6], s: [r, r * 1.48, 1], frame: 4,
      a: k * (0.73 + 0.26 * cos(phase + age * 11.5)) * (1 - 0.7 * smooth(2.68, 4, t)),
      c: [5.4, 1.54 - 1.12 * u, 0.057],
    };
  }, add);
}

// More vapour at the source than over the cooling toe. The plume leans
// downwind and catches progressively less reflected orange light with height.
for (let i = 0; i < 108; ++i) {
  const s = i < 34 ? range(-0.36, 0.31) : range(0.33, 7.21);
  const d = (i % 2 ? -1 : 1) * range(0.53, 1.24) * breadth(s);
  const born = range(max(0, arrival(s) + 0.061), 3.56);
  const span = range(1.12, 2.61), phase = range(0, tau);
  const size = range(0.87, 1.97), speed = range(0.72, 1.18);
  const drift = range(0.46, 1.52);
  const opacity = range(0.28, 0.58) * (d < 0 ? 1 : 0.56);
  const p = onBed(s, d, 0.14);
  w.track(6, 'sprite', born, min(4, born + span), 10, t => {
    const age = t - born, u = clamp(age / span);
    const fire = (1 - smooth(0, 0.44, u)) * (1 - 0.67 * smooth(2.53, 3.81, t));
    const grow = size * (0.51 + 1.08 * u);
    return {
      p: [p[0] + drift * u + 0.14 * sin(phase + 5.8 * u), p[1] + speed * age, p[2] + 0.33 * sin(u * 2.32 + phase)],
      s: [grow, grow * 1.25, 1], r: [0, 0, 0.62 * sin(phase) - u * 0.79],
      c: [0.079 + 1.13 * fire, 0.097 + 0.182 * fire, 0.143 + 0.013 * fire],
      a: opacity * smooth(0, 0.16, u) * (1 - smooth(0.48, 1, u)),
      frame: 2 * u,
    };
  });
}
for (let i = 0; i < 24; ++i) {
  const s = 8.21 * i / 24, d = range(-0.45, 0.45);
  const p = onBed(s, d, 0.28);
  w.track(7, 'sprite', 0, 4, 40, t => ({
    p, s: [2.24, 1.22, 1], frame: 3,
    c: [1.38, 0.202, 0.009],
    a: 0.18 * smooth(0.012, 0.21, t - arrival(s)) * (1 - 0.84 * smooth(2.61, 3.97, t))
      * (0.84 + 0.15 * sin(8 * t + s * 2.8)),
  }), add);
}
for (let i = 0; i < 8; ++i) {
  const s = 4.48 + i * 0.51;
  const p = onBed(s, 0, 0.15);
  w.track(7, 'light', 0, 4, 36, t => ({
    p, s: 1.94, c: [1.07, 0.108, 0.006],
    a: smooth(0.021, 0.28, t - arrival(s)) * (1 - 0.78 * smooth(2.63, 4, t))
      * (0.87 + 0.12 * sin(11 * t + 3.4 * s)),
  }));
}
// Low scree breaks up the junction between the sculpted ridge and the plain.
const scree = w.mesh([[0, 0.71, 0], [1.01,-0.31,0.06], [0.2,-0.19,0.91],
  [-0.7,-0.24,0.42], [-0.57,-0.32,-0.91], [0.63,-0.18,-0.59]],
  [[0,2,1],[0,3,2],[0,4,3],[0,5,4],[0,1,5]]);
for (let i = 0; i < 212; ++i) {
  const s = range(-1.8, 6.36), d = (i % 3 ? 1 : -1) * range(1.08, 4.16);
  const r = range(0.022, 0.189);
  const p = onBed(s, d, -0.065 * r), yaw = range(0, tau), variation = range(0.76, 1.46);
  w.track(1, 'mesh', 0, 4, 1, () => ({
    p, s: [r, r * variation, r * 0.85], r: [0.14, yaw, -0.23],
    fx: [1, s, d / breadth(s), variation],
  }), {mesh: scree});
}
w.save();
