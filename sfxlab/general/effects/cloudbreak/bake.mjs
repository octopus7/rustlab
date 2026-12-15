// Cloud Break. All distances are metres. The camera is below the storm.
import { World } from '../../tools/world.mjs';
import { filteredPng as png, rng, smooth, clamp, fbm, noise } from '../../tools/texture.mjs';

const { sin, cos, abs, exp, floor, sqrt, PI, hypot, max, min } = Math;
const tau = 2 * PI;
const file = name => new URL(name, import.meta.url);
const mix = (a, b, t) => a + (b - a) * t;
const add = (a, b, scale = 1) => a.map((x, i) => x + scale * b[i]);
const mul = (a, s) => a.map(x => x * s);
const unit = a => mul(a, 1 / hypot(...a));
const gauss = x => exp(-x * x);

// A periodic density field shared by the cumulus volumes. Each successive
// lattice adds sharper creases to the cells at the previous scale.
const N = 256, slice = N * N;
function billows() {
  const random = rng(5418);
  const field = new Float32Array(slice * N);
  const weight = new Float32Array(N);
  for (let step = 64, amp = 1; step >= 2; step >>= 1, amp *= .59) {
    const count = N / step, mask = count - 1;
    const lattice = Float32Array.from({ length: count ** 3 }, () => random() * 2 - 1);
    for (let i = 0; i < N; i++) weight[i] = smooth(0, step, i % step);
    let index = 0;
    for (let z = 0; z < N; z++) {
      const z0 = floor(z / step), z1 = (z0 + 1) & mask;
      for (let y = 0; y < N; y++) {
        const y0 = floor(y / step), y1 = (y0 + 1) & mask;
        const column = x => mix(
          mix(lattice[(z0 * count + y0) * count + x], lattice[(z0 * count + y1) * count + x], weight[y]),
          mix(lattice[(z1 * count + y0) * count + x], lattice[(z1 * count + y1) * count + x], weight[y]),
          weight[z]);
        for (let x = 0; x < count; x++) {
          const a = column(x), b = column((x + 1) & mask);
          for (let i = 0; i < step; i++) {
            const v = mix(a, b, weight[i]);
            field[index++] += amp * (abs(v) - .32 + v * .18);
          }
        }
      }
    }
  }
  // Bend the lattice along all three axes before taking any slices.
  // Periodic offsets keep neighbouring samples continuous after wrapping.
  const warped = new Float32Array(field.length);
  const bend = new Float32Array(slice);
  for (let y = 0; y < N; y++) {
    for (let x = 0; x < N; x++) {
      const a = tau * x / N, b = tau * y / N;
      bend[y * N + x] = 8.2 * sin(3*a + b) + 3.1 * sin(5*b - 2*a) + 1.49 * cos(8*a + 7*b);
    }
  }
  for (let z = 0; z < N; z++) {
    for (let y = 0; y < N; y++) {
      const shift = bend[y * N + z];
      for (let x = 0; x < N; x++) {
        const i = x + shift, j = y + bend[z * N + x], k = z + bend[x * N + y];
        const x0 = floor(i) & 255, x1 = (x0 + 1) & 255, w = i - floor(i);
        const y0 = (floor(j) & 255) * N, y1 = ((floor(j) + 1) & 255) * N;
        const z0 = (floor(k) & 255) * slice, z1 = ((floor(k) + 1) & 255) * slice;
        const row = p => mix(field[p + x0], field[p + x1], w);
        warped[z*slice + y*N + x] = mix(
          mix(row(z0 + y0), row(z0 + y1), j - floor(j)),
          mix(row(z1 + y0), row(z1 + y1), j - floor(j)), k - floor(k));
      }
    }
  }
  return warped;
}

