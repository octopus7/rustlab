// Run with node bake.mjs. The wood map wraps in both axes, including its bevels.
import { png, noise, fbm, rng, clamp, smooth } from '../../tools/texture.mjs';

const tau = Math.PI * 2;
const bell = (x, width) => Math.exp(-((x / width) ** 2));
const random = rng(16437);
const nx = 6, ny = 4;
const cells = Array.from({ length: nx * ny }, () =>
  [0.06 + 0.88 * random(), 0.06 + 0.88 * random()]);

// The bisector of the nearest pair gives a width independent of seed spacing.
// Bias the sites along the grain and catch light on just one exposed edge.
function checks(u, v) {
  const x = nx * u, y = ny * v;
  const i = Math.floor(x), j = Math.floor(y);
  let near = Infinity, next = Infinity, ax, ay, bx, by;
  for (let row = j - 2; row <= j + 2; row++) {
    for (let col = i - 2; col <= i + 2; col++) {
      const cell = cells[((row + ny) % ny) * nx + (col + nx) % nx];
      const dx = (col + cell[0] - x) / nx;
      const dy = (row + cell[1] - y) / ny;
      const d = dx * dx + dy * dy;
      if (d < near) {
        next = near; bx = ax; by = ay;
        near = d; ax = dx; ay = dy;
      } else if (d < next) {
        next = d; bx = dx; by = dy;
      }
    }
  }
  const len = Math.hypot(ax - bx, ay - by);
  const light = clamp(((bx - ax) * 0.58 + (by - ay) * 0.81) / len);
  return [(next - near) / (2 * len), light];
}

function timber(u, v) {
  const curl = fbm(u, v, 4, 5, 27) - 0.5;
  const rough = fbm(u, v, 21, 4, 556) - 0.5;
  const s = u + 0.071 * curl + 0.012 * rough;
  const t = v + 0.054 * (fbm(u, v, 8, 5, 76) - 0.5);
  const [d, light] = checks(s, t);
  const wear = fbm(u, v, 5, 4, 221);
  const width = 0.002 + 0.007 * smooth(0.22, 0.71, wear) + 0.003 * rough;
  const lip = bell(d - width - 0.0027, 0.0027) * (0.12 + 0.88 * light);
  const check = 1 - smooth(width - 0.0012, width + 0.0018, d);

  const fibers = fbm(23 * s, t, 6, 2, 321);
  const striae = noise(5 * s, t, 9, 21);
  const ring = Math.sin(tau * (22 * s + 0.29 * striae));
  const grain = 0.51 + 0.14 * ring + 0.75 * (fibers - 0.5) + 0.29 * (striae - 0.5);
  const splinters = smooth(0.76, 0.93, striae) * smooth(0.53, 0.76, fibers);
  return [Math.max(check, splinters * 0.83), lip, grain, wear + 0.22 * rough];
}

// Straight-alpha tiles. Warm diffuse skirts surround small ivory cores.
function seed(x, y) {
  const r = Math.hypot(x, y);
  const heart = bell(r, 0.158);
  const skirt = 0.48 * bell(r, 0.341) + 0.11 * bell(r, 0.63);
  const facets = 1 - smooth(0.11, 0.135, Math.abs(x) + 0.79 * Math.abs(y));
  return [1, 0.61 + 0.52 * heart, 0.23 + 0.8 * heart, facets + heart + skirt];
}

function glint(x, y) {
  const r = Math.hypot(x, y), a = Math.abs(x), b = Math.abs(y);
  const ray = (cross, reach, extent) => {
    const width = 0.008 + 0.122 * Math.exp(-9 * reach);
    return bell(cross, width) * (1 - smooth(0.04, extent, reach));
  };
  const cut = Math.sqrt(a) + Math.sqrt(0.77 * b);
  const core = 1 - smooth(0.48, 0.54, cut);
  const rays = ray(a, b, 0.94) + ray(b, a, 0.67) + 0.29 * ray(a - b, a + b, 0.59);
  const bloom = 0.44 * bell(r, 0.24) + 0.08 * bell(r, 0.56);
  return [1, 0.77 + 0.27 * core, 0.42 + 0.58 * core, core + rays + bloom];
}

function leaf(x, y) {
  // A curved midrib separates two facets and carries a row of paired veins.
  const t = clamp(0.5 + y / 1.50);
  const blade = Math.sin(t * Math.PI);
  const dx = x - 0.49 * (t - 0.5) - 0.133 * blade;
  const d = Math.abs(dx) - 0.30 * blade ** 0.91 * (0.76 + 0.58 * t);
  const ends = 1 - smooth(0.747, 0.77, Math.abs(y));
  const silhouette = (1 - smooth(-0.014, 0.014, d)) * ends;
  const midrib = bell(dx, 0.016) * ends;
  const vein = bell(Math.sin(tau * (2.73 * t + 1.27 * Math.abs(dx))), 0.19);
  const face = smooth(-0.021, 0.012, dx);
  const veins = 0.20 * vein * blade + 0.66 * midrib;
  const rim = bell(d, 0.022) * ends;
  const alpha = silhouette * (0.43 + 0.34 * face + veins) + 0.5 * rim;
  return [0.20 + 0.30 * face + veins + 0.36 * rim, 0.88 + veins,
          0.29 + 0.13 * face + 0.3 * rim, alpha + 0.15 * bell(d, 0.14) * ends];
}

function rosette(x, y) {
  // Six overlapping pointed petals echo the figure's brass chest fitting.
  const r = Math.hypot(x, y), a = Math.atan2(y, x) + Math.PI / 2;
  const sector = Math.acos(Math.cos(a * 6)) / 6;
  const u = r * Math.cos(sector), v = r * Math.sin(sector);
  const petals = Math.hypot(u - 0.495, v + 0.198) - 0.394;
  const arc = bell(petals, 0.008) + 0.34 * bell(petals + 0.037, 0.006);
  const stems = bell(v, 0.008) * smooth(0.30, 0.77, u) * (1 - smooth(0.76, 0.95, u));
  const drop = Math.abs(u - 0.839) + 1.83 * v;
  const bud = 1 - smooth(0.049, 0.063, drop);
  const rings = bell(r - 0.616, 0.007) + 0.44 * bell(r - 0.649, 0.005);
  const beads = bell(r - 0.704, 0.013) * bell(Math.sin(24 * a), 0.31);
  const haze = 0.11 * bell(petals, 0.051) + 0.09 * bell(r - 0.61, 0.071);
  return [1, 0.73 + 0.27 * bud, 0.38 + 0.48 * bud,
          0.71 * arc + 0.61 * stems + bud + 0.60 * rings + 0.83 * beads + haze];
}

const art = [seed, glint, leaf, rosette];
function atlas(u, v) {
  const x = (2 * u % 1) * 2 - 1, y = (2 * v % 1) * 2 - 1;
  const draw = art[Math.floor(2 * u) + 2 * Math.floor(2 * v)];
  const result = draw(x, y);
  result[3] *= 1 - smooth(0.88, 0.975, Math.hypot(x, y));
  return result;
}

png(new URL('surface.png', import.meta.url), 512, 512, timber);
png(new URL('sprite.png', import.meta.url), 512, 512, atlas);
