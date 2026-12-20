import { World } from '../../tools/world.mjs';
import { filteredPng as png, fbm, noise, clamp, rng, smooth } from '../../tools/texture.mjs';

const tau = 2 * Math.PI;
const file = name => new URL(name, import.meta.url);
const side = 256;

function surface(u, v) {
  const bend = fbm(u, v, 5, 4, 16) - 0.5;
  const cloud = fbm(u + 0.23 * bend, v + 0.11 * bend, 7, 6, 31);
  const streak = fbm(u * 2, v * 7 + 0.53 * bend, 4, 6, 187);
  const fray = fbm(u + 0.19 * bend, v + 0.14 * bend, 33, 4, 14);
  const granite = noise(u, v, 168, 91) + 0.21 * noise(u, v, 421, 16);
  return [0.5 + 1.64 * (cloud - 0.5), 0.5 + 1.79 * (streak - 0.5),
    0.5 + 1.81 * (fray - 0.5), granite - 0.11];
}

// Roll sheet-like puffs up and back as they expand. Evaluate a continuous
// column depth, then shade it at three spatial scales for soft self-shadow.
function billow(row, stage) {
  const seed = 532 + 17 * row;
  const depth = new Float32Array(side * side);
  const result = new Float32Array(side * side * 4);
  for (let j = 0; j < side; j++) {
    const y = (j + 0.5) * 2 / side - 1;
    for (let i = 0; i < side; i++) {
      const x = (i + 0.5) * 2 / side - 1;
      const d = Math.hypot(x, y);
      const edge = 1 - smooth(0.71, 0.96, d);
      if (!edge) continue;
      const angle = (row ? 1 : -1) * (stage - 0.32) * 1.11 * Math.exp(-2.89 * d * d);
      const u = 0.5 + 0.44 * (x * Math.cos(angle) + y * Math.sin(angle));
      const v = 0.5 + 0.44 * (y * Math.cos(angle) - x * Math.sin(angle)) + 0.058 * stage;
      const wx = fbm(u, v, 4, 5, seed) - 0.5;
      const wy = fbm(u, v, 5, 5, seed + 7) - 0.5;
      const curls = fbm(u + 0.21 * wx, v + 0.21 * wy, 8, 6, seed + 21) - 0.5;
      const rough = fbm(u - 0.19 * wy, v - 0.24 * wx, 26, 4, seed + 97) - 0.5;
      const breakUp = 0.92 * curls + 0.47 * rough + 0.72 * wx + 0.51 * wy;
      const top = smooth(0.62, -0.46, y);
      const bank = 0.6 + 0.09 * stage - d + breakUp * (0.68 + top * 0.39);
      depth[j * side + i] = Math.max(0, bank) * edge;
    }
  }
  const at = (i, j) => depth[Math.max(0, j) * side + Math.max(0, i)];
  for (let j = 0; j < side; j++) {
    for (let i = 0; i < side; i++) {
      const idx = j * side + i;
      const thickness = depth[idx];
      const slope = 0.52 * at(i - 4, j - 6) + 0.31 * at(i - 10, j - 17)
        + 0.17 * at(i - 20, j - 37);
      const canopy = 1 - j / side;
      const light = smooth(-0.28, 0.55, thickness - slope + (canopy - 0.46) * 0.57);
      const soft = Math.exp(-2.4 * slope);
      const fleck = noise(i / side, j / side, 184, seed);
      const sun = 0.43 * light + 0.38 * soft + 0.08 * canopy + fleck * 0.045;
      result[4 * idx] = 0.059 + sun;
      result[4 * idx + 1] = 0.049 + sun * (0.60 + 0.18 * light);
      result[4 * idx + 2] = 0.054 + sun * (0.33 + 0.17 * light);
      result[4 * idx + 3] = 1 - Math.exp(-3.85 * thickness);
    }
  }
  return result;
}

