// Run with Node to rebuild the climbing ivy, airborne foliage and thorned leaf.
import { writeFileSync } from 'node:fs';
import { png, noise, fbm, rng, clamp, smooth } from '../../tools/texture.mjs';

const file = name => new URL(name, import.meta.url);
const rand = rng(7923);
const tau = 2 * Math.PI;
const { sin, cos, abs, exp, hypot, max, min, pow } = Math;
const mix = (a, b, t) => a + (b - a) * t;

// A folded leaf, parameterized from stalk (0) to tip (1). Its side veins bend
// back into the blade and meet the little teeth along the silhouette.
function blade(x, y, curl, aa) {
  const t = clamp((y - .15) / .85);
  const axis = curl * y * (.52 * sin(Math.PI * y) + .54 * y);
  const d = x - axis;
  const side = Math.sign(d);
  const teeth = (t * 6.4 + .18 * side) % 1;
  const serration = 1 - .12 * teeth * smooth(.05, .27, t) * smooth(.93, .63, t);
  const w = .291 * pow(max(0, sin(Math.PI * t)), .64) * (1.22 - .55 * t)
    * (1 + side * (.09 + .09 * sin(7 * t))) * serration;
  const r = abs(d);
  const edge = max(.013 * (1 - y), w) - r;
  const a = smooth(-aa, aa, min(edge, y, 1 - y));
  const rib = 1 - smooth(.002, .012 * (1.27 - t) + aa, r);
  const b = t - .66 * r - .65 * r * r + side * .021;
  const vein = abs((b + .9) * 6.4 - Math.round((b + .9) * 6.4));
  const veins = (1 - smooth(.006, .041 + aa * 3, vein)) * smooth(.08, .01, -b);
  const margin = smooth(.018, .002, edge);
  const fold = smooth(-.016, .016, d) * .19 + .11 * sin(17 * t + 9 * d);
  const shade = clamp(.36 + .34 * t + fold + .11 * sin(40 * b) + .07 * margin);
  return { a, shade, vein: max(rib, .64 * veins, .34 * margin), margin };
}

// Paint into a wrapping canvas. Store separate masks so the shader can send
// a pulse up the luminous veins without brightening the entire leaf.
const size = 512;
const masks = Array.from({length: 3}, () => new Float32Array(size * size));
function stamp(x, y, radius, paint) {
  for (let j = Math.floor(y - radius); j <= y + radius; j++) {
    for (let i = Math.floor(x - radius); i <= x + radius; i++) {
      const index = (j & 511) * size + (i & 511);
      const c = paint(i + .5 - x, j + .5 - y);
      for (let k = 0; k < 3; k++) masks[k][index] = max(masks[k][index], c[k]);
    }
  }
}
function stem(x, y, width) {
  stamp(x, y, width + 1, (dx, dy) => {
    const d = hypot(dx, dy);
    return [smooth(width + .6, width - .75, d), 0, .64 * smooth(width * .62 + .4, 0, d)];
  });
}
function sprout(x, y, angle, length) {
  const c = cos(angle), s = sin(angle), curl = .4 * rand() - .2;
  stamp(x, y, length + 1, (dx, dy) => {
    const u = (c * dx + s * dy) / length;
    const v = (s * dx - c * dy) / length;
    const p = blade(u, v, curl, .71 / length);
    return [0, (.43 + .57 * p.shade) * p.a, p.vein * p.a];
  });
}
for (let i = 0; i < 5; i++) {
  const phase = tau * rand();
  const slope = [0, -1, 0, 1, 0][i];
  const line = t => size * ((i + .5) / 5 + slope * t + .05 * sin(tau * t + phase)
    + .019 * sin(3 * tau * t + 2 * phase) + .006 * cos(7 * tau * t));
  const width = i % 2 === 0 ? 3.8 : 2.2;
  for (let j = 0; j < size * 2; j++) {
    const t = j / (size * 2);
    stem(line(t), t * size, width * (1 + .21 * sin(5 * tau * t)));
  }
  for (let j = 0; j < 12; j++) {
    const t = (j + .62 * rand()) / 12;
    const side = j % 2 ? 1 : -1;
    const x = line(t), y = size * t;
    const angle = Math.atan(line(t - .5 / size) - line(t + .5 / size));
    sprout(x, y, angle + side * (.55 + .74 * rand()), 33 + rand() * 41);
    if (j % 3 === 1) {
      sprout(x, y, angle - side * .67, 38 + 18 * rand());
      // Unfurl a fine, curling tendril next to the younger leaf.
      for (let k = 0; k < 120; k++) {
        const f = k / 120, r = 27 * (1 - .87 * f);
        const a = 7.3 * f;
        stem(x - side * (27 - r * cos(a)), y - r * sin(a), 1.5 - .8 * f);
      }
    }
  }
}
png(file('surface.png'), size, size, (u, v, x, y) => {
  const n = y * size + x;
  const moss = fbm(u, v, 7, 5, 96) * .82 + noise(u, v, 180, 56) * .18;
  return [masks[0][n], masks[1][n], masks[2][n], moss];
});