// Render eight different clumps from back to front. Carry a sloping light
// ray through each slice to cast shadows onto the visible cloud underside.
function cloud(field, id) {
  const random = rng(612 + id), depth = 148;
  const density = new Float32Array(slice * depth).fill(-1000);
  const lit = new Float32Array(slice).fill(1);
  const rgba = new Float32Array(slice * 4);
  const ragged = id >= 6, strength = ragged ? 38 : 26;
  for (let i = 0; i < 24; i++) {
    const angle = random() * tau, dist = i ? 25 + 44 * random() : 0;
    const cx = N / 2 + dist * cos(angle), cy = N / 2 + dist * sin(angle) * .71;
    const cz = depth * .5 + (random() - .5) * 48;
    const radius = i ? 17 + random() * 31 - dist * .13 : 46;
    const span = radius + 25;
    for (let z = max(0, floor(cz - span)); z < min(depth, cz + span); z++) {
      for (let y = max(0, floor(cy - span)); y < min(N, cy + span); y++) {
        const d2 = (y - cy) ** 2 + (z - cz) ** 2;
        for (let x = max(0, floor(cx - span)); x < min(N, cx + span); x++) {
          const j = z * slice + y * N + x;
          density[j] = max(density[j], radius - sqrt(d2 + (x - cx) ** 2));
        }
      }
    }
  }
  const dx = floor(random() * N), dy = floor(random() * N), dz = floor(random() * N);
  const offset = id % 2 ? 1 : -1;
  const scatter = new Float32Array(slice * depth);
  const bounce = new Float32Array(N * depth).fill(1);
  for (let y = 1; y < N - 1; y++) {
    for (let z = 0; z < depth; z++) {
      const base = ((z + dz) & 255) * slice + ((y + dy) & 255) * N;
      for (let x = 1; x < N - 1; x++) {
        const j = z * slice + y * N + x, h = z * N + x;
        const dist = density[j] + strength * field[base + ((x + dx) & 255)];
        density[j] = smooth(-6, 13, dist) * (ragged ? .072 : .145);
        const side = z === depth - 1 ? 1 : mix(bounce[h + N], bounce[h + N - offset], .73);
        scatter[j] = mix(bounce[h - offset], side, .89);
        bounce[h] = scatter[j] * (1 - density[j] * .53);
      }
    }
  }
  for (let z = 0; z < depth; z++) {
    for (let y = N - 2; y > 0; y--) {
      for (let x = 1; x < N - 1; x++) {
        const i = y * N + x, k = i * 4, j = z * slice + i;
        const shadow = mix(lit[i - N], lit[i - N + offset], .38);
        const optical = density[j];
        lit[i] = shadow * (1 - optical * .72);
        if (!optical) continue;
        const direct = .53 * shadow + .08 * (1 - rgba[k + 3]);
        const sky = .41 + .27 * (1 - y / N) + 2.7 * scatter[j];
        rgba[k] = mix(rgba[k], .088 * sky + direct, optical);
        rgba[k + 1] = mix(rgba[k + 1], .123 * sky + direct * .97, optical);
        rgba[k + 2] = mix(rgba[k + 2], .18 * sky + direct * .9, optical);
        rgba[k + 3] = mix(rgba[k + 3], 1, optical);
      }
    }
  }
  return rgba;
}

