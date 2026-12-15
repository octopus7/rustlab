// Amethyst with smoky growth bands, gold-bearing seams and long prism faces.
import { writeFileSync } from 'node:fs';
import { png, fbm, rng, clamp, smooth } from '../../tools/texture.mjs';

const random = rng(84516);
const tau = 2 * Math.PI;
const file = name => new URL(name, import.meta.url);

// Make a twin with a small third point emerging from the opposite side.
// Cutting the corners of the hexagon leaves six narrow specular facets.
const vertices = [], faces = [];
function vertex(x, y, z) {
  return vertices.push([x, y, z]);
}
function prism(h, r, dx, dz, angle, bevel) {
  const corners = Array.from({length: 6}, (_, i) => {
    const a = angle + tau * i / 6;
    const radius = r * (0.90 + 0.17 * random());
    return [radius * Math.cos(a), radius * Math.sin(a)];
  });
  const cut = corners.flatMap(([x, z], i) =>
    [5, 1].map(j => {
      const [u, v] = corners[(i + j) % 6];
      return [x + (u - x) * bevel, z + (v - z) * bevel];
    })
  );
  const ring = (height, width, slope) => cut.map(([x, z]) => {
    const y = height * h + slope * (x - 0.36 * z);
    return vertex(dx * y + width * x, y, dz * y + width * z);
  });
  const rings = [ring(0, 0.66, 0), ring(0.19, 0.99, 0.16),
                 ring(0.715, 1, -0.23), ring(0.755, 0.94, -0.27)];
  const base = vertex(0, 0, 0);
  const apex = vertex(dx * h - r * 0.17, h, dz * h + r * 0.14);
  for (let i = 0; i < cut.length; i++) {
    const j = (i + 1) % cut.length;
    faces.push([base, rings[0][i], rings[0][j]]);
    for (let k = 1; k < rings.length; k++) {
      const a = rings[k - 1], b = rings[k];
      faces.push([a[i], b[i], b[j]], [a[i], b[j], a[j]]);
    }
    faces.push([apex, rings.at(-1)[j], rings.at(-1)[i]]);
  }
}
prism(1, 0.151, 0, 0, 0.25, 0.082);
prism(0.68, 0.097, 0.43, -0.17, 0.54, 0.065);
prism(0.43, 0.071, -0.47, 0.37, -0.43, 0.056);
const obj = [
  ...vertices.map(p => 'v ' + p.map(n => n.toFixed(6)).join(' ')),
  ...faces.map(ids => 'f ' + ids.join(' ')),
];
writeFileSync(file('mesh.obj'), obj.join('\n') + '\n');

// Each Voronoi edge defines one sloping face of its cell. Use signed
// distances to the bisectors so narrow seams stay even at large sites.
const cols = 10, rows = 8;
const sites = Array.from({length: cols * rows}, () => ({
  x: 0.12 + 0.76 * random(), y: 0.12 + 0.76 * random(),
  depth: random(), cut: 0.41 + random() * 0.51, vein: random(),
}));
png(file('surface.png'), 512, 512, (u, v) => {
  const x = u * cols, y = v * rows;
  const ix = Math.floor(x), iy = Math.floor(y);
  const at = (i, j) => sites[((j + rows) % rows) * cols + (i + cols) % cols];
  let best = Infinity, cx, cy, center, ci, cj;
  for (let j = iy - 1; j <= iy + 1; j++) {
    for (let i = ix - 1; i <= ix + 1; i++) {
      const s = at(i, j);
      const d = (i + s.x - x) ** 2 + (j + s.y - y) ** 2;
      if (d < best) {
        best = d;
        cx = i + s.x; cy = j + s.y; ci = i; cj = j;
        center = s;
      }
    }
  }
  let edge = Infinity, nx, ny;
  for (let j = cj - 2; j <= cj + 2; j++) {
    for (let i = ci - 2; i <= ci + 2; i++) {
      if (i === ci && j === cj) continue;
      const s = at(i, j);
      const a = i + s.x - cx, b = j + s.y - cy;
      const len = Math.sqrt(a * a + b * b);
      const d = ((cx - x) * a + (cy - y) * b) / len + 0.5 * len;
      if (d < edge) {
        edge = d; nx = a / len; ny = b / len;
      }
    }
  }
  const clouds = fbm(u, v, 7, 5, 379);
  const band = (x - cx) * ny - (y - cy) * nx;
  const striae = (0.5 + 0.5 * Math.cos(85 * edge + 8 * clouds + band * 5)) ** 5;
  const slope = center.cut * (1 - 0.7 * smooth(0.23, 0.26, edge));
  const tint = 0.44 * center.depth + 0.22 * clouds + 0.12 * striae +
               0.22 * smooth(0, 0.3, edge);
  const vein = (1 - smooth(0.002, 0.026, edge)) * (0.34 + 0.66 * center.vein);
  return [0.5 + 0.5 * nx * slope, 0.5 + 0.5 * ny * slope, tint, vein];
});

