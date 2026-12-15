// Run node sfxlab/general/effects/eruption/bake.mjs from the repository root.
import { World } from '../../tools/world.mjs';
import { filteredPng as png, rng, fbm, noise, smooth, clamp } from '../../tools/texture.mjs';

const w = new World(import.meta.url, {
  title: 'Lava Eruption',
  description: 'A basalt vent bursts under pressure. Ropes of lava split into airborne clots and fall through a rolling bank of ash.',
  channels: 'R molten seams / G marbled flow / B broken crust / A vesicles',
  accent: [1, 0.38, 0.08], atlas: [4, 4],
  layers: ['Volcanic vent', 'Lava fountain', 'Flying clots', 'Hot spatter', 'Impact pools', 'Ash plume', 'Steam', 'Radiant heat'],
  curve: [[0, 1], [4, 1]],
});
const path = file => new URL(file, import.meta.url);
const TAU = 2 * Math.PI, g = 9.81;
const { sin, cos, sqrt, exp, hypot, min, max, floor, abs, PI } = Math;
const random = rng(0x03783ced);
const mix = (a, b, t) => a + (b - a) * t;
const rand = (a, b) => mix(a, b, random());
const sq = x => x * x;
const bell = x => exp(-sq(x));
const polar = (r, a, y = 0) => [r * cos(a), y, r * sin(a)];
const plus = (p, q) => [p[0] + q[0], p[1] + q[1], p[2] + q[2]];
const tint = (rgb, k) => rgb.map(c => c * k);
const angle = () => TAU * random();
const add = { add: true };
const flat = a => [-PI / 2, a, 0];

// Periodic Worley ridges. Jitter sites in a torus, then bend the resulting
// cracks at several scales so basalt rafts break into uneven jagged islands.
function seams(u, v, count, seed) {
  const x = count * u, y = count * v;
  let d1 = 9, d2 = 9;
  for (let j = floor(y) - 1; j <= floor(y) + 1; j++) {
    for (let i = floor(x) - 1; i <= floor(x) + 1; i++) {
      const a = (i + 0.02) / count, b = (j + 0.02) / count;
      const r = sq(x - i - 0.07 - 0.86 * noise(a, b, count, seed)) +
        sq(y - j - 0.07 - 0.86 * noise(a, b, count, seed + 1));
      d2 = min(d2, max(d1, r));
      d1 = min(d1, r);
    }
  }
  return sqrt(d2) - sqrt(d1);
}

function surface(u, v) {
  const x = u + 0.17 * (fbm(u, v, 4, 6, 608) - 0.5);
  const y = v + 0.16 * (fbm(u, v, 3, 6, 73) - 0.5);
  const fine = fbm(u, v, 43, 4, 815);
  const veins = seams(x, y, 6, 123);
  const splits = seams(x, y, 14, 430);
  const distortion = 0.065 * (fine - 0.5);
  const river = 1 - smooth(0.018, 0.19, veins + distortion);
  const cracks = (1 - smooth(0, 0.082, splits + distortion)) * smooth(0.22, 0.76, fine);
  const eddy = fbm(x, y, 7, 4, 48);
  const braid = fbm(x + eddy * 0.052, y, 13, 5, 867);
  const crust = smooth(0.31, 0.66, 0.38 * eddy + 0.44 * braid + 0.18 * fine);
  const pore = smooth(0.42, 0.76, 0.74 * fine + 0.26 * noise(u, v, 225, 276));
  return [river + 0.62 * cracks, smooth(0.18, 0.78, 0.68 * braid + 0.32 * eddy), crust, pore];
}