function textures() {
  png(file('surface.png'), 512, 512, surface);
  const puffs = Array.from({ length: 8 }, (_, i) => billow(i >> 2, (i % 4) / 3));
  png(file('sprite.png'), 4 * side, 4 * side, (_, __, i, j) => {
    const index = Math.floor(j / side) * 4 + Math.floor(i / side);
    const pos = (j % side * side + i % side) * 4;
    if (index < 8) return puffs[index].subarray(pos, pos + 4);
    const x = (i % side + 0.5) * 2 / side - 1;
    const y = (j % side + 0.5) * 2 / side - 1;
    const d = Math.hypot(x, y);
    const edge = 1 - smooth(0.73, 0.95, d);
    if (index === 12) return [1, 1, 1, Math.exp(-3.13 * d * d) * edge];
    if (index === 13) return [1, 1, 1, Math.exp(-6.3 * d) * edge];
    const warp = fbm(x * 0.41, y * 0.31, 7, 4, index) - 0.5;
    const grit = fbm(x * 0.5 + 0.11 * warp, y * 0.45, 36, 4, 355 + index);
    if (index === 8 || index === 9) {
      // Dust thrown into a fan. Stretched turbulent filaments rise from a
      // narrow footprint, fraying and thinning at their tips.
      const rise = 0.5 - y * 0.5;
      const field = (x + 0.24 * warp) / (0.18 + 0.83 * rise);
      const fibre = fbm(field, 0.11 * y, 13, 5, index * 16);
      const spray = smooth(0.29, 0.86, fibre + 0.48 * (grit - 0.5) + 0.24 * warp);
      const l = 0.36 + 0.36 * rise + 0.21 * grit;
      return [l, l * 0.76, l * 0.52, edge * Math.exp(-2.46 * field * field) * spray * (1.32 - rise)];
    }
    if (index === 10 || index === 11) {
      const drift = y + 0.54 * warp;
      const veil = fbm(0.13 * x, 0.8 * drift, 8, 5, 71 + index);
      const l = 0.53 + 0.2 * grit - 0.2 * y;
      return [l, l * 0.81, l * 0.62,
        Math.exp(-3.55 * drift * drift) * smooth(0.19, 0.87, veil) * edge];
    }
    // Narrow ground streaks and particulate spray use beam UVs along X.
    const u = 0.5 + 0.5 * x;
    const profile = (y + 0.41 * warp + 0.14 * Math.sin(3.2 * x + 0.4)) / (0.51 + 0.43 * u);
    const fibre = fbm(x * 0.39, profile * 0.47, 6, 4, 91);
    const line = index === 14 ? smooth(0.21, 0.89, fibre + warp * 0.54) : smooth(0.61, 0.86, grit);
    return [1, 0.87, 0.7, edge * line * Math.exp(-3.2 * profile * profile)];
  });
}

if (!process.argv.includes('--motion-only')) textures();

const world = new World(import.meta.url, {
  title: 'Ground Shockwave',
  description: 'A pressure front sweeps dust and stone off the ground. Two weaker ripples race through its wake.',
  channels: 'R turbulent lift / G pressure streaks / B torn mist / A rock grain',
  accent: [0.965, 0.765, 0.514],
  atlas: [4, 4],
  layers: ['Initial pulse', 'Pressure front', 'Aftershocks', 'Ground shadow',
    'Dust wall', 'Rising spray', 'Scoured ground', 'Loose stone'],
  curve: [[0, 0], [0.06, 1], [3.47, 1], [3.76, 0.68], [4, 0]],
});
const rand = rng(0x75af02);
const range = (a, b) => a + (b - a) * rand();
const choice = n => Math.floor(rand() * n);
const polar = (a, r, y) => [r * Math.cos(a), y, r * Math.sin(a)];
const pulse = (u, rise, fall) => smooth(0, rise, u) * (1 - smooth(fall, 1, u));
const front = t => 0.12 + 4.05 * t + 3.22 * (1 - Math.exp(-2.1 * t));
const gust = a => 0.52 + 0.20 * Math.sin(a * 7.0 + 0.7) + 0.14 * Math.sin(a * 13)
  + 0.09 * Math.sin(29 * a + 2.4);