function atlas() {
  const field = billows();
  const clouds = Array.from({ length: 8 }, (_, i) => cloud(field, i));
  png(file('sprite.png'), N * 4, N * 4, (u, v, ix, iy) => {
    const tile = floor(u * 4) + floor(v * 4) * 4;
    const s = (ix % N + .5) / N, h = (iy % N + .5) / N;
    const x = 2 * s - 1, y = 2 * h - 1, r = hypot(x, y);
    const margin = smooth(.972, .87, max(abs(x), abs(y)));
    if (tile < 8) {
      const p = clouds[tile], i = (iy % N * N + ix % N) * 4;
      const a = max(.00001, p[i + 3]);
      return [p[i] / a, p[i + 1] / a, p[i + 2] / a, a * smooth(.98, .8, r)];
    }
    if (tile < 12) {
      const bend = fbm(s, h, 4, 5, tile + 23) - .5;
      const t = y + .26 * bend;
      const streaks = fbm(s * .51, t + .13 * bend, 12, 5, tile);
      const tufts = fbm(s * .68, t, 8, 5, 6 * tile);
      const ribbon = 1 - abs(t) - s * .4 + (streaks - .53) * 1.8 + (tufts - .53) * .92;
      const ends = smooth(0, .21, s) * (1 - smooth(.27, 1, s));
      if (tile < 10) {
        const heat = smooth(.16, 1.1, ribbon);
        return [1, .24 + .76 * heat, .09 + .85 * heat ** 2, ends * margin * heat];
      }
      const a = smooth(.08, .7, ribbon) * smooth(.33, .63, streaks);
      return [.75 + .25 * a, .85 + .15 * a, 1, a * ends * margin];
    }
    if (tile === 12) return [1, 1, 1, (gauss(2.36 * r) * .64 + gauss(5 * r) * .36) * margin];
    if (tile === 13) return [1, 1, 1, (gauss(5 * y) * gauss(2 * x) + .26 * gauss(2 * r)) * margin];
    if (tile === 14) {
      const light = .21 + .79 * smooth(.39, .66, fbm(s * .02, h, 14, 5, 8));
      return [1, .98, .92, margin * light * gauss(y * 1.8) * (1 - s) ** 1.4];
    }
    const sky = smooth(.96, .34, r);
    return [1, 1, 1, sky * (.86 + .14 * fbm(s, h, 5, 4, 32))];
  });
}

function surface() {
  // The first two channels are also used as erosion noise in the storm.
  png(file('surface.png'), 512, 512, (u, v) => {
    const fog = fbm(u, v, 6, 7, 53);
    const grain = fbm(u, v, 21, 5, 62);
    const x = (u + (fog - .5) * .082 + grain * .016) * 9;
    const y = (v + fbm(v, u, 6, 6, 36) * .088 + grain * .015) * 9;
    let first = 4, second = 4;
    for (let j = floor(y) - 1; j <= floor(y) + 1; j++) {
      for (let i = floor(x) - 1; i <= floor(x) + 1; i++) {
        const d = hypot(x - i - noise(i / 9, j / 9, 9, 5), y - j - noise(i / 9, j / 9, 9, 7));
        if (d < first) { second = first; first = d; }
        else if (d < second) second = d;
      }
    }
    const edge = second - first;
    const fissure = (1 - smooth(.002, .1, edge)) * smooth(.28, .62, grain);
    return [fog, grain, .78 - .47 * first + (grain - .5) * 1.5, fissure];
  });
}

if (!process.argv.includes('--motion-only')) {
  atlas();
  surface();
}

const w = new World(import.meta.url, {
  title: 'Cloud Break',
  description: 'A tumbling meteor tears through a storm. Sunlight spills through the rolling cloud wall as the wake peels away.',
  channels: 'R cloud mass / G fine turbulence / B basalt relief / A incandescent fissures',
  accent: [.66, .84, 1],
  atlas: [4, 4],
  layers: ['Overcast', 'Cloud wall', 'Pressure wave', 'Sun shafts', 'Meteor', 'Plasma', 'Wake', 'Cinders'],
  curve: [[0, 1], [4, 1]],
});
const random = rng(9581);
const range = (lo, hi) => mix(lo, hi, random());
const sign = () => random() < .5 ? -1 : 1;
const C = [-23, 138, 0], hit = .72;
const flight = [40, -65, 13], F = unit(flight);
const across = unit([65, 40, 0]);
const side = [-F[2] * across[1], F[2] * across[0], F[0] * across[1] - F[1] * across[0]];
const axis = a => add(mul(across, cos(a)), side, sin(a));
const meteor = t => add(add(C, flight, t - hit), [0, -3.4, 0], (t - hit) ** 2);
const radius = t => 74 * (1 - exp(-1.31 * max(0, t - hit + .075)));
const pulse = t => gauss((t - hit - .07) / .29);
const sunlight = t => smooth(.72, 1.38, t) * (1 - .32 * smooth(2.5, 4, t));
const radial = (a, r, h) => add(C, [cos(a) * r, h, sin(a) * r]);
const track = (...args) => w.track(...args);
const glow = { add: true };