// A bank of cauliflower-shaped lobes, swirled with an erosion field. Each
// sample includes transmitted red light below and a cool skylight at the top.
const clouds = Array.from({ length: 8 }, (_, i) => {
  const dice = rng(i * 37 + 789);
  const lobes = [[0, 0, 0.55]];
  for (let n = 0; n < 13; ++n) {
    const a = (n + dice()) * TAU / 13, r = 0.23 + dice() * 0.30;
    lobes.push([r * cos(a), r * sin(a), 0.16 + dice() * 0.22]);
  }
  return lobes;
});
function cloud(x, y, i) {
  const a = x * 0.5 + 0.5, b = y * 0.5 + 0.5, seed = 60 + 41 * i;
  const dx = fbm(a, b, 5, 6, seed + 1) - 0.5;
  const dy = fbm(a, b, 5, 6, seed + 9) - 0.5;
  const u = x + 0.35 * dx, v = y + 0.35 * dy;
  let field = 0, thickness = 0;
  for (const [cx, cy, r] of clouds[i]) {
    const f = r - sqrt(sq(cx - u) + sq(cy - v));
    field = max(field, f);
    thickness += max(0, f);
  }
  const steam = i > 3;
  const density = fbm(a + dx * 0.24, b + dy * 0.24, 11, 5, seed + 27);
  const swirl = fbm(a + dy * 0.15, b - dx * 0.16, 6, 5, seed + 40);
  const edge = (0.6 * density + 0.4 * swirl - 0.46);
  const coverage = smooth(0, steam ? 0.36 : 0.21, field + edge * 0.47) * smooth(0, 0.19, thickness);
  const rim = bell((field - 0.09) / 0.10);
  const backlit = smooth(-0.53, 0.62, y + 0.77 * edge) * (0.31 + 0.63 * density + 0.52 * rim);
  const light = (0.09 + 0.41 * smooth(0.24, 0.74, swirl + 0.27 * dy)) *
    (0.7 + 0.58 * rim) * (1 - 0.29 * y);
  if (steam) {
    const s = 0.36 * light + 0.25 * density + 0.21 * rim;
    return [s + 0.59 * backlit, s + 0.16 * backlit, s + 0.04 * backlit,
      coverage * smooth(0.19, 0.75, density * 0.54 + swirl * 0.46)];
  }
  return [0.39 * light + 0.79 * backlit, 0.4 * light + 0.25 * backlit, 0.5 * light + 0.075 * backlit,
    coverage * (0.89 + 0.25 * edge)];
}

// A moving clot pulls away from its filament. The beam's left edge is the
// tail. Independent small drops continue on either side of the thinning neck.
function spatter(x, y, i) {
  const k = i - 8, skew = 0.35 + k * 0.82;
  const wobble = sin(9 * x + skew) + 0.56 * sin(18 * x - 4 * skew);
  const axis = y + 0.12 * wobble * (1 - 0.52 * x);
  const n = fbm(x * 0.53, y * 0.27, 10, 5, 823 + k);
  const f = smooth(-0.88, 0.46, x);
  const r = (0.032 + (0.13 + 0.044 * k) * f) * (0.67 + 0.46 * n + 0.25 * wobble);
  let d = min(hypot((x - 0.48) * 1.12, axis * 0.87) - (0.33 - 0.03 * k),
    max(abs(axis) - r, -0.89 - x, x - 0.51));
  for (let j = 0; j < 8; j++) {
    const cx = -0.76 + 0.17 * j + 0.034 * cos(skew * j);
    const cy = 0.63 * sin(4.9 * j + 6 * skew);
    d = min(d, hypot(x - cx, 0.75 * (y - cy)) - 0.051 * (0.74 + 0.51 * cos(3 * j + k)));
  }
  d += (n - 0.52) * 0.14;
  const hot = smooth(-0.011, 0.17, -d) * (0.48 + n * 0.79);
  const shine = bell((d + 0.06) * 19) * smooth(0.05, 0.21, axis);
  return [0.18 + 0.82 * hot + 0.37*shine, 0.061 + 0.82 * hot * hot + 0.29*shine, 0.085 + 0.72 * hot ** 3 + 0.34*shine,
    (1 - smooth(-0.015, 0.015, d)) + 0.15 * bell(d * 14)];
}

