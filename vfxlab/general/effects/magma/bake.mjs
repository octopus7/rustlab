import { World } from '../../tools/world.mjs';
import { filteredPng as png, rng, noise, fbm, smooth, clamp } from '../../tools/texture.mjs';

const w = new World(import.meta.url, {
  title: 'Magma Melt',
  description: 'Hairline fractures open into a boiling lake. Gas pockets heave and burst between drifting rafts of black basalt.',
  channels: 'R fracture depth / G convection / B basalt relief / A folded glass',
  accent: [1, 0.37, 0.08],
  atlas: [4, 2],
  layers: ['Melt front', 'Floating crust', 'Broken rim', 'Gas blisters', 'Spatter', 'Cinders', 'Fumes', 'Radiance'],
  curve: [[0, 1], [4, 1]],
});
const { sin, cos, exp, hypot, PI, sqrt, abs, floor, max, min } = Math;
const tau = 2 * PI;
const random = rng(0x1cef10);
const range = (a, b) => a + random() * (b - a);
const round = n => Math.round(1e5 * n) / 1e5;
const pack = vs => vs.map(v => v.map(round));
const file = name => new URL(name, import.meta.url);

// Periodic fractures warped at three scales. The distance to the actual
// bisector gives each hairline a consistent width even at triple junctions.
function fractures(count, seed) {
  const next = rng(seed);
  const cells = Array.from({length: count * count}, () => [0.08 + 0.84 * next(), 0.08 + 0.84 * next(), next()]);
  return (u, v) => {
    const x = (u - floor(u)) * count, y = (v - floor(v)) * count;
    let first = 20, second = 20, salt = 0, ax = 0, ay = 0, bx = 0, by = 0;
    for (let j = floor(y) - 1; j <= floor(y) + 1; ++j) {
      for (let i = floor(x) - 1; i <= floor(x) + 1; ++i) {
        const c = cells[((j + count) % count) * count + (i + count) % count];
        const dx = i + c[0] - x, dy = j + c[1] - y;
        const d = dx * dx + dy * dy;
        if (d < first) {
          second = first; bx = ax; by = ay;
          first = d; ax = dx; ay = dy; salt = c[2];
        } else if (d < second) {
          second = d; bx = dx; by = dy;
        }
      }
    }
    return [(second - first) / (0.001 + 2 * hypot(bx - ax, by - ay)), salt];
  };
}
const large = fractures(8, 98), small = fractures(31, 15);
png(file('surface.png'), 1024, 1024, (u, v) => {
  const dx = fbm(u, v, 3, 6, 781) - 0.5, dy = fbm(u, v, 4, 6, 52) - 0.5;
  const x = u + 0.108 * dx + 0.012 * (fbm(u, v, 26, 4, 32) - 0.5);
  const y = v + 0.123 * dy + 0.014 * (fbm(u, v, 31, 4, 72) - 0.5);
  const [d, slab] = large(x, y), [q, chip] = small(x, y);
  const grit = fbm(x, y, 90, 4, 45);
  const vesicles = smooth(0.69, 0.88, noise(x, y, 180, 55));
  const roll = fbm(x + 0.18 * dy, y - 0.21 * dx, 5, 6, 744);
  const thread = sin(tau * (10 * roll + 0.78 * fbm(u, v, 12, 5, 9) + 0.1 * grit));
  const cracks = 1 - smooth(0, 0.085, d);
  const crazing = (1 - smooth(0.005, 0.09, q)) * smooth(0.38, 0.65, roll);
  const relief = 0.12 * slab + 0.15 * chip + 0.39 * fbm(u, v, 16, 6, 333)
    + 0.39 * grit - 0.17 * cracks - 0.09 * crazing - 0.19 * vesicles;
  return [
    max(cracks, 0.77 * crazing),
    0.5 + (roll - 0.5) * 1.65 + 0.4 * (grit - 0.5) + 0.15 * (slab - 0.5),
    0.51 + (relief - 0.5) * 1.68,
    0.47 + 0.30 * thread + 0.19 * sin(2.0 * tau * (10 * roll + dy)) + 0.24 * (grit - 0.5),
  ];
});

