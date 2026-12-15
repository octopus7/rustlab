import { World } from '../../tools/world.mjs';
import { filteredPng as png, fbm, noise, rng, smooth, clamp } from '../../tools/texture.mjs';

// The atlas stores straight, linear radiance. Each row is an evolving volume.
// The final row supplies lighter wisps, a broad penumbra and a dense contact.
const side = 320, slices = 100;
const file = name => new URL(name, import.meta.url);
const tau = 2 * Math.PI;

function vortices(u, v) {
  const x = u + 0.24 * (fbm(u, v, 4, 5, 57) - 0.5);
  const y = v + 0.23 * (fbm(u, v, 4, 5, 45) - 0.5);
  const shear = fbm(x, y, 5, 6, 311) - 0.5;
  const body = fbm(x - shear * 0.13, y + shear * 0.16, 6, 6, 97);
  const fray = fbm(x + shear * 0.05, y - shear * 0.07, 29, 4, 33);
  return [clamp(body * 1.5 - 0.25), clamp(0.5 + shear * 1.8), fray,
    smooth(0.21, 0.76, body + (fray - 0.5) * 0.45)];
}

// Scalar turbulence on a periodic lattice. Reuse the same field as the smoke
// advects so recognizable eddies survive interpolation between stages.
const hash = rng(0x739cc);
const lattice = Float32Array.from({ length: 64 ** 3 }, () => hash() * 2 - 1);
function sample(u, v, w) {
  const x = Math.floor(u), y = Math.floor(v), z = Math.floor(w);
  const i = x & 63, j = (y & 63) << 6, k = (z & 63) << 12;
  const l = (x + 1) & 63, m = ((y + 1) & 63) << 6, n = ((z + 1) & 63) << 12;
  const a = u - x, b = v - y, c = w - z;
  const p = a * a * (3 - 2 * a), q = b * b * (3 - 2 * b), r = c * c * (3 - 2 * c);
  return (1 - r) * (
    (1 - q) * (lattice[i+j+k] * (1 - p) + lattice[l+j+k] * p)
    + q * (lattice[i+m+k] * (1 - p) + lattice[l+m+k] * p))
    + r * (
    (1 - q) * (lattice[i+j+n] * (1 - p) + lattice[l+j+n] * p)
    + q * (lattice[i+m+n] * (1 - p) + lattice[l+m+n] * p));
}