const fleckRng = rng(0xeebb01);
const flecks = Array.from({ length: 18 }, () => {
  const a = TAU * fleckRng(), d = 0.17 + 0.61 * sqrt(fleckRng());
  const r = 0.013 + 0.025 * fleckRng()**1.6;
  return [d*cos(a), d*sin(a), r, 1 + fleckRng()*1.67, 0.41 + 0.59*fleckRng()];
});
function sprite(u, v) {
  const i = floor(u * 4) + 4 * floor(v * 4);
  const x = 2 * (u * 4 % 1) - 1, y = 2 * (v * 4 % 1) - 1, r = hypot(x, y);
  const edge = 1 - smooth(0.85, 0.961, max(abs(x), abs(y)));
  if (!edge) return [0, 0, 0, 0];
  let c;
  if (i < 8) c = cloud(x, y, i);
  else if (i < 12) c = spatter(x, y, i);
  else if (i === 12) {
    const d = hypot(x * 0.81, y);
    const ember = 1 - smooth(0.08, 0.36, d);
    c = [1, 0.4 + 0.58 * ember, 0.09 + 0.91 * ember, ember + 0.32 * bell(2.86 * d)];
  } else if (i === 13) {
    c = [1, 0.73, 0.5, (0.54 * bell(r * 2.55) + 0.46 * bell(r * 5.5)) * (1 - smooth(0.6, 0.96, r))];
  } else if (i === 14) {
    let d = 9, brightness = 0;
    for (const [cx, cy, radius, stretch, energy] of flecks) {
      const dist = hypot((x-cx)/stretch, y-cy) / radius;
      if (dist < d) { d = dist; brightness = energy; }
    }
    const drop = 1 - smooth(0.2, 1, d);
    c = [1, 0.25 + 0.56*drop, 0.07 + 0.79*drop, brightness*(drop + 0.14*bell(0.59*d))];
  } else c = [1, 1, 1, 1 - smooth(0.26, 0.93, r)];
  c[3] *= edge;
  return c;
}

// The first pressure wave pulls the camera back and tilts it skyward. Track
// the arc of the plume, then crane up to catch the splashdown on the ground.
const pulse = t => 0.18 + 0.69 * smooth(0.04, 0.54, t) * (1 - smooth(2.05, 3.6, t))
  + 0.40 * bell((t - 0.48) / 0.13) + 0.29 * bell((t - 1.37) / 0.19)
  + 0.24 * bell((t - 2.2) / 0.14) + 0.15 * bell((t - 2.95) / 0.16);
w.camera(t => {
  const rise = smooth(0.21, 1.54, t), fall = smooth(2.32, 3.98, t);
  const distance = 8.6 + 7.8 * smooth(0.12, 1.40, t) - 4.45 * fall;
  const yaw = -0.285 + 0.177 * t;
  const jolt = 0.042 * bell((t - 0.6) / 0.21) + 0.010 * bell((t - 1.4) / 0.44);
  return {
    eye: [sin(yaw) * distance, 3.65 - 1.2 * rise + 3.05 * fall, cos(yaw) * distance],
    aim: [0.21 * rise + jolt * sin(49 * t), 1.08 + 4.14 * rise - 3.63 * fall + jolt * sin(65 * t), 0],
    roll: 0.004 * sin(2.47 * t) + 0.24 * jolt * cos(28 * t),
    fov: 43 + 4 * rise - 2.5 * fall,
  };
});

// A profile is sampled from bottom to top, with single triangles at the poles.
// Duplicate the perimeter at the UV seam, never across its material interior.
const round = a => a.map(x => +x.toFixed(6));
function loft(segments, rings, profile) {
  const points = [], triangles = [], uv = [];
  const idx = (i, j) => i * (segments + 1) + j;
  for (let i = 0; i <= rings; ++i) {
    for (let j = 0; j <= segments; ++j) {
      const h = i / rings, u = j / segments;
      points.push(round(profile(h, TAU * u, i)));
      uv.push(round([u, h]));
      if (i > 0 && j > 0) {
        const a = idx(i - 1, j - 1), b = idx(i, j - 1), c = idx(i, j), d = idx(i - 1, j);
        if (i < rings) triangles.push([a, b, c]);
        if (i > 1) triangles.push([a, c, d]);
      }
    }
  }
  return w.mesh(points, triangles, uv);
}

// In each stream, local y is the negative release delay relative to its
// leading tip. The vertex shader transforms that time coordinate to a moving
// ballistic arc. UVs remain attached to each parcel for its entire flight.
function tube(span, segments, rings) {
  return loft(segments, rings, (h, a) => {
    const r = sqrt(clamp((1 - h) * 21) * clamp(h * 11));
    return [r * cos(a), (h - 1) * span, r * sin(a)];
  });
}
const trunk = tube(1.12, 10, 49), branch = tube(0.77, 8, 34);
const whip = tube(0.46, 7, 22), curl = tube(0.25, 6, 14);
const drop = loft(7, 6, (h, a) => {
  const r = sin(PI * h) * (1 + 0.11 * sin(3 * a + h * 9) + 0.18 * (h - 0.5));
  return [r * cos(a) + 0.16 * h * h, -cos(PI * h), r * sin(a) * 0.93];
});
const rock = loft(7, 4, (h, a) => {
  const r = sin(PI * h) ** 0.42 * (1 + 0.26 * sin(3 * a + 2.1 * h) - 0.16 * cos(2 * a + h));
  return [r * cos(a) + 0.13 * h, -cos(PI * h) + r * 0.19 * cos(a * 2 + h), r * sin(a)];
});
const wall = [[0, -0.33], [2.47, -0.06], [2.09, 0.18], [1.74, 0.44],
  [1.42, 0.63], [1.20, 0.60], [0.93, 0.19], [0, -0.21]];