w.camera(t => {
  const pan = smooth(.1, 2.4, t) - .66 * smooth(2.52, 4.24, t);
  const jolt = gauss((t - .84) / .16) + .55 * gauss((t - 2.38) / .28);
  return {
    eye: [-4 + 1.3 * t, 4 + .16 * t, 99 - 1.6 * t],
    aim: [-13 + 20 * pan + jolt * sin(33 * t), 131 - 43 * pan + 7 * gauss((t - 1.63) / .42) + 1.5 * jolt * sin(48 * t), 0],
    fov: 46 + 9 * smooth(.5, 2.34, t) - 4 * smooth(2.53, 4, t),
    roll: -.07 + .107 * pan + .009 * jolt * sin(29 * t),
  };
});

// Parametric annuli for the overcast, outgoing condensation wave and bow.
function ring(segments, rows, point) {
  const vertices = [], uv = [], faces = [];
  for (let i = 0; i <= segments; i++) {
    for (let j = 0; j <= rows; j++) {
      const u = i / segments, v = j / rows;
      const p = point(u * tau, v);
      vertices.push(p.map(x => +x.toFixed(5)));
      uv.push([u, v]);
      if (i && j) {
        const a = i * (rows + 1) + j, b = a - rows - 1;
        faces.push([b - 1, a - 1, b], [a - 1, a, b]);
      }
    }
  }
  return w.mesh(vertices, faces, uv);
}

const shelf = ring(92, 26, (a, v) => {
  const r = .1 + 429 * v ** 1.52, x = r * cos(a), z = r * sin(a);
  const drop = 160 * smooth(299, 438, r);
  return [x, 13 * (fbm(x / 370, z / 370, 5, 4, 2) - .5) - .042 * r - drop, z];
});
track(0, 'mesh', 0, 4, 60, t => ({
  p: add(C, [-11, 65, -46]), fx: [1, 1.47 * radius(t), pulse(t), sunlight(t)],
}), { mesh: shelf, transparent: true });

// Far cloudbanks. Near ones are in silhouette against the expanding wall.
for (let band = 0; band < 3; band++) {
  const count = 25 + band * 5;
  for (let i = 0; i < count; i++) {
    const a = (i + range(-.38, .38)) * tau / count;
    const r = 97 + band * 66 + range(-14, 18);
    if (r * sin(a) > 100 || abs(r * cos(a)) > 233) continue;
    const h = range(-19, 3) - r * .052 - (band === 0 ? 13 : 0);
    const width = range(61, 106) + band * 17;
    const angle = .46 * cos(a) + range(-.64, .64), spin = range(-.033, .033);
    const frame = floor(random() * 8), k = range(.16, .44);
    const color = mul([.62, .74, .96], k);
    track(0, 'sprite', 0, 4, 16, t => {
      const blast = max(0, t - hit), shock = gauss((r - 111 * blast) / 32);
      return {
        p: add(radial(a, r + (band === 0 ? 23 : 0) + 2.5 * shock, h - 2.8 * shock), [1.13, 0, -.78], t),
        s: [width, width * .65, 1], r: [0, 0, angle + spin * t], frame,
        c: add(color, [.23, .29, .38], shock * exp(-blast)),
      };
    });
  }
}

