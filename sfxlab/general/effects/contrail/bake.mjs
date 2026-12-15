// A rolling aerobatic courier. All times below include the entry into the shot.
import { World } from '../../tools/world.mjs';
import { filteredPng as png, rng, noise, fbm, smooth, clamp } from '../../tools/texture.mjs';

const w = new World(import.meta.url, {
  title: 'Vortex Contrail',
  description: 'Two wingtip vortices braid together through a double roll and unravel in the crosswind.',
  channels: 'R pearl / G curled vapour / B fibres / A pockets',
  accent: [.39, .89, 1], atlas: [4, 2],
  layers: ['Courier', 'Exhaust', 'Vortex cores', 'Spirals', 'Ice fog', 'Loose wisps', 'High clouds'],
  curve: [[0, 1], [4, 1]],
});
const { sin, cos, PI, hypot, atan2, asin, exp, abs } = Math, tau = 2 * PI;
const rand = rng(8675319);
const add = (p, q) => p.map((v, i) => v + q[i]);
const sub = (p, q) => p.map((v, i) => v - q[i]);
const sq = v => v * v;
const round = p => p.map(x => +x.toFixed(6));

png(new URL('surface.png', import.meta.url), 512, 512, (u, v) => {
  const bend = .21 * (fbm(u, v, 4, 4, 11) - .5);
  const roll = .18 * (fbm(u, v, 6, 4, 26) - .5);
  const knot = fbm(u + bend, v + roll, 7, 6, 9);
  const hair = fbm(u + roll, v * 4 + bend, 13, 4, 3);
  return [.72 * noise(u, v, 256, 12) + .28 * hair,
    smooth(.17, .84, knot), smooth(.22, .79, hair), fbm(u + roll, v + bend, 4, 5, 15)];
});

png(new URL('sprite.png', import.meta.url), 1024, 512, (u, v) => {
  const k = Math.floor(u * 4) + 4 * Math.floor(v * 2);
  let x = 2 * (u * 4 % 1) - 1, y = 2 * (v * 2 % 1) - 1;
  const edge = smooth(.985, .79, Math.max(abs(x), abs(y)));
  if (k === 6) {
    const d = hypot(x, y);
    const glow = .9 * exp(-47 * d * d) + .32 * exp(-5 * d * d);
    return [1, 1, 1, glow * edge];
  }
  if (k === 7) {
    const f = .5 * (x + 1);
    const plume = exp(-sq(y / (.09 + f * .37))) * smooth(0, .12, f) * (1 - f);
    return [.5 + .48 * (1 - f), .87, 1, edge * plume];
  }
  const seed = k * 112;
  const wx = fbm(x * .37, y * .37, 4, 5, 2 + seed) - .5;
  const wy = fbm(x * .37, y * .37, 4, 5, 7 + seed) - .5;
  const billow = fbm(x * .44 + .4 * wy, y * .44 + .47 * wx, 7, 6, seed + 17);
  const d = hypot(x + .48 * wx, y + .53 * wy);
  const ridges = fbm(.41 * x, (k === 5 ? 1.7 : .67) * y + wx * .35, 8, 5, seed + 31);
  const a = edge * smooth(.96, .18, d) * smooth(.24, .75, billow * .57 + ridges * .43 + .18 - d * .19);
  const light = .22 + .81 * billow - .29 * y;
  return [light, .09 + .93 * light, .32 + .72 * light, a];
});

function flight(t) {
  const p = [12 * t - 24, 90 + 1.35 * sin(1.46 * t - .5) + t, -1.85 * sin(1.2 * t + .6)];
  const dy = 1.971 * cos(1.46 * t - .5) + 1, dz = -2.22 * cos(1.2 * t + .6);
  const roll = .45 + 13.22 * smooth(-.66, 3.57, t) - .72 * smooth(2.95, 3.87, t);
  return { p, r: [roll, -asin(dz / hypot(12, dy, dz)), atan2(dy, 12)] };
}

// Match the runtime's local X, then Y, then Z rotation for every release point.
function pt(t, x, y, z) {
  const {p, r: [a, b, c]} = flight(t);
  [y, z] = [y * cos(a) - z * sin(a), z * cos(a) + y * sin(a)];
  [x, z] = [x * cos(b) + z * sin(b), z * cos(b) - x * sin(b)];
  return add(p, [x * cos(c) - y * sin(c), x * sin(c) + y * cos(c), z]);
}