const gauss = (x, y, radius) => Math.exp(-(x * x + y * y) / (radius * radius));
function star(x, y) {
  // White core, four long diffraction spikes and a second softer rotated set.
  const r = Math.hypot(x, y);
  const u = Math.abs(x), v = Math.abs(y);
  const spike = (a, b) => Math.exp(-b / (0.011 + 0.088 * Math.exp(-7 * a))) *
                            (1 - smooth(0.05, 0.91, a));
  const rays = spike(u, v) + spike(1.22 * v, u);
  const cross = spike(1.75 * (u + v), 0.8 * Math.abs(u - v));
  const glint = 1.9 * rays + 0.5 * cross + 0.83 * gauss(x, y, 0.114);
  const halo = 0.43 * gauss(x, y, 0.31);
  const white = smooth(0.07, 0.69, glint);
  return [1, 0.39 + 0.6 * white, 0.65 + 0.35 * white,
          clamp(glint + halo) * (1 - smooth(0.85, 0.95, r))];
}

// A hand-cut, double-terminated gem. Adjacent facets share a lit bevel.
const girdle = [[-0.41,-0.19],[-0.06,-0.88],[0.35,-0.33],
                 [0.39,0.11],[0.06,0.86],[-0.33,0.3]];
const facets = [[0.98,0.75,1],[0.48,0.13,0.86],[0.89,0.51,1],
                [0.3,0.035,0.62],[0.76,0.26,0.89],[0.47,0.08,0.62]];
function chip(x, y) {
  const side = ([ax, ay], [bx, by]) =>
    ((x - ax) * (ay - by) + (y - ay) * (bx - ax)) / Math.hypot(bx - ax, by - ay);
  const axis = [-0.083, -0.15];
  let dist = -Infinity, color;
  for (let i = 0; i < 6; i++) {
    const a = girdle[i], b = girdle[(i + 1) % 6];
    const d = Math.min(side(a,b), side(b,axis), side(axis,a));
    if (d > dist) { dist = d; color = facets[i]; }
  }
  const shine = 1 - smooth(0.002, 0.035, dist);
  return [...color.map(c => c + (1 - c) * shine), smooth(-0.014, 0.01, dist)];
}
function fleck(x, y) {
  const d = Math.abs(x * 1.9) + Math.abs(y);
  const glow = gauss(x, y, 0.36);
  return [1, 0.51 + 0.43 * glow, 0.18 + 0.38 * glow,
          1 - smooth(0.32, 0.62, d) + 0.56 * glow];
}
function bloom(x, y) {
  const core = gauss(x, y, 0.18);
  return [0.6 + 0.3 * core, 0.18 + 0.24 * core, 1,
          0.44 * core + 0.51 * gauss(x, y, 0.44) * (1 - smooth(0.69, 0.95, Math.hypot(x, y)))];
}
const sprites = [star, chip, fleck, bloom];
png(file('sprite.png'), 512, 512, (u, v) => {
  const i = Math.floor(u * 2), j = Math.floor(v * 2);
  return sprites[j * 2 + i](u * 4 - i * 2 - 1, v * 4 - j * 2 - 1);
});