// Low anvils along the far edge of the storm, visible on a wider lens.
const anvil = rng(7715);
for (let i = 0; i < 29; i++) {
  const x = -310 + 22 * i + 15 * anvil();
  const z = -178 - 67 * anvil() + .0011 * x*x;
  const height = 57 + 41 * anvil(), k = .15 + .22 * anvil();
  const frame = floor(8 * anvil()), size = 105 + 85 * anvil();
  const tilt = (anvil() - .5) * .67;
  track(0, 'sprite', 0, 4, 1, t => ({
    p: [x + 1.58*t, height, z], frame, c: mul([.77, .82, 1], k),
    s: [size, size * .63, 1], r: [0, 0, tilt + .014 * t],
  }));
}

// Folds in the ceiling bunch against the wall as the front runs outward.
const folds = rng(724);
for (let i = 0; i < 53; i++) {
  const a = tau * (i / 53 + .013 * folds()), r = 37 + 38 * folds();
  const h = 4 + 10 * folds(), k = .17 + .26 * folds();
  const width = 54 + 26 * folds(), frame = floor(folds() * 8);
  const turn = folds() * 1.2 - .6;
  track(0, 'sprite', 0, 4, 23, t => {
    const u = radius(t) / 74;
    const pos = radial(a + .13 * u, r + u * (109 - .57 * r), h - 8 * u);
    return {
      p: add(pos, [.42, 0, -.91], t), s: [width, width * .78, 1], frame,
      r: [0, 0, a + PI / 2 + turn * (1 + u)], a: .94,
      c: add(mul([.68, .78, .94], k), [1.34, .64, .14], pulse(t) * .62),
    };
  });
}

// The pressure front strips the hanging underside off the thicker shelf.
for (let i = 0; i < 38; i++) {
  const a = (i + folds() * .8) * tau / 38, r = 74 + 19 * folds();
  const h = -12 + 18 * folds(), k = .16 + .27 * folds();
  const size = 66 + 28 * folds(), frame = floor(folds() * 8);
  const turn = (folds() - .5) * 1.65, end = 1.44 + .21 * folds();
  track(0, 'sprite', 0, end, 16, t => {
    const u = smooth(.77, end, t);
    return {
      p: radial(a + .059 * u, r + 19 * u, h - 4 * u + .32 * t),
      s: [size, size * .62, 1], r: [0, 0, turn * (1 + .33 * u)], frame,
      c: add(mul([.68, .78, .97], k), [.47, .22, .12], pulse(t - .12)),
      a: .95 * (1 - smooth(.89, end, t)),
    };
  });
}

// These five clouds part first as the hot leading edge reaches the deck.
for (let i = 0; i < 5; i++) {
  const a = tau * i / 5;
  track(0, 'sprite', 0, 1.22, 22, t => {
    const u = smooth(.51, 1.24, t);
    return {
      p: radial(a, 16 + 32 * u, -8 - 9 * u), s: [62 - 24 * u, 53 - 23 * u, 1],
      r: [0, 0, a + PI / 2 + u * .8], a: 1 - smooth(.65, 1.17, t),
      c: add([.21, .25, .31], [1.16, .55, .15], pulse(t)), frame: i,
    };
  });
}