// Match the shader's broad displacement. Finer curls and spray then break
// away from this common front at their own speeds.
const surge = (a, t, phase = 0.04) => 1 + 0.022 * Math.sin(3 * a - 0.88 * t + phase * 6)
  + 0.010 * Math.sin(9 * a + 1.23 * t - phase * 8) + 0.005 * Math.sin(17 * a - 1.67 * t);
const ground = [-Math.PI / 2, 0, 0];

// A short jolt at the source dies away as the crane reveals the full ring.
world.camera(t => {
  const a = -0.31 + t * 0.17;
  const r = front(t);
  const shake = Math.exp(-3.8 * t);
  const eye = polar(Math.PI / 2 - a, 7.5 + 1.02 * r,
    1.96 + 0.68 * r + 0.11 * shake * Math.sin(37 * t));
  const aim = polar(Math.PI / 2 - a, 0.22 * r + 0.008 * r * r,
    0.2 + 0.61 * Math.exp(-1.41 * t) + 0.074 * shake * Math.sin(26.5 * t));
  return { eye, aim, fov: 45 + Math.min(2, t), roll: shake * 0.018 * Math.sin(38.4 * t) };
});

// The windward face rises sharply. A taper behind its crest returns the
// condensation to the floor. Duplicate only the UV seam around the circle.
const xyz = [], uv = [], faces = [];
const segments = 208;
const section = [[0, 0], [0.065, 0.38], [0.11, 0.71], [0.22, 1],
  [0.37, 0.85], [0.56, 0.49], [0.79, 0.17], [1, 0]];
for (let i = 0; i <= segments; i++) {
  const u = i / segments;
  for (let j = 0; j < section.length; j++) {
    const [v, y] = section[j];
    xyz.push(polar(u * tau, 1 - v * 0.23, y).map(n => +n.toFixed(6)));
    uv.push([+u.toFixed(6), v]);
    if (!i || !j) continue;
    const b = xyz.length - 1, a = b - section.length;
    faces.push([a - 1, a, b - 1], [b - 1, a, b]);
  }
}
const crest = world.mesh(xyz, faces, uv);
for (const [layer, start, end, size, height, strength, offset] of [
  [1, 0, 3.55, 1, 0.82, 1, 0.04],
  [2, 0.45, 3.17, 0.934, 0.46, 0.83, 0.37],
  [2, 0.93, 2.98, 0.86, 0.29, 0.71, 0.71],
]) {
  for (const shadow of [true, false]) {
    world.track(shadow ? 3 : layer, 'mesh', start, end, 58, (t, u) => {
      const r = front(t - start) * size;
      const h = (0.25 + 0.75 * smooth(0, 3, r)) * (1 - 0.46 * u);
      return {
        p: [0, shadow ? 0.017 : 0.038, 0],
        s: [r, shadow ? 0.01 : height * h, r],
        a: strength * pulse(u, 0.042, 0.43) * (shadow ? 0.92 : 1),
        c: shadow ? [0.009, 0.006, 0.011] : layer === 1
          ? [1.56, 1.22, 0.86] : [1.18, 1.07, 0.91],
        fx: [shadow ? 2 : 1, offset, shadow ? 0.05 : 0, offset * 0.94 + 0.52 * u],
      };
    }, { mesh: crest, transparent: true });
  }
}