function volume(row, phase) {
  const output = new Float32Array(side * side * 4);
  const air = new Float32Array(side * slices);
  const sky = new Float32Array(side * slices);
  const previous = new Float32Array(side * slices);
  const seed = 13.55 * row + 1.3;
  const spin = row % 2 === 0 ? -1 : 1;
  const erosion = row === 3 ? 0.09 : 0;
  for (let j = 0; j < side; j++) {
    const y = 2 * (j + 0.5) / side - 1;
    previous.set(air);
    for (let k = 0; k < slices; k++) {
      const z = 2 * (k + 0.5) / slices - 1;
      for (let i = 0; i < side; i++) {
        const x = 2 * (i + 0.5) / side - 1;
        const index = k * side + i;
        // Propagate optical depth from the light at upper left, behind the
        // volume. Resampling the preceding slice adds a soft penumbra.
        const sunlight = i > 0 && k < slices - 1
          ? previous[index - 1] * 0.80 + previous[index - 1 + side] * 0.20 : 0;
        air[index] = sunlight;
        const d2 = x*x + y*y + z*z;
        if (d2 > 0.96) continue;

        // Differential rotation carries the core ahead of the visible edges.
        const angle = spin * (phase * 1.65 - 0.4) * (1 - d2) ** 2;
        const ca = Math.cos(angle), sa = Math.sin(angle);
        const a = x * ca + y * sa;
        const b = y * ca - x * sa + phase * (0.08 + 0.06 * z);
        const c = z + spin * a * phase * 0.12;
        const u = 2.4 * a + seed, v = 2.4 * b + 7.2, w = 2.4 * c + 5.7;
        const wx = sample(u, v, w), wy = sample(v, w, u), wz = sample(w, u, v);
        const p = a + 0.183 * wx + 0.063 * sample(u * 3.5, w * 3.5, v * 3.5);
        const q = b + 0.183 * wy + 0.063 * sample(v * 3.5, u * 3.5, w * 3.5);
        const r = c + 0.183 * wz + 0.063 * sample(w * 3.5, v * 3.5, u * 3.5);
        const swirl = sample(4.6*p + seed, 4.6*q, 4.6*r + phase*0.27);
        const f = (p * 0.8 + q * 0.6) * 9.1 + seed;
        const g = (q * 0.8 - p * 0.6) * 9.1 + swirl * 0.47;
        const h = r * 9.1;
        const fringe = sample(f, g, h) + 0.62 * sample(2.05*g, 2.05*h, 2.05*f)
          + 0.39 * sample(4.16*h, 4.16*f, 4.16*g) + 0.21 * sample(8.3*f, 8.3*h, 8.3*g);
        const folds = 0.32 - Math.abs(sample(11.3 * a + wx, 11.3 * b + wy, 11.3 * c + wz));
        const distance = Math.sqrt((p*p + q*q + r*r) * 0.64 + d2 * 0.36);
        const core = 0.61 - erosion - distance + 0.17 * swirl + 0.105 * fringe + 0.128 * folds;
        const density = smooth(-0.068, 0.134, core) * (1 - smooth(0.58, 0.92, d2));
        if (density === 0) continue;

        const depth = density * (row === 3 ? 8 : 21) / slices;
        const direct = Math.exp(-sunlight - 0.5 * depth);
        const diffuse = Math.exp(-0.26 * sky[index]);
        const bounced = Math.exp(-sunlight * 0.20);
        sky[index] += depth * slices / side;
        air[index] += depth * slices / side * 1.56;

        // Front-to-back integration. Broad blue skylight shapes the dark
        // lobes. Warm transmitted light catches the thin, sun-facing curls.
        const pix = (j * side + i) * 4;
        const alpha = (1 - output[pix + 3]) * (1 - Math.exp(-depth));
        const low = 0.93 - y * 0.33;
        output[pix]     += alpha * (0.018 + 0.09 * diffuse * low + 0.135 * bounced + 0.73 * direct);
        output[pix + 1] += alpha * (0.027 + 0.13 * diffuse * low + 0.134 * bounced + 0.56 * direct);
        output[pix + 2] += alpha * (0.047 + 0.20 * diffuse * low + 0.126 * bounced + 0.37 * direct);
        output[pix + 3] += alpha;
      }
    }
    for (let i = 0; i < side; i++) {
      const pix = (j * side + i) * 4;
      const alpha = output[pix + 3];
      if (alpha > 0) {
        for (let ch = 0; ch < 3; ch++) output[pix + ch] /= alpha;
      }
    }
  }
  return output;
}

function textures() {
  png(file('surface.png'), 512, 512, vortices);
  const clouds = Array.from({ length: 16 }, (_, i) => volume(i >> 2, (i % 4) / 3));
  png(file('sprite.png'), 4 * side, 5 * side, (_, __, i, j) => {
    const frame = Math.floor(j / side) * 4 + Math.floor(i / side);
    const pos = (j % side * side + i % side) * 4;
    if (frame < 16) return clouds[frame].subarray(pos, pos + 4);
    const x = 2 * (i % side + 0.5) / side - 1;
    const y = 2 * (j % side + 0.5) / side - 1;
    const r = x * x + y * y;
    const edge = 1 - smooth(0.25, 0.91, r);
    if (frame >= 18) {
      const shadow = Math.exp(-(frame === 18 ? 3.7 : 2.1) * r);
      return [1, 1, 1, edge * shadow];
    }
    const [body, curl, fray] = vortices(x * 0.48 + frame, y * 0.39 + frame * 0.15);
    const d = y + 0.31 * Math.sin(x * 3.7 + frame) + (curl - 0.5) * 0.46;
    const plume = Math.exp(-5 * d * d - 2 * x * x);
    const alpha = smooth(0.18, 0.8, body + (fray - 0.5) * 0.34) * plume * edge;
    const l = 0.33 + 0.33 * body - 0.26 * y + 0.12 * (noise(x, y, 22, 6) - 0.5);
    return [l, l * 1.02, l * 1.12, alpha];
  });
}

if (!process.argv.includes('--motion-only')) textures();