// Tiers roll over one another while the leading edge sheds small curls.
for (let band = 0; band < 3; band++) {
  const count = [28, 43, 62][band];
  for (let i = 0; i < count; i++) {
    const a = (i + range(-.32, .32)) * tau / count;
    const width = range(.77, 1.29) * [53, 31, 15][band];
    const h = [-6, -11, -14][band] + range(-5, 5);
    const offset = [21, 8, 2][band] + range(-4, 4);
    const jitter = range(-.05, .05), drift = range(-.051, .09);
    const phase = random() * tau, speed = range(1.1, 2.26);
    const spin = sign() * range(.15, .52), frame = floor(random() * 8);
    const k = range(.68, 1.31), light = .77 - .25 * cos(a) - .15 * sin(a);
    const start = .38 + band * .14 + jitter;
    track(1, 'sprite', start, 4, 30, t => {
      const dt = t - start, roll = phase + speed * dt, u = smooth(0, .84, dt);
      const theta = a + drift * dt + .048 * sin(roll);
      const r = radius(t + jitter) + offset + 3.9 * sin(roll);
      const sz = width * (.37 + .68 * u) * (1 + .085 * sin(roll));
      const c = mul([.89, .97, 1.12], k * light * (.42 + (band + 1) * .21 * sunlight(t)));
      return {
        p: radial(theta, r, h - 4.4 * cos(roll) - 6 * pulse(t)),
        s: [sz, sz * (.67 + .12 * sin(roll)), 1],
        r: [0, 0, theta + PI / 2 + spin * (dt - .74)], frame,
        a: smooth(0, .36, dt) * (band === 2 ? .82 : .99),
        c: add(c, [1.57, .78, .25], pulse(t) * k),
      };
    });
  }
}

const wave = ring(137, 5, (a, v) => {
  const r = .83 + .22 * v + .011 * sin(a * 12);
  return [cos(a) * r, .027 * sin(a * 9) + .044 * sin(v * PI), sin(a) * r];
});
for (const lag of [0, .18]) {
  const start = hit + lag;
  track(2, 'mesh', start, start + 1.66, 24, (t, u) => ({
    p: [-14.4, 77 - 10 * u, 34], s: 8 + 132 * u * (1.31 - .31 * u),
    c: [.83, .91, 1.04], a: (.54 - lag * 1.6) * smooth(0, .08, u) * (1 - u) ** 1.8,
    fx: [2, u, 0, 0],
  }), { mesh: wave, add: true });
}

// Light in the opening is high in the atmosphere. The shafts terminate
// below the bank, with enough parallax to see the shadow travel over it.
track(3, 'sprite', .55, 4, 20, t => ({
  p: [-44, 255, -85], s: [373, 299, 1], frame: 15,
  c: [.19, .59, 1.24], a: sunlight(t),
}), glow);
track(3, 'sprite', .62, 4, 22, t => ({
  p: [-92, 255, -62], s: [134, 130, 1], frame: 12,
  c: [2.28, 2.12, 1.82], a: sunlight(t),
}), glow);
track(3, 'sprite', .72, 4, 22, t => ({
  p: [-92, 255, -62], s: 41, frame: 12,
  c: [8.2, 7.7, 6.6], a: sunlight(t),
}), glow);
for (let i = 0; i < 14; i++) {
  const start = range(.76, 1.29), width = range(3, 24);
  const pos = radial(range(2.25, 3.46), range(17, 47), range(-5, 4));
  const dir = mul([.44, -.83, .24], range(65, 137)), strength = range(.08, .34);
  track(3, 'beam', start, 4, 12, t => ({
    p: pos, q: add(pos, dir, .82 + .11 * t), s: [width, width * 2, 1],
    a: strength * sunlight(t) * smooth(start, start + .75, t),
    c: [1.25, 1.05, .81], frame: 14,
  }), glow);
}