// Four billows interpolate erosion as the vapour rises. The second row
// contains a hot flake, a streak, soft glare and a broken splash ring.
png(file('sprite.png'), 1024, 512, (u, v) => {
  const f = floor(4 * u) + 4 * floor(2 * v);
  const x = 2 * ((4 * u) % 1) - 1, y = 2 * ((2 * v) % 1) - 1;
  const d = hypot(x, y), gutter = 1 - smooth(0.81, 0.956, d);
  if (f < 4) {
    const h = f / 3;
    const sx = x + 0.24 * (fbm(x * 0.3, y * 0.3 + h * 0.08, 5, 6, 56) - 0.5);
    const sy = y + 0.4 * (fbm(x * 0.3, y * 0.3, 4, 6, 95) - 0.5);
    const n = fbm(0.46 * sx + 0.05 * h * y, 0.37 * sy + 0.08 * h, 5, 6, 935);
    const m = fbm(0.35 * sx + 0.31 * n, 0.42 * sy + h * 0.08, 11, 5, 347);
    const opacity = smooth(0.08 + 0.2 * h, 0.65, n + 0.54 * m - 0.91 * d * d);
    const light = 0.19 + 0.38 * m + 0.31 * n + 0.18 * y;
    return [light, light ** 1.6, light ** 2.1, gutter * opacity * smooth(0.1, 0.7, m)];
  }
  if (f === 4) {
    const core = 1 - smooth(0.09, 0.23, d + 0.04 * sin(11 * x - 3 * y));
    return [1, 0.12 + 0.71 * core, 0.04 + 0.44 * core, gutter * (core + 0.44 * exp(-9 * d * d))];
  }
  if (f === 5) {
    const line = exp(-11 * y * y - 4 * x * x);
    return [1, 0.18 + 0.76 * line, 0.12 * line, line * gutter];
  }
  if (f === 6) return [1, 1, 1, (0.66 * exp(-4 * d * d) + 0.34 * exp(-29 * d * d)) * gutter];
  const n = fbm(x * 0.4, y * 0.4, 10, 5, 711);
  const r = d + 0.19 * (n - 0.5);
  return [1, 0.68, 0.34, gutter * exp(-650 * (r - 0.65) ** 2) * smooth(0.32, 0.66, n)];
});

w.camera(t => {
  const orbit = 0.36 - 0.185 * t;
  const dolly = smooth(0, 3.8, t);
  const radius = 7.53 - 0.62 * dolly;
  return {
    eye: [radius * sin(orbit), 4.68 - 1.06 * dolly, radius * cos(orbit)],
    aim: [-0.18 + 0.055 * t, 0.08 + 0.14 * sin(PI * t / 4), 0.28],
    fov: 39.5 + 0.4 * t,
  };
});

// Radial coordinates are used just for the advancing front. The liquid is
// sampled in world space so waves can travel across these irregular contours.
function shore(a) {
  return 1.0 + 0.074 * cos(3 * a + 0.4) + 0.055 * sin(5 * a - 1.7)
    + 0.043 * cos(11 * a) + 0.026 * sin(21 * a) + 0.014 * sin(49 * a - 0.9);
}
function polar(a, f) {
  const r = f * shore(a);
  return [3.61 * cos(a) * r, 2.76 * sin(a) * r];
}
function distance(x, z) {
  return hypot(x / 3.61, z / 2.76) / shore(Math.atan2(z / 2.76, x / 3.61));
}
function arrival(x, z, f) {
  return 0.1 + 1.32 * f + 0.53 * (fbm(x * 0.12, z * 0.12, 5, 4, 412) - 0.5);
}
const positions = [[0, 0, 0]], flowUV = [[0, 0.08]], faces = [];
const rings = 54, segments = 160;
for (let j = 1; j <= rings; ++j) {
  for (let i = 0; i < segments; ++i) {
    const a = tau * i / segments;
    const f = (j + (j === rings ? 0 : range(-0.2, 0.2))) / rings;
    const [x, z] = polar(a, f);
    const k = positions.length, l = k - i + (i + 1) % segments;
    positions.push([x, 0, z]);
    flowUV.push([f, arrival(x, z, f)]);
    if (j === 1) faces.push([0, l, k]);
    else faces.push([k - segments, l, k], [k - segments, l - segments, l]);
  }
}
const lake = w.mesh(pack(positions), faces, pack(flowUV));
w.track(0, 'mesh', 0, 4, 1, () => ({}), {mesh: lake});