const crater = loft(51, wall.length - 1, (_, a, i) => {
  const [r, y] = wall[i];
  const uneven = sin(8 * a + y) + 0.63 * cos(13 * a + 4 * y) + 0.54 * sin(18 * a - y);
  return polar(r * (1 + 0.088 * sin(3 * a) + 0.063 * uneven), a, y + r * max(0, y) * 0.16 * uneven);
});
const reservoir = loft(36, 13, (h, a, i) => {
  const r = i === 0 ? 0 : (1 - h) * 1.49;
  return polar(r * (1 + 0.061 * sin(6 * a) + 0.04 * cos(9 * a)), a, i === 0 ? -0.32 : 0.45 - 0.048 * r);
});
const puddle = loft(17, 3, (_, a, i) => polar([0, 1, 0.79, 0][i], a, [-0.32, -0.12, 0.66, 1][i]));
const ventHeat = t => pulse(t) * (1 + 0.066 * sin(31 * t) + 0.046 * cos(48 * t));
const basalt = (seed, k = 1) => [-2, seed, k, 0];
w.track(0, 'mesh', 0, 4, 60, t => ({ c: [ventHeat(t), 1, 1], fx: basalt(1.42) }), { mesh: crater });
w.track(0, 'mesh', 0, 4, 60, t => ({ c: [ventHeat(t), 1, 1], fx: [-3, 0, 0, 0] }), { mesh: reservoir });
w.track(0, 'plane', 0, 4, 1, () => ({ p: [0, 0.013, 0], s: [8, 7.1, 1], r: flat(0.28),
  frame: 15, c: [0.006, 0.0012, 0.0006], a: 0.94 }));
for (let i = 0; i < 81; ++i) {
  const rim = i < 26, a = rim ? (i + random() * 0.6) * TAU / 26 : angle();
  const dist = rim ? rand(1.37, 1.66) : rand(1.7, 4.1);
  const r = rim ? rand(0.28, 0.58) : 0.051 + 0.42 * random() ** 2;
  const p = polar(dist, a, rim ? rand(0.15, 0.34) : r * 0.13);
  const rot = [rand(-0.72, 0.85), angle(), rand(-0.66, 0.66)];
  const s = [r * rand(0.69, 1.38), r * rand(0.38, 1.29), r];
  const fx = basalt(random() * 9, rand(0.59, 1.04));
  w.track(0, 'mesh', 0, 4, rim ? 12 : 5, t => ({ p, s, r: rot, fx, c: [pulse(t), 1, 1] }), { mesh: rock });
  if (!rim && r > 0.115) {
    w.track(0, 'plane', 0, 4, 1, () => ({ p: [p[0], 0.019, p[2]], s: r * 4.6, r: flat(a),
      c: [0.004, 0.004, 0.007], frame: 15, a: 0.73 }));
  }
}

// Tracks near the end of the shot retain their original physical time.
function life(layer, kind, start, duration, steps, sample, options) {
  const end = min(4, start + duration);
  if (end - start < 0.001) return;
  const intervals = max(1, Math.ceil(steps * (end - start) / duration - 1e-6));
  w.track(layer, kind, start, end, intervals, t => {
    const age = t - start;
    return sample(age, clamp(age / duration), t);
  }, options);
}
function at(p, v, t) {
  return [p[0] + t*v[0], p[1] + t*(v[1] - g*t/2), p[2] + t*v[2]];
}
const contact = (p, v) => (v[1] + sqrt(v[1]**2 + 2*g*max(0, p[1]))) / g;