// Subdivide an octahedron, cut away faces and pit the remaining crust.
function boulder(levels) {
  const vertices = [[0, 1, 0], [0, -1, 0], [1, 0, 0], [0, 0, 1], [-1, 0, 0], [0, 0, -1]];
  const faces = [], mids = new Map();
  function middle(a, b) {
    const key = min(a, b) * 10000 + max(a, b);
    if (!mids.has(key)) {
      const point = add(mul(vertices[a], range(.81, 1.2)), vertices[b]);
      mids.set(key, vertices.push(unit(point)) - 1);
    }
    return mids.get(key);
  }
  function split(a, b, c, n) {
    if (!n) return faces.push([a, b, c]);
    const x = middle(a, b), y = middle(b, c), z = middle(a, c);
    split(a, x, z, n - 1);
    split(x, b, y, n - 1);
    split(z, y, c, n - 1);
    split(x, y, z, n - 1);
  }
  for (let i = 0; i < 4; i++) {
    split(0, 2 + (i + 1) % 4, i + 2, levels);
    split(1, i + 2, 2 + (i + 1) % 4, levels);
  }
  const pits = Array.from({ length: 13 }, () => ({
    p: unit([random() - .5, random() - .5, random() - .5]), r: range(.09, .33),
  }));
  return w.mesh(vertices.map(([x, y, z]) => {
    let r = .97 + range(-.036, .036) + .077 * sin(6 * x + 3 * z) * sin(5 * y + z);
    for (const pit of pits) {
      const dist = hypot(x - pit.p[0], y - pit.p[1], z - pit.p[2]) / pit.r;
      r += pit.r * (.13 * gauss((dist - 1) * 5) - .62 * gauss(1.35 * dist));
    }
    r = min(r, .82 / max(.01, x * .7 - .65 * y + z * .39), .79 / max(.01, y * .53 - z * .9));
    return mul([x, y, z], r).map(a => +a.toFixed(5));
  }), faces);
}
const mass = boulder(4), chip = boulder(1);
const ignite = t => smooth(.27, .84, t);
const tumble = t => [.55 * t, 1.25 - .75 * t, -.68 + .29 * t];
track(4, 'mesh', .16, 2.81, 42, t => ({
  p: meteor(t), r: tumble(t), s: [14.8, 16.4, 13.5], fx: [0, ignite(t), 0, 0],
}), { mesh: mass });

const bow = ring(95, 11, (a, u) => {
  const r = .01 + 22.6 * u;
  return add(mul(axis(a), r), F, 18.2 - 37 * u ** 2.75 + .49 * sin(a * 17) * u);
});
track(5, 'mesh', .45, 2.81, 42, t => ({
  p: meteor(t), a: ignite(t), fx: [3, 0, 0, 0],
}), { mesh: bow, add: true });

// The light diffusing through the unbroken ceiling precedes the meteor.
track(5, 'sprite', 0, 1.27, 32, t => ({
  p: add(C, [0, -24, 0]), s: 58 + 81 * t, frame: 12,
  c: [2.35, .84, .17], a: gauss((t - .6) / .29),
}), glow);
track(5, 'sprite', .4, 2.86, 44, t => ({
  p: add(meteor(t), F, -7), s: 93, c: [1.52, .33, .045], a: ignite(t), frame: 12,
}), glow);
track(5, 'sprite', .49, 2.86, 44, t => ({
  p: add(meteor(t), F, 14.9), s: 54, c: [1.01, .25, .041], a: ignite(t), frame: 12,
}), glow);

// Ablation streamers hug the perimeter. Their roots move only a few
// metres while turbulent fluctuations change the length of the wake.
for (let i = 0; i < 57; i++) {
  const a = (i + random()) * tau / 57;
  const root = axis(a), length = range(23, 66), phase = random() * tau;
  const width = range(2.9, 8.3), speed = range(6, 14);
  const hot = random() > .31;
  const color = hot ? [2.4, .81, .12] : [1.2, .17, .035];
  const front = smooth(.02, .39, .66 * root[2] - .67 * root[1] - .24 * root[0]);
  track(5, 'beam', .49, 2.84, 52, t => {
    const flicker = sin(speed * t + phase), span = length * (1 + .21 * flicker);
    return {
      p: add(add(meteor(t), root, 12 + flicker), F, 14),
      q: add(add(meteor(t), axis(a + .24 * sin(phase + speed * t * .67)), 23 + 4 * flicker), F, -span * ignite(t)),
      s: [width, width * .54, 1], a: (.72 + .26 * flicker) * (1 - .955 * front) * ignite(t), c: color, frame: 8 + (i % 2),
    };
  }, glow);
}