w.camera(t => {
  const {p} = flight(t);
  const look = smooth(0, 2.85, t), pull = smooth(2.8, 4.4, t);
  return {
    eye: add(p, [-15.6 + 6.8 * look - 21 * pull, -7.1 + 1.3 * cos(1.47 * t + .32), 14.6 + 3.9 * look - 2.3 * pull]),
    aim: add(p, [-5.3, -.41, -1.25]),
    fov: 46 - 3 * look, roll: -.214 + .059 * sin(1.68 * t + .55),
  };
});

// The first texture coordinate identifies each inset, fairing or paint finish.
const vertices = [], faces = [], uv = [];
function loft(rows, n, paint, shape, flip = false) {
  const start = vertices.length;
  const face = (a, b, c) => faces.push(flip ? [c, b, a] : [a, b, c]);
  for (const [i, row] of rows.entries()) {
    for (let j = 0; j < n; ++j) {
      const theta = j / n * tau;
      vertices.push(round(shape(row, cos(theta), sin(theta))));
      uv.push([paint, j / n]);
      const a = start + i * n + j, b = start + i * n + (j + 1) % n;
      if (i > 0) {
        face(a - n, b - n, b);
        face(a - n, b, a);
      }
      if (j > 0 && j < n - 1) {
        if (!i) face(start, b, a);
        if (i === rows.length - 1) face(start + i * n, a, b);
      }
    }
  }
}
function hull(paint, z, rows, n = 20) {
  loft(rows, n, paint, ([x, y, ry, rz], c, s) => [x, y + c * ry, z + s * rz]);
}
function wing(paint, side, rows) {
  loft(rows, 14, paint, ([z, y, back, front, depth], c, s) =>
    [back + (front - back) * (.5 + .5 * c), y + s * depth * (.85 + .32 * c), side * z], side < 0);
}

hull(0, 0, [[-3.65, .08, .085, .17], [-3.15, .06, .25, .55], [-1.8, .08, .44, .78],
  [-.6, .05, .55, .86], [1.25, -.015, .51, .68], [2.5, -.08, .37, .42], [4.35, -.101, .14, .16], [5, -.11, .021, .03]]);
hull(2, 0, [[-1.5, .35, .1, .19], [.1, .44, .22, .48], [1.6, .35, .33, .5], [3.52, .1, .055, .16]]);
hull(3, 0, [[-.58, .51, .055, .15], [.26, .56, .205, .42], [1.2, .55, .355, .49],
  [1.91, .49, .31, .435], [2.34, .38, .207, .36], [2.97, .211, .064, .214]]);
for (const side of [-1, 1]) {
  wing(8, side, [[.18, .06, -3.08, 2.88, .33], [.7, -.04, -3.03, 2.05, .31],
    [1.68, -.105, -2.56, .65, .21], [3.16, -.01, -2.89, -.83, .12],
    [4.48, .18, -3.24, -2.25, .059], [4.72, .37, -3.15, -2.84, .032]]);
  // The two canted stabilizers sit between the nacelles.
  loft([[.42, .15, -3.36, -.3, .109], [.66, .48, -3.29, -1.11, .085],
    [1.18, 1.51, -3.76, -3, .025], [1.24, 1.57, -3.81, -3.38, .015]], 12, 1,
    ([z, y, back, front, d], c, s) => [back + (front - back) * (.5 + c * .5), y, (z + s * d) * side], side > 0);
  const z = 1.038 * side;
  hull(2, z, [[-3.58, 0, .29, .305], [-3.1, 0, .37, .38], [-2.51, 0, .42, .46],
    [-.34, -.09, .354, .355], [.68, -.1, .19, .235]]);
  hull(0, z, [[-3.04, .052, .34, .395], [-2.45, .05, .405, .473], [-1.19, .018, .372, .42],
    [-.27, .01, .31, .36], [.88, -.09, .152, .206]]);
  hull(5, z, [[-3.715, 0, .307, .307], [-3.46, 0, .332, .341], [-3.28, 0, .36, .368]]);
  hull(4, z, [[-3.73, 0, .236, .236], [-3.69, 0, .239, .239]]);
  hull(6, side * 4.68, [[-3.14, .34, .056, .06], [-2.92, .356, .074, .071], [-2.71, .345, .025, .03]], 10);
}
w.track(0, 'mesh', 0, 4, 120, t => {
  const pose = flight(t);
  return {...pose, fx: [0, ...pose.r]};
}, {mesh: w.mesh(vertices, faces, uv)});
for (const side of [-1, 1]) {
  const z = side * 1.038;
  w.track(1, 'beam', 0, 4, 120, t => ({
    p: pt(t, -3.56, 0, z), q: pt(t, -5.78 + .25 * sin(39 * t), 0, z),
    s: [1.53, .56, 1], frame: 7, c: [.62, 2.24, 4.62],
  }), {add: true});
  w.track(1, 'sprite', 0, 4, 120, t => ({
    p: pt(t, -3.81, 0, z), s: 2.1 + .11 * sin(42 * t), frame: 6, c: [.12, 1.19, 2.54],
  }), {add: true});
  w.track(0, 'sprite', 0, 4, 120, t => ({
    p: pt(t, -3.13, .366, 4.72 * side), s: 1, frame: 6, c: [1.1, 3, 4],
  }), {add: true});
}