function halo(t, p, r, duration, rgb, opacity) {
  life(7, 'sprite', t, duration, 5, (_, u) => ({
    p, s: r * (0.48 + 0.72 * sqrt(u)), frame: 13, c: rgb, a: opacity * (1-u)**1.7,
  }), add);
}

// A secondary sheet of lava spreads along the floor. Low-angle rebound
// droplets inherit part of the incoming horizontal momentum.
function splash(t, p, v, size) {
  const dist = hypot(p[0], p[2]);
  if (t > 3.98 || dist < 1.63 || dist > 13.5) return;
  const turn = Math.atan2(-v[2], v[0]), phase = random(), spread = size * rand(6.5, 10.4);
  const heat = rand(0.59, 1.23);
  life(4, 'mesh', t, 1.54, 7, (age, u) => {
    const radius = spread * (0.39 - 0.24 * exp(-17 * age));
    const depth = size * (0.69 - 0.41 * smooth(0, 0.26, u));
    return {
      p: [p[0], -1.1*depth*smooth(0.81, 1, u), p[2]],
      s: [(1+phase*0.54)*radius, depth, 0.90*radius], r: [0, turn + 0.37*sin(27*phase), 0],
      c: [u, 0, 0], fx: [-4, phase*17, 0.55 + 0.49*heat, 0],
    };
  }, { mesh: puddle });
  halo(t, [p[0], 0.16, p[2]], spread * 2.4, 0.47, [1.42, 0.28, 0.035], 0.56);
  const count = floor(2 + size*18);
  for (let i = 0; i < count; i++) {
    const out = plus([0.36*v[0], 0, 0.36*v[2]], polar(rand(0.3, 3.3), angle(), rand(0.68, 3.58)));
    const r = rand(0.25, 0.74)*size;
    life(4, 'beam', t, contact(p, out), 7, (age, u) => ({
      p: at(p, out, max(0, age-0.057)), q: at(p, out, age+0.01),
      s: [r, 1.9*r, 1], c: [2.2, 0.39, 0.012], frame: 12, a: 1 - smooth(0.72, 1, u),
    }), add);
  }
  if (size > 0.12) puff(6, t, [p[0], 0.09, p[2]], [v[0]*0.18, 1.12, v[2]*0.18], 0.96, spread*2.4, 0.71);
}

function clot(t, p, v, r, heat) {
  const duration = contact(p, v), seed = rand(0.5, 14.3), oval = rand(1.07, 2.35);
  const spin = polar(rand(2, 6.8), angle(), rand(-4.5, 4.5));
  const mesh = heat < 0.55 ? rock : drop;
  if (mesh === rock) r *= 0.68;
  life(2, 'mesh', t, duration, 13, (age, u) => {
    const radius = r * (0.25 + 0.75*smooth(0, 0.072, u));
    const flatten = 1 - 0.54 * smooth(0.95, 1, u);
    const rotation = tint(spin, age);
    return { p: at(p, v, age), s: [radius, radius*oval*flatten, radius], r: rotation,
      c: [heat, rotation[0], rotation[1]], fx: [-1, seed, rotation[2], age] };
  }, { mesh });
  if (heat > 0.83 && r > 0.1) {
    life(7, 'sprite', t, duration, 12, (age, u) => ({
      p: at(p, v, age), frame: 13, s: r*11.7, c: [0.65, 0.078, 0.004], a: 0.48*(1 - 0.67*u),
    }), add);
  }
  if (heat > 0.61 && r > 0.066 && t + duration < 4) {
    splash(t + duration, at(p, v, duration), v, r);
  }
}

function filament(t, p, v, r, heat) {
  const duration = contact(p, v);
  const tail = rand(0.038, 0.147), frame = floor(rand(8, 12));
  life(3, 'beam', t, duration, 13, (age, u) => {
    const rad = r * (1 - 0.49 * u);
    const k = heat * (1.06 - 0.44 * smooth(0.21, 1, u));
    return {
      p: at(p, v, max(0, age - tail)), q: at(p, v, age + 0.012),
      s: [rad, rad*1.83, 1], frame, c: [2.88*k, 0.80*k**3, 0.084*k**4],
      a: (0.36 + 0.64*smooth(0, 0.06, u)) * (1 - smooth(0.91, 1, u)),
    };
  });
}