// A brief burst and its residual scattered light anchor the origin.
world.track(0, 'flash', 0, 0.43, 15, (_, u) => ({
  c: [0.64, 0.39, 0.19], a: pulse(u, 0.09, 0.16) * Math.exp(-3 * u),
}));
world.track(0, 'light', 0, 1.95, 27, (t, u) => ({
  p: [0, 0.18, 0], s: 2.7 + 0.71 * front(t), c: [3.1, 1.56, 0.62],
  a: pulse(u, 0.026, 0.21) * Math.exp(-4.96 * u),
}));
for (const plane of [false, true]) {
  world.track(0, plane ? 'plane' : 'sprite', 0, 1.28, 23, (t, u) => ({
    p: [0, plane ? 0.029 : 0.38, 0],
    s: plane ? [front(t) * 2.4, front(t) * 2.4, 1] : [5.9 + 5.65 * u, 3.58 - 3.23 * u, 1],
    r: plane ? ground : [0, 0, 0],
    a: Math.exp(-4.6 * u) * pulse(u, 0.046, 0.45), c: [7.8, 4.21, 1.79], frame: 13,
  }), { add: true });
}
for (let i = 0; i < 34; i++) {
  const angle = range(0, tau), speed = range(0.75, 3.58);
  const size = range(0.82, 2.11), h = range(0.07, 1.23);
  const spin = range(-0.87, 0.83), row = choice(2) * 4;
  world.track(0, 'sprite', range(0, 0.19), range(1.12, 2.59), 17, (t, u) => {
    const k = 1 - Math.exp(-4 * u);
    const l = 0.76 + 1.47 * Math.exp(-4.31 * u);
    return {
      p: polar(angle, speed * k, 0.14 + h * k + 0.24 * u),
      s: size * (0.25 + k + 0.72 * u), r: [0, 0, spin * u],
      a: 0.72 * pulse(u, 0.12, 0.22), c: [l, l * 0.87, l * 0.61], frame: row + u * 3,
    };
  });
}

// A pressure-driven leading roll hugs the ground. The larger eddies behind
// it turn upward, decelerate and lag, opening gaps in the curtain.
for (const [tier, count] of [[0, 138], [1, 87], [2, 51]]) {
  for (let i = 0; i < count; i++) {
    const a = tau * (i + rand()) / count;
    const patch = gust(a);
    const foot = tier === 0;
    const wake = tier === 2;
    const start = (wake ? 0.51 : 0.01) + range(0, foot ? 0.51 : 1.08);
    const end = Math.min(4, range(2.92, 4.36));
    const width = range(1.26, 2.58) * (wake ? 0.76 : 1) * (foot ? 1 : 1.31);
    const height = width * (foot ? range(0.51, 0.89) : range(0.66, 1.22));
    const offset = foot ? range(0.91, 0.958) : range(0.81, 0.925);
    const lift = (foot ? range(0.04, 0.25) : range(0.19, 1.73)) * (0.24 + patch);
    const r0 = range(-0.41, 0.41);
    const spin = range(0.35, 1.49) * (Math.cos(a) > 0 ? 1 : -1);
    const row = 4 * choice(2), phase = range(0, 0.7);
    const scatter = range(-0.42, 0.42), loss = range(0.6, 1.9);
    const light = range(0.72, 1.34) * (foot ? 0.50 : 1.12) * (1 - 0.23 * Math.sin(a));
    const opacity = (wake ? 0.29 : foot ? 0.96 : 0.77) * (0.54 + patch * 0.47);
    const decay = range(0.33, 0.61);
    world.track(4, 'sprite', start, end, 22, (t, u) => {
      const age = t - start;
      const k = 1 - Math.exp(-age * 2.5);
      const r = front(wake ? t - 0.45 : t) * (wake ? 0.94 : 1) * surge(a, t, wake ? 0.37 : 0.04);
      const scale = (0.09 + 0.75 * k + 0.58 * u) * (0.5 + patch * 0.96);
      const roll = Math.sin(4.41 * u + phase);
      const radius = r * offset + 0.36 * roll - loss * u ** 2;
      const p = polar(a + scatter * u / (r + 0.1), radius,
        0.065 + k * lift * (1.07 - 0.46 * roll) + 0.17 * u);
      p[0] += u ** 3 * 1.35;
      const l = light * (0.83 + 0.28 * k + 0.72 * Math.exp(-3.8 * t));
      return {
        p, s: [width * scale, height * scale, 1], r: [0, 0, r0 + spin * (0.6 * k + 0.5 * u)],
        c: [l, l * 0.91, l * 0.78], a: opacity * pulse(u, 0.14, decay),
        frame: row + phase + (3 - phase) * u,
      };
    });
  }
}