// Two distinct leaf silhouettes, a pollen glint, and a drifting silk seed.
png(file('sprite.png'), 512, 512, (u, v) => {
  const frame = Math.floor(u * 2) + 2 * Math.floor(v * 2);
  const x = (u * 2) % 1 - .5, y = .5 - (v * 2) % 1;
  if (frame < 2) {
    const h = .5 + y / .89;
    const p = blade(x / (frame ? .67 : .93) + (frame ? .135 : -.048), h,
                    frame ? .49 : -.19, .0038);
    const light = p.shade * (.86 + .22 * noise(u, v, 325, 13));
    const gold = clamp(p.vein * .85 + p.margin * .28);
    return [mix(.018 + .37 * light * light, .99, gold),
            mix(.18 + .7 * light, 1, gold), .028 + light * .069 + gold * .21, p.a];
  }
  if (frame === 2) {
    const r = hypot(x, y);
    const halo = exp(-r * r * 24);
    const glint = exp(-abs(x) * 116 - abs(y) * 10) + exp(-abs(y) * 99 - abs(x) * 15);
    return [1, .9 + .1 * glint, .32 + .62 * glint,
            (.34 * halo + glint + exp(-r * r * 168)) * smooth(.48, .35, r)];
  }
  const sx = x + .064 * cos(7 * y);
  const tail = smooth(.018, .003, abs(sx)) * smooth(-.46, -.33, y) * smooth(.11, .07, y);
  const seed = smooth(.052, .024, hypot(sx, .49 * (y + .32)));
  const r = hypot(x + .05, y - .1);
  const a = Math.atan2(x + .05, y - .1);
  const plume = smooth(.31, .25, r) * smooth(1.95, 1.7, abs(a)) *
    (.1 + .83 * pow(abs(cos(a * 13 + 6 * r)), 9)) * (.84 + .15 * sin(a * 81));
  return [1, .96 - .27 * seed, .8 - .68 * seed, max(plume, .8 * tail, seed)];
});

// Thin but closed geometry keeps the underside visible when the leaf tumbles.
// Each section sweeps from +X through +Z, with a raised, folded midrib.
const vertices = [], faces = [];
function vertex(p) {
  return vertices.push('v ' + p.map(v => v.toFixed(5)).join(' '));
}
function sweep(base, sections, tip) {
  const start = vertex(base);
  const rows = sections.map(([x, y, z, w, h, fold, twist]) => [
    vertex([x+w, y, z+twist]), vertex([x, y, z+fold+h]),
    vertex([x-w, y, z-twist]), vertex([x, y, z+fold-h])
  ]);
  const end = vertex(tip);
  for (let i = 0; i < 4; i++) {
    const j = (i + 1) % 4;
    faces.push([start, rows[0][i], rows[0][j]]);
    for (let k = 1; k < rows.length; k++) {
      const lo = rows[k-1], hi = rows[k];
      faces.push([lo[i], hi[i], lo[j]], [lo[j], hi[i], hi[j]]);
    }
    faces.push([rows.at(-1)[i], end, rows.at(-1)[j]]);
  }
}
const bladeSections = [[.023,.027],[.155,.02],[.21,.11],[.314,.203],[.332,.179],
  [.48,.249],[.496,.219],[.64,.214],[.656,.183],[.792,.143],[.804,.119],[.928,.062]];
sweep([0,0,0], bladeSections.map(([y, w]) => [
  .127*y*y, y, .16*sin(y*3.5), w, .018-.009*y, .34*w, (y-.37)*w*.75
]), [.127, 1, .16*sin(3.5)]);
// The curved thorn emerges from the petiole on the back of the blade.
sweep([0,.062,.034], [[0,.094,.033,.042,.04,0,0],
  [-.014,.147,-.05,.041,.043,0,0],[-.012,.22,-.106,.023,.028,0,0]],
  [.005,.334,-.137]);
writeFileSync(file('mesh.obj'), [...vertices, ...faces.map(f => 'f '+f.join(' '))].join('\n')+'\n');