function ember(t, p, v, r) {
  const heat = rand(0.49, 1.34), tail = rand(0.012, 0.044);
  const duration = min(contact(p, v), rand(0.57, 2.15));
  if (tail > 0.036) {
    life(3, 'sprite', t, duration, 8, (age, u) => ({
      p: at(p, v, age), frame: 14, r: [0, 0, heat*19 + u*0.69], s: (0.33+sqrt(u))*r*17,
      c: tint([3.9, 0.91, 0.098], heat), a: 1 - smooth(0.4, 1, u),
    }), add);
    return;
  }
  life(3, 'beam', t, duration, 9, (age, u) => {
    const k = heat * (1 - 0.42 * u);
    return { p: at(p, v, max(0, age - tail)), q: at(p, v, age + 0.006),
      frame: 12, s: [r*1.6, r*1.95, 1], c: [4.65*k, 1.26*k*k, 0.091*k**3],
      a: 1 - smooth(0.74, 1, u) };
  }, add);
}

// Feed the detached droplets with the position AND tangent velocity of the
// fluid they peel from. The centerline drift here matches warp() in WGSL.
function sampleStream(stream, lag, age) {
  const { p, a, up, out, size } = stream;
  const seed = up * 13.1 + out * 9.3, drift = 0.16 + 0.47 * size;
  const h = -lag, falloff = lag / 1.12;
  const x = out * (1 - 0.19*falloff) + drift * (sin(8*h + seed) + 0.45*cos(21*h - seed));
  const y = up * (1 - 0.34*falloff) + 0.19 * drift * (sin(21.3*h + seed) + 0.64*cos(38.1*h - seed) + 0.39*sin(57.7*h + 2.2*seed));
  const z = drift * (cos(12*h - seed) - 0.52*sin(28*h + seed));
  const velocity = [x*cos(a) - z*sin(a), y, x*sin(a) + z*cos(a)];
  return [at(p, velocity, age), plus(velocity, [0, -g*age, 0])];
}
const streams = [];
function launch(mesh, start, a, up, out, size, heat, p) {
  const span = mesh === trunk ? 1.12 : mesh === branch ? 0.77 : mesh === whip ? 0.46 : 0.25;
  // Contact time is convex in release delay. Once both ends, including a
  // small allowance for ripple height, have fallen below ground, retire it.
  const ceiling = plus(p, [0, size * 1.39 + 0.29, 0]);
  const lastSpeed = up * (1 - 0.34*span/1.12);
  const duration = max(contact(ceiling, [out, up, 0]), span + contact(ceiling, [out, lastSpeed, 0]));
  const stream = { start, a, up, out, size, heat, p, span };
  streams.push(stream);
  life(1, 'mesh', start, duration, 1, age => ({
    p, r: [0, -a, 0], c: [heat, a, span], fx: [size, up, out, age],
  }), { mesh });
  return stream;
}