// Localized jets take off as the wave passes. The narrowing base stays on
// the ground while the head shears outward and fragments into suspended grit.
for (let i = 0; i < 152; i++) {
  const a = tau * (i + rand()) / 152;
  const start = range(0.04, 2.84), end = Math.min(4, start + range(0.47, 1.22));
  const r = front(start) * 0.94 * surge(a, start), patch = gust(a);
  const h = range(1.23, 3.71) * (0.43 + patch) * (1 - 0.19 * start);
  const width = h * range(0.41, 1.08), speed = range(1.84, 4.62);
  const angle = -Math.cos(a) * range(0.17, 0.79);
  const frame = 8 + choice(2);
  world.track(5, 'sprite', start, end, 12, (t, u) => {
    const k = 1 - Math.exp(-4.86 * u);
    const y = h * k * (1 - 0.28 * u);
    return {
      p: polar(a, r + speed * (t - start), y * (0.33 + 0.16 * u)),
      s: [width * (0.33 + 1.15 * u), 0.05 + y, 1],
      r: [0, 0, angle * (1 - 0.39 * u)], frame,
      c: [1.12, 1.04, 0.87], a: 0.86 * pulse(u, 0.16, 0.27),
    };
  });
  if (i % 2 === 0) {
    const tailEnd = Math.min(4, end + range(0.29, 0.87));
    const trail = 10 + choice(2);
    world.track(5, 'sprite', start + 0.17, tailEnd, 14, (t, u) => {
      const age = t - start;
      const p = polar(a, r + speed * (1 - Math.exp(-1.3 * age)),
        0.11 + h * (0.21 + 0.44 * Math.sin(2.9 * u)));
      p[0] += 0.65 * age ** 2;
      return {
        p, s: [2.6 * width * (0.44 + u), h * (0.38 + 0.45 * u), 1],
        r: [0, 0, 0.74 * angle * (1 - u)], frame: trail,
        c: [0.89, 0.81, 0.69], a: 0.36 * pulse(u, 0.29, 0.32),
      };
    });
  }
}

// Wind-scoured radial streamers skim just above the stone.
for (let i = 0; i < 117; i++) {
  const a = tau * (i + rand()) / 117;
  const start = range(0.02, 1.29), end = range(2.13, 3.91);
  const length = range(0.14, 0.53);
  const width = range(0.58, 1.61), reach = range(0.72, 0.99);
  const light = range(0.33, 0.92);
  world.track(6, 'beam', start, end, 15, (t, u) => {
    const r = reach * front(t) * surge(a, t);
    const drift = 0.026 * Math.sin(7 * a + t) + 0.017 * Math.sin(23 * a) + 0.033 * u;
    return {
      p: polar(a + drift, r * (1 - length), 0.048),
      q: polar(a, r, 0.076), s: [width * 0.45, width, 1],
      c: [light, light * 0.75, light * 0.59],
      a: 0.28 * pulse(u, 0.21, 0.45), frame: 14,
    };
  });
}