// A wake particle starts just outside the body at the speed of the
// surrounding gas. Drag slows it down as it curls outward and cools.
for (let i = 0; i < 228; i++) {
  const start = range(.46, 2.63), life = range(1.35, 3.22);
  const angle = random() * tau, r = range(3, 15);
  const pos = add(meteor(start), axis(angle), r);
  const size = range(9, 24), roll = range(-1.26, 1.26), rate = range(-1.08, 1.08);
  const frame = floor(random() * 8), k = range(.46, 1);
  const drift = range(.36, .75), cold = i % 3 === 0;
  const ash = cold ? [.54, .56, .62] : [.255, .23, .248];
  track(6, 'sprite', start, min(4, start + life), 17, t => {
    const dt = t - start, u = dt / life, ease = 1 - exp(-dt * 3);
    const offset = add(mul(flight, .18 * ease * drift), axis(angle + rate * dt * .38), 12 * ease * drift);
    const burn = exp(-dt * (cold ? 6.1 : 4.3));
    return {
      p: add(add(pos, offset), [5.1, 2.42, -1.03], dt),
      s: size * (.5 + .58 * ease + .73 * u), r: [0, 0, roll + rate * dt], frame,
      c: add(mul(ash, k), [3.62, .95, .15], burn),
      a: .83 * smooth(0, .15, dt) * (1 - smooth(.33, 1, u)) * ignite(t),
    };
  });
}
for (let i = 0; i < 77; i++) {
  const start = range(.7, 2.58), life = range(.52, 1.58), phase = random() * tau;
  const width = range(2.1, 7.8), len = range(15, 39);
  const pos = add(meteor(start), axis(phase), range(13, 22));
  const velocity = mul(axis(phase), range(1, 8));
  const hot = i % 3 === 0;
  track(6, 'beam', start, min(4, start + life), 10, t => {
    const dt = t - start, u = clamp(dt / life);
    const p = add(add(pos, velocity, dt), flight, .21 * (1 - exp(-2 * dt)));
    return {
      p, q: add(add(p, F, -len), axis(phase + dt), 8 * u),
      s: [width * (1 + u), width * 1.6, 1], frame: (hot ? 8 : 10) + i % 2,
      c: hot ? [1.91, .39, .055] : [.57, .68, .77],
      a: smooth(0, .15, dt) * (1 - u) * (hot ? .82 : .33),
    };
  }, glow);
}

// Incandescent fragments overtake the cooling vapour during the tail.
for (let i = 0; i < 349; i++) {
  const start = range(.59, 2.38), a = random() * tau, heavy = i < 41;
  const life = heavy ? range(1.22, 2.47) : range(.42, 1.81);
  const pos = add(meteor(start), axis(a), range(10.3, 15.2));
  const speed = add(mul(flight, range(.26, .69)), axis(a), range(6, 32));
  const size = heavy ? range(.46, 1.72) : range(.1, .61);
  const spin = range(-4.8, 5.2);
  const spot = dt => add(add(pos, speed, dt), [0, -6.63, 0], dt ** 2);
  const end = min(4, start + life);
  if (heavy) {
    track(7, 'mesh', start, end, 12, t => {
      const u = (t - start) / life;
      return {
        p: spot(t - start), r: [t * spin, spin, -.88 * spin * t], s: [size, size * 1.6, size * .72],
        fx: [0, 1 - u, 0, 0], a: 1 - smooth(.74, 1, u),
      };
    }, { mesh: chip });
  }
  track(7, 'beam', start, end, 10, t => {
    const dt = t - start, u = dt / life;
    return {
      p: spot(dt + .017), q: spot(dt - size * .14), s: [size * 1.9, size, 1],
      c: [7.66, 2.12 - 1.54 * u, .26 - .21 * u], frame: heavy ? 9 : 13,
      a: smooth(0, .086, dt) * (1 - smooth(.12, .99, u)),
    };
  }, glow);
}
w.save();