// Two lateral bursts bracket the broad vertical column. The vent then coughs
// smaller packets through the curtain of falling material as pressure decays.
const jets = [
  // model, time, azimuth, upward & radial velocity, radius, temperature
  [whip, 0.07,  3.64,  4.24, 1.43, 0.23, 0.80],
  [whip, 0.16,  0.58,  5.13, 2.55, 0.18, 0.83],
  [branch,0.32, 3.34,  9.93, 5.47, 0.37, 0.89],
  [branch,0.40, 0.34, 10.37, 4.64, 0.34, 0.93],
  [trunk, 0.43, 3.80, 12.93, 1.80, 0.56, 0.96],
  [trunk, 0.49, 0.15, 14.82, 1.26, 0.63, 1.02],
  [branch,0.52, 2.24, 11.27, 2.27, 0.31, 0.91],
  [branch,0.63, 5.83, 12.05, 3.87, 0.30, 0.87],
  [whip, 0.65,  2.83,  8.42, 5.93, 0.18, 0.89],
  [trunk, 0.82, 4.48, 13.78, 0.64, 0.72, 0.87],
  [branch,0.94, 2.97, 12.20, 3.15, 0.34, 0.91],
  [branch,1.05, 0.93,  6.44, 5.18, 0.23, 0.86],
  [trunk, 1.22, 2.53, 11.54, 1.27, 0.48, 0.97],
  [branch,1.32, 5.94,  9.25, 4.41, 0.39, 0.94],
  [trunk, 1.44, 0.61, 10.47, 1.64, 0.42, 0.85],
  [branch,1.68, 3.42,  8.03, 4.77, 0.31, 0.87],
  [branch,1.95, 3.31,  9.70, 1.94, 0.46, 0.93],
  [branch,2.12, 0.14,  8.36, 2.54, 0.33, 0.91],
  [whip, 2.39,  4.62,  7.13, 0.65, 0.35, 0.85],
  [whip, 2.57,  2.15,  5.94, 3.13, 0.21, 0.90],
  [whip, 2.74,  5.69,  6.18, 2.77, 0.29, 0.82],
  [whip, 2.93,  3.48,  4.20, 0.97, 0.22, 0.83],
  [curl, 3.07,  0.39,  4.01, 2.04, 0.16, 0.87],
  [curl, 3.31,  4.54,  2.47, 1.68, 0.09, 0.69],
];
for (const [model, start, a, up, out, size, heat] of jets) {
  const base = polar(rand(0.03, 0.46), a, 0.12);
  const root = launch(model, start, a, up, out, size, heat, base);
  const forks = model === trunk ? 3 : model === branch ? 2 : 1;
  for (let j = 0; j < forks; j++) {
    const lag = rand(0, root.span * 0.58), age = rand(0.14, 0.47) * min(1, up / 7);
    const [p, velocity] = sampleStream(root, lag, age);
    const speed = hypot(velocity[0], velocity[2]);
    launch(model === trunk && j < 2 ? whip : curl, start + lag + age, a + rand(-0.87, 0.87),
      velocity[1] * rand(0.69, 1.03), max(0.45, speed + rand(-0.88, 2.74)), size*rand(0.18, 0.56), heat*rand(0.92, 1.04), p);
  }
}

for (const stream of streams) {
  const n = Math.ceil(1.5 + stream.size * 13);
  for (let i = 0; i < n*4; ++i) {
    const lag = stream.span * (i % 4 === 0 ? random() * 0.17 : random());
    const age = min(stream.up / g * 1.3, rand(0.02, 0.86));
    const t = stream.start + lag + age;
    if (t >= 4) continue;
    const [p, v] = sampleStream(stream, lag, age);
    const k = i % 4, lateral = rand(0.46, k < 2 ? 3.34 : 4.54);
    const drift = polar(lateral, angle(), rand(-1.85, 1.72));
    const velocity = plus(v, drift);
    if (k === 0) {
      const r = min(0.235, rand(0.047, 0.113) + stream.size*rand(0.01, 0.30));
      clot(t, p, velocity, r, stream.heat * rand(0.63, 1.2));
    } else if (k === 1) {
      filament(t, p, velocity, rand(0.071, 0.26) + stream.size * 0.41, rand(0.74, 1.16));
    } else ember(t, p, velocity, rand(0.044, 0.155));
  }
}

// Pyroclasts punched through the crust by the first blowout, then a lower
// spray that fans out across the apron of the cone.
for (let i = 0; i < 36; i++) {
  const a = angle();
  clot(rand(0.33, 0.57), polar(rand(0.1, 0.87), a, 0.39), polar(rand(1.1, 6.2), a, rand(5.43, 12.8)),
    rand(0.051, 0.19), rand(0.24, 0.56));
}
for (let i = 0; i < 120; i++) {
  const a = angle(), start = rand(0.24, 3.32), k = sqrt(pulse(start));
  const p = polar(rand(0.23, 1.02), a, 0.46);
  const v = polar(rand(2.9, 8.1)*k, a, rand(1.82, 7.4)*k);
  if (i % 3 === 0) filament(start, p, v, rand(0.11, 0.34), rand(0.91, 1.18));
  else ember(start, p, v, rand(0.061, 0.19));
}