// Five chipped, flat-shaded stones. Uneven perimeter and bevels catch short
// glints as the stones tumble through the rising dust.
const rocks = Array.from({ length: 5 }, () => {
  const points = [[range(-0.18, 0.18), 0.45, 0.06], [0.03, -0.38, -0.09]];
  const triangles = [];
  for (let i = 0; i < 6; i++) {
    const a = tau * (i + range(-0.14, 0.14)) / 6;
    points.push(polar(a, range(0.31, 0.61), range(0.02, 0.26)));
    points.push(polar(a + 0.13, range(0.31, 0.56), range(-0.29, -0.03)));
    const p = 2 + 2 * i, q = 2 + 2 * ((i + 1) % 6);
    triangles.push([0, q, p], [1, p + 1, q + 1], [p, q, p + 1], [q, q + 1, p + 1]);
  }
  return world.mesh(points, triangles);
});
for (let i = 0; i < 196; i++) {
  const a = tau * (i + rand()) / 196;
  const start = range(0.09, 2.76);
  const speed = range(1.94, 6.61);
  const flight = range(0.42, 1.48) * (0.56 + 0.61 * gust(a));
  const bounce = flight * range(0.19, 0.33);
  const r = front(start) * range(0.87, 0.97) * surge(a, start);
  const size = 0.047 + rand() ** 2.8 * 0.18;
  const scale = [size * range(0.61, 1.43), size * range(0.43, 1.05), size];
  const spin = [range(-9, 10), range(-6, 7), range(-14, 14)];
  const tone = range(0.044, 0.29);
  const c = [tone, tone * 0.86, tone * 0.73];
  const model = rocks[choice(rocks.length)];
  const foot = r + speed * flight;
  for (const second of [false, true]) {
    const from = second ? start + flight : start;
    if (from >= 3.99) continue;
    const arc = second ? bounce : flight;
    const end = Math.min(4, from + arc);
    world.track(7, 'mesh', from, end, second ? 6 : 11, (t, u) => {
      const time = t - from;
      const radius = second ? foot + speed * 0.54 * time : r + speed * time;
      const y = size * 0.27 + 4.905 * time * (arc - time);
      return {
        p: polar(a, radius, y), r: spin.map(v => v * (t - start)), c, s: scale,
        a: second ? 1 - smooth(0.54, 1, u) : smooth(0, 0.086, u),
      };
    }, { mesh: model });
  }
  if (start + flight < 3.86 && size > 0.078) {
    const hit = start + flight, row = choice(2) * 4;
    world.track(7, 'sprite', hit, Math.min(4, hit + 0.59), 8, (t, u) => ({
      p: polar(a, foot + (t - hit) * speed * 0.26, 0.037 + u * 0.25),
      s: [size * (1.2 + u * 12.6), size * (1.4 + u * 5.21), 1],
      c: [1, 0.87, 0.73], a: 0.64 * pulse(u, 0.17, 0.29), frame: row + 3 * u,
    }));
  }
  const edge = range(0.09, 0.36);
  world.track(5, 'beam', start, Math.min(4, start + flight), 11, (t, u) => {
    const age = t - start;
    const y = 4.905 * age * (flight - age);
    return {
      p: polar(a, r + speed * age * 0.61, y * 0.49 + 0.12),
      q: polar(a, r + speed * age, y + 0.09),
      s: [edge * 0.54, edge * 1.83, 1], c: [0.98, 0.76, 0.51], frame: 15,
      a: 0.71 * pulse(u, 0.16, 0.52),
    };
  });
}

// The last entrained dust coasts while the pressure itself outruns the shot.
// A crosswind carries these isolated sheets into the gaps behind the ring.
for (let i = 0; i < 70; i++) {
  const a = tau * (i + rand()) / 70, patch = gust(a);
  const start = range(1.52, 2.94);
  const r = 0.87 * front(start) * surge(a, start);
  const size = range(2.1, 4.92) * (0.62 + patch);
  const lift = range(0.16, 1.62), rotation = range(-0.33, 0.27);
  const row = 4 * choice(2);
  world.track(4, 'sprite', start, 4, 16, (t, u) => {
    const age = t - start, k = 1 - Math.exp(-1.7 * age);
    const p = polar(a, r + 3.22 * k, 0.07 + lift * k);
    p[0] += 0.84 * age ** 2;
    return {
      p, s: [size * (0.61 + u * 1.3), size * (0.46 + 0.43 * u), 1],
      r: [0, 0, rotation + 0.34 * u], frame: row + 3 * u,
      c: [1.07, 0.93, 0.87], a: (0.24 + 0.28 * patch) * pulse(u, 0.41, 0.74),
    };
  });
}
world.save();