// Clip a cell against the bisectors of all neighbours, then split and
// splinter the edges. Each raft retains the silhouette of the original rock.
const sites = [];
for (let j = 0; j < 2900 && sites.length < 87; ++j) {
  const [x, z] = polar(tau * random(), 0.955 * sqrt(random()));
  const r = range(0.41, 0.76) * (1 - 0.32 * distance(x, z));
  if (sites.every(s => hypot(s.x - x, s.z - z) > 0.47 * (r + s.r))) sites.push({x, z, r});
}
function cell(s) {
  let poly = [[-0.71,-0.67], [0.71,-0.67], [0.71,0.67], [-0.71,0.67]];
  for (const other of sites) {
    if (other === s) continue;
    const dx = other.x - s.x, dz = other.z - s.z;
    const d = (dx * dx + dz * dz) * 0.5;
    const half = p => dx * p[0] + dz * p[1] - d;
    const clipped = [];
    for (let i = 0; i < poly.length; ++i) {
      const a = poly[i], b = poly[(i + 1) % poly.length];
      const h = half(a), k = half(b);
      if (h <= 0) clipped.push(a);
      if ((h < 0) !== (k < 0)) {
        clipped.push([a[0] + h * (b[0] - a[0]) / (h - k), a[1] + h * (b[1] - a[1]) / (h - k)]);
      }
    }
    poly = clipped;
  }
  const outline = [];
  for (let i = 0; i < poly.length; ++i) {
    const a = poly[i], b = poly[(i + 1) % poly.length];
    const n = Math.ceil(hypot(b[0] - a[0], b[1] - a[1]) / 0.14);
    for (let j = 0; j < n; ++j) {
      const f = j / n, scale = j === 0 ? range(0.9, 1.0) : range(0.79, 1.015);
      const x = scale * (a[0] + f * (b[0] - a[0]));
      const z = scale * (a[1] + f * (b[1] - a[1]));
      const rim = smooth(0.74, 0.93, distance(s.x, s.z));
      const clipped = min(1, (0.67 - 0.39 * rim) * scale / hypot(x, z));
      outline.push([x * clipped, z * clipped]);
    }
  }
  return outline;
}
function plate(outline, thickness) {
  const v = [[0, thickness, 0]], uv = [[0, 1]], tri = [];
  const N = outline.length;
  for (const [factor, y, edge] of [[0.74, 0.82, 0.65], [1.0, 0.39, 1], [0.91, -1.15, 1]]) {
    for (let i = 0; i < N; ++i) {
      const [x, z] = outline[i];
      const j = v.length, k = j - i + (i + 1) % N;
      const h = y + range(-0.22, 0.19);
      v.push([x * factor, h * thickness, z * factor]);
      uv.push([edge, h]);
      if (edge < 1) tri.push([0, k, j]);
      else tri.push([j - N, k, j], [j - N, k - N, k]);
    }
  }
  return w.mesh(pack(v), tri, pack(uv));
}
const vents = [
  [-0.71, -0.36, 0.56, 1.35, 2.11],
  [1.36, 0.17, 0.36, 1.89, 1.13],
  [0.3, 1.27, 0.25, 1.24, 0.75],
  [-1.98, 0.54, 0.28, 2.08, 1.12],
  [0.61, -1.24, 0.48, 2.52, 1.73],
  [-0.01, 0.05, 0.31, 0.72, 1.04],
  [1.84, -0.59, 0.33, 3.07, 1.1],
  [-0.83, 0.95, 0.37, 3.34, 1.33],
];
for (const s of sites) {
  const {x, z} = s, f = distance(x, z);
  const start = arrival(x, z, f), phi = range(0, tau);
  const ventGap = min(...vents.map(([cx, cz, size]) => hypot(cx - x, cz - z) - size));
  const cover = (range(0.65, 0.98) - f ** 3 * 0.037) * (0.37 + 0.63 * smooth(-0.13, 0.24, ventGap));
  const thickness = range(0.058, 0.159);
  const mesh = plate(cell(s), thickness);
  const rotation = range(-0.38, 0.38), wobble = range(0.055, 0.21);
  const drift = range(0.018, 0.077) * (1.3 - f);
  const variation = range(0.82, 1.26);
  w.track(1, 'mesh', 0, 4, 48, t => {
    const age = t - start;
    const lift = smooth(-0.28, 0.19, age), melt = smooth(-0.04, 0.7, age);
    const cool = smooth(2.84, 4.15, t);
    const scale = (1 - melt * (1 - cover) + 0.14 * cool) * (0.92 + 0.08 * lift);
    const cork = sin(5.6 * age + phi) * (0.5 + 0.5 * sin(t * 2.1 + phi));
    const dy = 0.154 + 0.043 * cork - 0.036 * cool - 0.166 * smooth(0.76, 0.96, f);
    const driftAngle = drift * max(age, 0) * (1 - 0.26 * cool);
    return {
      p: [x + z * driftAngle + 0.04 * melt * cos(phi + t),
        -thickness - 0.035 + lift * (thickness + dy),
        z - x * driftAngle + 0.05 * melt * sin(2.1 * t + phi)],
      r: [lift * wobble * cos(3 * t + phi), rotation * melt + driftAngle, lift * wobble * sin(t * 4.1 + phi)],
      s: [scale, scale, scale],
      fx: [1, phi, (1 - 0.54 * cool) * lift * (1 - 0.83 * smooth(0.68, 0.88, f)), variation],
    };
  }, {mesh});
}