// Store time at each cross-section so that the renderer can grow, displace
// and erode the same continuous strand while the airframe leaves it behind.
const tip = (birth, side) => pt(birth, -3.116, .36, 4.72 * side);
for (const side of [-1, 1]) {
  for (let i = -3; i < 12; ++i) {
    const first = i / 3, last = (i + 1) / 3;
    const anchor = tip((first + last) / 2, side);
    for (let strand = 0; strand <= 2; ++strand) {
      const v = [], f = [], coords = [], sides = strand ? 7 : 12, rows = 20;
      for (let j = 0; j <= rows; ++j) {
        const birth = first + (last - first) * (j / rows);
        const p = sub(tip(birth, side), anchor);
        for (let k = 0; k <= sides; ++k) {
          const phi = tau * k / sides;
          v.push(round(add(p, [0, .08 * cos(phi), .08 * sin(phi)])));
          coords.push(round([birth, k / sides]));
          const a = j * (sides + 1) + k;
          if (j && k) f.push([a - sides - 2, a - sides - 1, a], [a - sides - 2, a, a - 1]);
        }
      }
      w.track(strand ? 3 : 2, 'mesh', Math.max(0, first), Math.min(4, last + 2.1), 1, () => ({
        p: anchor, fx: [1, side, strand, 0],
      }), {mesh: w.mesh(v, f, coords), transparent: true});
    }
  }
  // Each wake parcel drifts on its own after being released at the tip.
  for (let j = -200; j <= 388; ++j) {
    const birth = (j + rand() * .55) * .01;
    const origin = tip(birth, side);
    const loose = j % 3 === 0;
    const life = 1.26 + .78 * rand(), spin = (rand() - .5) * 2.7;
    const phase = tau * rand(), stretch = .6 + .54 * rand();
    const frame = loose ? 5 : Math.floor(5 * rand());
    const size = (loose ? .88 : 1.22) * (.62 + .67 * rand());
    const offset = (.34 + rand()) * (loose ? 1.1 : .53);
    const alpha = (.29 + .35 * rand()) * smooth(-.68, .065, birth) * smooth(3.885, 3.35, birth);
    const tint = .73 + .28 * rand();
    const start = Math.max(0, birth), end = Math.min(4, birth + life);
    if (end <= start || alpha === 0) continue;
    w.track(loose ? 5 : 4, 'sprite', start, end, Math.ceil(7 * (end - start)) + 2, t => {
      const age = t - birth, f = age / life;
      const phi = phase + side * (7.8 * age - 2.1 * age * age);
      const radius = offset * (age + .08);
      const p = add(origin, [
        age * (.35 + .18 * sin(5.3 * birth)) + .29 * radius * sin(phi - 1.37),
        age * (.24 * sin(7 * birth) - .25 * age) + radius * cos(phi),
        age * (.25 * cos(11 * birth) + .47 * age) + radius * sin(phi),
      ]);
      const d = size * (.26 + 2.29 * age);
      const tone = tint * (.89 + .29 * cos(phi) + .13 * sin(3.16 * birth));
      return {
        p, s: [loose ? d * 1.15 : d, d * stretch, 1], r: [0, 0, phase + spin * age],
        a: alpha * smooth(0, .12, age) * smooth(1, .26, f), frame,
        c: [tone * 1.23, .17 + .92 * tone, .43 + .72 * tone],
      };
    });
  }
}

// Distant layers give the camera a fixed reference during the bank.
for (let i = 0; i < 38; ++i) {
  const x = (rand() - .43) * 220, y = 75 + 43 * rand(), z = -28 - rand() * 106;
  const size = 13 + 32 * rand();
  for (let j = 0; j < 4; ++j) {
    const p = [x + size * (rand() - .5), y + size * .06 * rand(), z + rand() * 7];
    const s = [size, size * (.06 + .22 * rand()), 1], frame = j === 0 ? 5 : Math.floor(5 * rand());
    w.track(6, 'sprite', 0, 4, 1, () => ({p, s, frame, c: [.66, .67, .73], a: .19}));
  }
}
w.save();