const world = new World(import.meta.url, {
  title: 'Smoke Screen',
  description: 'Dense smoke rolls along the ground. A crosswind pulls the rising curls apart and clears the view.',
  channels: 'R density / G curl / B fine turbulence / A eroded coverage',
  accent: [0.686, 0.761, 0.824],
  atlas: [4, 5],
  layers: ['Ground shadow', 'Smoke bank', 'Rising curls', 'Rolling edge', 'Wind shear', 'Ground mist'],
  curve: [[0, 0], [0.12, 1], [3.27, 1], [3.65, 0.72], [4, 0]],
});
const rand = rng(0xc45b3);
const range = (lo, hi) => lo + (hi - lo) * rand();
const choice = n => Math.floor(rand() * n);
const wind = t => 0.36 * t + 0.25 * t * t;
const spread = t => 1 - Math.exp(-1.5 * Math.max(0, t));
const lean = t => 0.05 + 0.052 * smooth(0.46, 3.21, t);
const black = [0.004, 0.008, 0.018];
const flat = [-Math.PI / 2, 0, 0];
const life = (u, rise, fall) => smooth(0, rise, u) * (1 - smooth(fall, 1, u));

// Follow only a fraction of the wind. Track the gentle forward lean of the
// bank so overlapping rolls retain their depth order throughout the shot.
world.camera(t => {
  const x = -1.16 + 0.45 * spread(t) + 0.75 * wind(t);
  const y = 0.82 + 1.74 * spread(t) + t * 0.04;
  const distance = 10.1 + 3.85 * spread(t);
  return {
    eye: [x, y - lean(t) * distance, distance], aim: [x, y, 0],
    fov: 40.5 - t * 0.18,
  };
});

// The low, broad shadow drifts farther than the dense contact under each roll.
for (const [x, z, width, depth] of [[0.1, 0.2, 18, 10], [1.1, 0.8, 14, 11], [2.1, 0.3, 15, 7]]) {
  world.track(0, 'plane', 0, 4, 28, (t, u) => {
    const k = 0.05 + spread(t);
    return {
      p: [-1.15 + wind(t) + x * k, 0.018, z * k],
      s: [width * k, depth * k, 1], r: flat, c: black,
      a: 0.56 * life(u, 0.14, 0.62), frame: 19,
    };
  });
}

// Each roll is born into a fast sideways current that loses momentum as it
// entrains air. Aloft, buoyancy and wind take over from the initial impulse.
function roll(layer, start, end, x, y, z, span, height, amount, brightness, row) {
  const spin = (x < 0 ? 1 : -1) * range(0.37, 1.05);
  const rotation = range(-0.28, 0.28) - 0.38 * spin;
  const phase = range(0, tau), offset = range(0, 0.6);
  const lift = range(0.25, 0.52) * Math.min(y, 2.19);
  const shear = range(0.07, 0.28) * y;
  const velocity = range(1.4, 2.25) * (layer === 3 ? 0.88 : 1);
  const born = spread(start);
  const contact = layer !== 2;
  const onset = range(0.06, 0.14);
  const thinning = range(0.39, 0.62);
  const sampleRoll = (t, u) => {
    const age = t - start;
    const jet = 1 - Math.exp(-velocity * age);
    const k = jet + (1 - jet) * born * 0.71;
    const curl = 2.28 * jet + 1.95 * u;
    const aloft = smooth(0.18, 1, u);
    const scale = 0.08 + 0.91 * jet + 0.4 * u;
    const cx = -1.15 + x * k + wind(t) + shear * age
      - Math.sign(x) * 0.31 * Math.sin(curl) * jet;
    const cy = 0.05 + y * k + lift * aloft
      + (0.13 * Math.sin(curl + phase) + 0.18 * (1 - Math.cos(curl))) * jet;
    const cz = z * spread(t) + lean(t) * cy;
    const sx = span * scale * (1 + 0.29 * aloft);
    const sy = height * scale;
    const light = brightness * (0.88 + 0.24 * jet + 0.38 * aloft);
    return {
      p: [cx, cy, cz], s: [sx, sy, 1],
      c: [light, light * 1.035, light * 1.06],
      r: [0, 0, rotation + spin * (0.6 * jet + 0.5 * u)],
      frame: 4 * row + offset + (3 - offset) * (0.38 * jet + 0.62 * u),
      a: amount * life(u, onset, thinning),
    };
  };
  world.track(layer, 'sprite', start, end, 29, sampleRoll);
  if (contact) {
    world.track(0, 'plane', start, end, 15, (t, u) => {
      const { p, s, a } = sampleRoll(t, u);
      return {
        p: [p[0] + 0.14, 0.021, p[2] + 0.12],
        s: [1.24 * s[0], 0.86 * s[0], 1], c: black, r: flat,
        a: 0.51 * a, frame: 18,
      };
    });
  }
}