// Crumbled banks are irregular groups with gaps, tallest on the far shore.
const rubble = Array.from({length: 7}, () => {
  const n = floor(range(5, 9));
  return plate(Array.from({length: n}, (_, i) => {
    const a = tau * i / n, r = range(0.63, 1.14);
    return [r * cos(a), r * sin(a)];
  }), range(0.56, 0.92));
});
for (let i = 0; i < 41; ++i) {
  const a = range(0, tau), size = range(0.093, 0.385) * (0.95 - 0.39 * sin(a));
  const count = floor(range(2, 6));
  for (let j = 0; j < count; ++j) {
    const [x, z] = polar(a + range(-0.116, 0.116), range(0.915, 1.082));
    const d = size * (j === 0 ? 1 : range(0.21, 0.73));
    const start = arrival(x, z, 0.92), phi = range(0, tau), h = range(0.71, 1.66);
    const mesh = rubble[floor(random() * rubble.length)];
    w.track(2, 'mesh', 0, 4, 24, t => {
      const lift = smooth(-0.44, 0.17, t - start);
      return {
        p: [x, d * (-1.26 * h + (1.26 * h + 0.11) * lift), z],
        s: [d, d * h, d * 0.75],
        r: [0.25 * cos(phi) * lift, phi, 0.38 * sin(phi) * lift],
        fx: [2, phi, lift * (1 - 0.68 * smooth(2.75, 4, t)), 1],
      };
    }, {mesh});
  }
}