// Four variants each of soot and vapor. Wind acts after the initial vent
// impulse has dissipated. Warm reflected light falls away with altitude.
function puff(layer, start, p, v, duration, diameter, opacity) {
  const steam = layer === 6;
  const frame = floor(rand(0, 4)) + (steam ? 4 : 0);
  const phase = angle(), spin = rand(-0.36, 0.36), tilt = rand(-0.47, 0.47);
  const aspect = rand(0.77, 1.32), dark = rand(0.57, 1.22);
  life(layer, 'sprite', start, duration, 12, (age, u, t) => {
    const drift = age / (1 + 0.44*age);
    const rise = age / (1 + 0.28*age);
    const center = plus(p, [
      v[0]*drift + 0.36*age*age + 0.22*rise*sin(3*age + phase),
      v[1]*rise + 0.27*age + 0.12*rise*sin(4*age + phase),
      v[2]*drift,
    ]);
    const radiance = pulse(t) * exp(-0.135 * center[1]) * (1 - 0.52*u);
    const shade = steam ? [0.38 + 0.93*radiance, 0.43 + 0.34*radiance, 0.54 + 0.11*radiance]
      : [0.14 + 0.88*radiance, 0.18 + 0.25*radiance, 0.24 + 0.064*radiance];
    const size = diameter * (0.27 + 0.82 * sqrt(u));
    return { p: center, frame, s: [size*aspect, size, 1], r: [0, 0, tilt + spin*age],
      c: tint(shade, dark), a: opacity * smooth(0, 0.16, u) * (1 - smooth(0.37, 1, u)) };
  });
}
// Keep the upper plume well behind the glowing fountain. Side billows frame
// the silhouette from the camera's initial and final positions.
for (let i = 0; i < 51; i++) {
  const t = 0.22 + random() ** 1.57 * 2.22;
  const speed = mix(3.82, 11.85, random()) * sqrt(pulse(t));
  const a = rand(-1.52, 1.52);
  puff(5, t, [rand(-1.33, 1.33), 0.23, rand(-3.71, -1.46)],
    [sin(a)*rand(2.05, 5.77), speed, -rand(0.35, 1.52)],
    rand(2.27, 3.91), rand(5.2, 9.6), rand(0.62, 0.94));
}
for (let i = 0; i < 38; i++) {
  const t = i < 15 ? rand(0.18, 0.47) : rand(0.53, 2.61);
  const a = (random() > 0.5 ? 0 : PI) + rand(-0.79, 0.59);
  puff(5, t, polar(1.1, a, 0.17), polar(rand(2.81, 7.66), a, rand(0.52, 3.15)),
    rand(1.53, 2.58), rand(3.13, 6.67), rand(0.62, 0.95));
}
for (let i = 0; i < 42; i++) {
  const t = i < 8 ? i * 0.025 : rand(0.04, 3.69);
  const a = angle(), distance = rand(0.87, 2.12);
  puff(6, t, polar(distance, a, 0.22), polar(rand(0.17, 2.57), a, rand(1.37, 3.75)),
    rand(0.8, 2.14), rand(1.24, 4.63), rand(0.41, 0.78));
}

// Heat reflected onto the apron and forward-scattered through the plume.
w.track(7, 'light', 0, 4, 84, t => ({
  p: [0, 1.49, 0], s: 7.24 + 3.42*pulse(t), c: tint([4.79, 0.56, 0.038], ventHeat(t)),
}));
w.track(7, 'light', 0, 4, 58, t => ({
  p: [0.32*sin(8*t), 0.42, 0.27*cos(5*t)], s: 3.37, c: tint([3.1, 0.64, 0.072], ventHeat(t)),
}));
w.track(7, 'sprite', 0, 4, 72, t => ({
  p: [0.12*sin(16*t), 0.84, 0.38], s: [6.3, 4.7, 1], frame: 13,
  c: [2.16, 0.44, 0.029], a: 0.48*ventHeat(t),
}), add);
for (const [start, duration, peak, x] of [[0.28, 1.7, 4.6, -1.5], [0.42, 2.18, 8.7, 0.89],
  [0.87, 1.92, 5.39, -0.37], [1.24, 1.89, 4.16, 2.06], [1.93, 1.39, 2.9, -1.19]]) {
  life(7, 'sprite', start, duration, 15, (_, u) => {
    const rise = 1 - (u*1.65 - 1)**2;
    return { p: [x*rise, 0.46 + peak*rise, -0.53], frame: 13, s: [6.54, 9.43, 1],
      c: [0.63, 0.104, 0.006], a: 0.68*sin(PI*u) };
  }, add);
}
life(7, 'flash', 0.33, 0.39, 13, (_, u) => ({
  c: [0.13, 0.023, 0.003], a: bell((u - 0.36)/0.23),
}));

png(path('surface.png'), 512, 512, surface);
png(path('sprite.png'), 1024, 1024, sprite);
w.save();