// Stagger large, backlit masses in depth. A crest on the upwind side breaks
// the silhouette before the smaller leeward tongues trail off.
for (const [start, x, y, z, sx, sy, row] of [
  [0.00,  0.0, 1.04,  0.24, 4.5, 4.0, 2],
  [0.02, -2.2, 1.37, -0.90, 5.1, 5.6, 1],
  [0.04,  2.2, 1.22, -0.47, 5.2, 4.3, 0],
  [0.08,  4.3, 1.00, -0.20, 4.5, 3.7, 2],
  [0.13, -4.5, 0.88, -0.55, 4.4, 3.3, 0],
  [0.18,  0.7, 1.89, -1.22, 4.1, 4.2, 2],
  [0.32, -1.8, 2.58, -1.51, 4.9, 4.4, 0],
  [0.45, -3.5, 1.47,  0.18, 3.2, 3.7, 2],
  [0.57,  2.9, 1.85, -1.33, 3.5, 3.2, 1],
  [0.64,  0.0, 1.52,  0.88, 4.6, 3.4, 1],
]) {
  roll(1, start, range(3.26, 4), x, y, z, sx, sy, 1, z < -0.8 ? 1.07 : 0.74, row);
}

for (let i = 0; i < 27; i++) {
  const x = range(-5.6, 5.3);
  const h = 1.2 + 1.74 * Math.exp(-0.15 * (x + 1.8) ** 2);
  const size = range(1.55, 3.31);
  const z = range(-1.97, 1.35);
  const start = range(0.11, 1.76);
  roll(2, start, Math.min(4, start + range(1.45, 2.86)),
    x, h * range(0.77, 1.31), z, size * 1.17, size, range(0.49, 0.94),
    z < -0.48 ? 1.25 : 0.68, choice(4));
}

for (let i = 0; i < 32; i++) {
  const x = range(-6.4, 6.1);
  const z = 2.9 - 0.043 * x * x + range(-1.43, 0.5);
  const size = range(1.4, 3.35);
  const start = range(0, 1.29);
  roll(3, start, Math.min(4, start + range(1.92, 3.23)), x, size * 0.146,
    z, 1.29 * size, 0.78 * size, range(0.66, 0.99), range(0.23, 0.59), choice(3));
}

// Warm open air on the rear side, cool spill in the lee. A few torn wisps
// persist after the dense part of the bank has started to settle.
for (let i = 0; i < 108; i++) {
  const ground = i < 55;
  const x = range(-6.4, 6.3), z = ground ? range(1.2, 4.26) : range(-2, 2.13);
  const start = range(0, ground ? 2.39 : 2.14);
  const end = Math.min(4, start + range(1.27, 2.72));
  const h = ground ? range(0.02, 0.35) : range(0.92, 3.35);
  const width = range(2.5, 5.9), height = width * (ground ? range(0.17, 0.34) : range(0.21, 0.58));
  const light = ground ? range(0.11, 0.49) : range(0.43, 1.15);
  const speed = range(0.53, 1.83) * (ground ? 0.39 : 1);
  const angle = range(-0.18, 0.18);
  const frame = 16 + choice(2);
  const amount = range(0.20, 0.52);
  world.track(ground ? 5 : 4, 'sprite', start, end, 16, (t, u) => {
    const k = spread(t) - 0.24 * (1 - u);
    return {
      p: [-1.15 + wind(t) + x * k + speed * (t - start), h * k + u * (ground ? 0.15 : 1.31), z * k],
      s: [width * (0.51 + 1.25 * u), height * (0.61 + 0.52 * u), 1],
      r: [0, 0, angle * (ground ? 0.52 : 1.31) + 0.15 * (u - 0.51)],
      a: amount * life(u, 0.31, 0.47), c: [light, light * 1.07, light * 1.11], frame,
    };
  });
}
world.save();