// A surface of revolution for each stage of a rupturing bubble. The
// narrowing central column feeds separate droplets at its apex.
function lathe(profile, n, lobes = 0) {
  const v = [], uv = [], tri = [];
  for (const [radius, height] of profile) {
    for (let i = 0; i < n; ++i) {
      const a = tau * i / n;
      const k = v.length, l = k - i + (i + 1) % n;
      const r = radius * (1 + 0.058 * sin(a * 3 + height * 4) + 0.059 * sin(5 * a - height)
        + lobes * (0.38 * cos(3 * a + 0.48) + 0.19 * sin(7 * a + 2.11)));
      const y = height + lobes * max(0, height) ** 2 * (0.54 * sin(5 * a) + 0.43 * sin(9 * a + 1));
      v.push([r * cos(a), y, r * sin(a)]);
      uv.push([cos(a), sin(a)]);
      if (k >= n) tri.push([k - n, k, l], [k - n, l, l - n]);
    }
  }
  return w.mesh(pack(v), tri, pack(uv));
}
const bubble = lathe([[0.97,-0.49],[1,0.07],[0.92,0.39],[0.75,0.65],[0.48,0.87],[0.25,0.96],[0.001,1]], 18);
const crown = lathe([[1,-0.33],[0.88,0.12],[0.77,0.55],[0.67,0.84],[0.58,0.71],[0.48,0.44],[0.21,-0.31]], 43, 0.61);
const plume = lathe([[1,-0.2],[0.77,0.07],[0.51,0.25],[0.29,0.52],[0.22,0.73],[0.18,0.89],[0.13,0.96],[0.001,1]], 14);
const drop = lathe([[0.001,-1],[0.71,-0.48],[0.96,0.12],[0.78,0.67],[0.001,1]], 7);
const add = {add: true};
for (let i = 0; i < 40; ++i) {
  const [x, z] = polar(random() * tau, 0.81 * sqrt(random()));
  const size = range(0.075, 0.237);
  vents.push([x, z, size, range(arrival(x, z, distance(x, z)) + 0.27, 3.82), range(0.23, 0.66)]);
}
for (const [x, z, size, burst, height] of vents) {
  const largeBurst = size >= 0.25;
  const begin = max(0.03, burst - (0.18 + 0.63 * size));
  const phase = range(0, tau);
  w.track(3, 'mesh', begin, burst + 0.055, 14, (t, u) => {
    const swell = smooth(0, 0.87, u), pop = smooth(burst - 0.006, burst + 0.055, t);
    const r = size * (0.22 + 0.78 * sqrt(swell)) * (1 + 0.11 * pop);
    return {
      p: [x, 0.105 + 0.05 * swell - 0.13 * pop, z],
      r: [0.09 * sin(phase), phase + 0.36 * u, 0.085 * cos(phase)],
      s: [r, r * (0.29 + 0.61 * swell) * (1 - 0.97 * pop), r],
      fx: [3, phase, swell, 1],
    };
  }, {mesh: bubble});
  if (largeBurst) {
    w.track(3, 'mesh', burst, min(4, burst + 0.63), 19, (t, u) => {
      const r = size * (0.91 + 0.93 * u), launch = sin(PI * u ** 0.73);
      return {
        p: [x, 0.084 - 0.19 * u * u, z],
        s: [r, size * (0.04 + 0.39 * launch), r],
        r: [0, phase + 0.19 * u, 0],
        fx: [4, phase, 1 - u, 1],
      };
    }, {mesh: crown});
    w.track(3, 'mesh', burst, burst + 0.445, 15, (t, u) => {
      const r = size * (0.95 - 0.61 * u), launch = sin(PI * u ** 0.78);
      return {
        p: [x, 0.096 - 0.15 * u ** 3, z],
        s: [r, 0.025 + 0.33 * height * launch, r],
        r: [0.19 * sin(phase), 0, 0.31 * cos(phase)],
        fx: [4, phase, 1 - u, 1],
      };
    }, {mesh: plume});
    w.track(7, 'sprite', begin, burst + 0.57, 9, (t, u) => ({
      p: [x, 0.23 + size * sin(PI * u), z],
      s: size * (3.8 + 3.8 * u), frame: 6, c: [1.45, 0.19, 0.009],
      a: 0.14 * sin(PI * u) ** 2,
    }), add);
  }
  w.track(4, 'plane', burst, min(4, burst + 0.55), 9, (t, u) => ({
    p: [x, 0.197, z], s: size * (1.7 + 3.9 * u), r: [-PI / 2, phase, 0],
    frame: 7, a: 0.78 * (1 - u), c: [4.2, 0.83, 0.09],
  }), add);
  const count = largeBurst ? floor(33 * size) + 5 : 2;
  for (let i = 0; i < count; ++i) {
    const a = range(0, tau), offset = size * range(0.09, 0.91);
    const px = x + cos(a) * offset, pz = z + sin(a) * offset;
    const begin = burst + range(0.001, 0.074);
    const h = height * (i === 0 ? 1 : range(0.16, 0.87));
    const span = sqrt(8 * h / 10.8);
    const speed = (0.75 + size * 1.48) * range(0.32, 1.29);
    const vx = cos(a) * speed, vz = sin(a) * speed;
    const radius = size * (i === 0 ? 0.145 : range(0.036, 0.122));
    const position = age => [px + vx * age, 0.152 + 5.4 * age * (span - age), pz + vz * age];
    w.track(4, 'mesh', begin, min(begin + span + 0.028, 4), 14, t => {
      const age = t - begin, u = clamp(age / span);
      const vertical = 5.4 * (span - 2 * age), stretch = 1 + abs(vertical) * 0.26;
      return {
        p: position(age),
        s: [radius, radius * stretch, radius],
        r: [Math.atan2(speed, vertical), PI / 2 - a, 0],
        fx: [5, a, 1 - u, 1],
      };
    }, {mesh: drop});
    if (radius > 0.048) {
      w.track(7, 'sprite', begin, min(begin + span, 4), 10, t => ({
        p: position(t - begin), s: radius * 8, frame: 6,
        c: [1.6, 0.22, 0.012], a: 0.33 * clamp(1 - (t - begin) / span),
      }), add);
    }
  }
  for (let i = 0; i < (largeBurst ? 32 : 4); ++i) {
    const a = range(0, tau), speed = range(0.22, 2.6);
    const vx = cos(a) * speed, vz = sin(a) * speed, vy = range(1.8, 4.7) * sqrt(height);
    const begin = burst + range(0, 0.11), span = range(0.45, 1.15);
    const size = range(0.027, 0.096), exposure = range(0.013, 0.042);
    const path = t => [x + vx * t, 0.18 + vy * t - 2.81 * t * t, z + vz * t];
    w.track(5, 'beam', begin, min(4, begin + span), 10, (t, u) => ({
      p: path(t - begin), q: path(max(0, t - begin - exposure)),
      s: [size, 0.32 * size, 1], frame: 5, c: [6.9, 1.72 * (1 - u), 0.054],
      a: smooth(0, 0.12, u) * (1 - smooth(0.62, 1, u)),
    }), add);
  }
}
for (let i = 0; i < 320; ++i) {
  const a = tau * random(), f = range(0.18, 0.97);
  const [x, z] = polar(a, f);
  const begin = range(arrival(x, z, f) + 0.04, 3.86);
  const span = range(0.57, 1.73), size = range(0.035, 0.153);
  const speed = range(0.58, 2.63), phase = range(0, tau);
  w.track(5, 'sprite', begin, min(begin + span, 4), 10, t => {
    const age = t - begin, u = age / span;
    return {
      p: [x + 0.35 * age + 0.16 * sin(phase + age * 5), 0.127 + age * speed * (1 - 0.31 * u), z + 0.24 * sin(phase + age * 3)],
      s: [size, size * 1.24, 1], r: [0, 0, phase + 5 * age], frame: 4,
      c: [4.8, 1.11 - u, 0.065], a: smooth(0, 0.13, u) * (1 - smooth(0.54, 1, u)) * (0.76 + 0.24 * cos(phase + 13 * age)),
    };
  }, add);
}
for (let i = 0; i < 82; ++i) {
  const a = range(0, tau), f = range(0.51, 1);
  const [x, z] = polar(a, f);
  const begin = range(arrival(x, z, f) - 0.29, 3.78), span = range(1.37, 2.46);
  const size = range(0.7, 1.84), drift = range(0.26, 0.95), speed = range(0.71, 1.43);
  const tint = range(0.7, 1.18), density = range(0.24, 0.48) * (sin(a) < 0 ? 1 : 0.47);
  w.track(6, 'sprite', begin, min(4, begin + span), 10, t => {
    const u = (t - begin) / span, fade = smooth(0.01, 0.19, u) * (1 - smooth(0.48, 1, u));
    const s = size * (0.34 + u * 1.45), hot = (1 - smooth(0.01, 0.45, u)) * tint;
    return {
      p: [x + drift * u + 0.19 * sin(a + 4 * u), 0.12 + (t - begin) * speed, z + 0.4 * u * cos(a)],
      r: [0, 0, 0.44 * sin(a) + 0.61 * u], s: [s, 1.35 * s, 1],
      c: [0.079 + 1.43 * hot, 0.099 + 0.175 * hot, 0.143 + 0.02 * hot],
      a: density * fade, frame: 3 * clamp(u),
    };
  });
}
for (let i = 0; i < 7; ++i) {
  const a = tau * i / 7;
  const [x, z] = polar(a, 0.82);
  w.track(7, 'light', 0, 4, 38, t => ({
    p: [x, 0.37, z], s: 2.88, c: [3.02, 0.482, 0.026],
    a: smooth(0.73, 1.43, t) * (1 - 0.76 * smooth(2.95, 4.16, t)) * (0.81 + 0.13 * sin(10 * t + a) + 0.05 * sin(18.4 * t)),
  }));
}
w.save();
