// Run with node bake.mjs. Frames are drawn in linear light, with straight alpha.
import { png, noise, fbm, rng, clamp, smooth } from '../../tools/texture.mjs';

const { abs, cos, exp, hypot, max, min, sin, sqrt } = Math;
const tau = Math.PI * 2;
const sq = x => x * x;

// Long discontinuous flecks follow the grain. A separate, seamless flow map
// drives convection, so the hot lines stay registered on each wooden part.
png(new URL('surface.png', import.meta.url), 512, 512, (u, v) => {
  const sweep = fbm(u, v, 3, 5, 13) - .5;
  const drift = fbm(u, v, 4, 4, 31) - .5;
  const front = fbm(u + .29 * sweep, v + .18 * drift, 4, 6, 41);
  const grain = u + .05 * sweep + .012 * drift;
  const resin = fbm(5 * grain, v, 9, 4, 11);
  const split = smooth(.52, .72, resin) * smooth(.27, .64, fbm(u, v, 9, 3, 73));
  const plume = fbm(2 * u + .38 * drift, v + .20 * sweep, 5, 5, 61);
  const sparks = smooth(.61, .83, fbm(2 * grain, v, 68, 3, 51));
  return [front, split, plume, sparks];
});

// Each tongue has its own stroke, taper and wave travelling up the spine.
// [root x, root y, tip x, height, half width, phase, bend]
const strokes = [
  [
    [-.02, .00, .035, .74, .176, .00, .084],
    [-.10, .08, -.21, .44, .094, .28, .060],
    [ .09, .06,  .22, .48, .108, .63, .071],
    [ .10, .13, -.03, .48, .067, .51, .055],
    [-.09, .02, -.32, .26, .069, .15, .046],
  ],
  [
    [-.02, .00, -.06, .49, .161, .74, .068],
    [ .04, .10,  .17, .66, .121, .17, .105],
    [-.08, .08, -.18, .54, .117, .62, .099],
    [ .12, .05,  .34, .34, .056, .49, .061],
    [-.15, .04, -.31, .23, .071, .91, .073],
  ],
];

function flame(index) {
  const fork = index >= 16;
  const t = (index % 16) / 15;
  const seed = fork ? 102 : 51;
  const brush = strokes[+fork].map(([a, b, tip, h, radius, phase, bend]) => {
    const angle = tau * (phase + 1.16 * t);
    return { a, b, tip, h: h * (1 + .104 * sin(angle)), radius, angle, bend };
  });
  return (x, y) => {
    y += .40;
    // Shear the outside of the column into counter-rotating curls.
    const flow = y - t * .50;
    const roll = .255 * sin(9 * flow + seed) + .37 * sin(16 * flow + 6 * x);
    const eddy = fbm(.87 * x + .11 * sin(8 * flow), .66 * flow, 5, 4, seed) - .5;
    const ripple = fbm(1.08 * x + .21 * eddy, flow - .046 * roll, 11, 4, seed + 9) - .5;
    const lift = smooth(-.04, .41, y);
    const u = x + (.09 + .17 * lift) * eddy + .067 * ripple + lift * .051 * roll;
    const v = y + .16 * eddy + .072 * ripple + .052 * roll;
    let d = -1;
    for (const { a, b, tip, h, radius, angle, bend } of brush) {
      const p = clamp((v - b) / h);
      const wave = 8.6 * (v - b) - angle;
      const center = a + (tip - a) * p + bend * sin(wave) * (.13 + .97 * p);
      const width = radius * sqrt(smooth(-.035, .19, p)) * (1 - p * p)
        * (1.11 - .44 * p + .18 * cos(2 * wave + 1.1));
      const depth = min(width - abs(u - center), v - b, h + b - v);
      d = max(d, depth);
    }
    // Uneven flame sheets separate near their tips and fade into thin veils.
    const fuel = d + .082 * ripple + .021 * sin(16 * flow + 12 * eddy) * lift;
    const heat = fuel + .05 * eddy - .062 * lift + .029;
    const gold = smooth(-.046, .116, heat);
    const white = smooth(.086, .211, heat);
    const film = smooth(-.034, .031, fuel) * (.61 + .34 * gold);
    const scatter = .16 * exp(-sq(min(0, d) * 12));
    return [.83 + .17 * gold, .039 + .42 * gold + .39 * white, .006 + .017 * gold + .29 * white,
      film + scatter];
  };
}

// A rolling bank of smoke with a cool diffuse rim and light from below.
// The same cloudlets persist as they expand, split apart and lose density.
const random = rng(7401);
const lobes = Array.from({ length: 19 }, (_, i) => {
  const angle = (i + random()) * tau / 19;
  const r = .10 + .16 * random();
  return [r * cos(angle), r * sin(angle), .09 + .095 * random(), angle];
});
function smoke(index) {
  const t = (index - 32) / 11;
  const cloud = lobes.map(([x, y, size, a]) => [
    x * (.74 + .42 * t) + .044 * sin(2 * t + 4 * a),
    y * (.78 + .28 * t) + .078 * t * cos(3 * a + 1.6 * t), size,
  ]);
  return (x, y) => {
    const f = fbm(x, y - .13 * t, 6, 5, 114) - .5;
    const g = fbm(x + .19 * f, y + .17 * t, 9, 4, 118) - .5;
    const u = x + .23 * f + .058 * sin(9 * y - t * 2);
    const v = y + .19 * g;
    let p = 1 - hypot(u, v) * (4.5 + t);
    for (const [a, b, radius] of cloud) {
      p = max(p, 1 - sqrt(sq(u - a) + sq(v - b)) / radius);
    }
    const density = p + .68 * f + .33 * g - .32 * t;
    const rim = smooth(-.25, .32, y) * (1 - smooth(-.05, .55, density));
    const backlight = smooth(.23, -.42, y + f * .28) * sq(1 - t);
    const ash = .046 + .058 * (g + .5) + .104 * rim;
    return [ash + .58 * backlight, .93 * ash + .12 * backlight, .98 * ash + .058 * rim,
      .79 * smooth(-.44, .58, density)];
  };
}

function fleck(x, y) {
  const d = hypot((x + .085 * y + .011 * sin(11 * y)) * 10, y * 3.7);
  const hot = smooth(1.13, .18, d);
  return [1, .14 + .68 * hot, .014 + .22 * hot, hot + .35 * exp(-d * d * .42)];
}
function coal(x, y) {
  const edge = max(abs(x - .31 * y) * 4.7, abs(y + .15 * x) * 3.2, abs(x + y) * 3.3)
    + .42 * (noise(x, y, 9, 66) - .5);
  const heat = smooth(.96, .17, edge - .44 * y);
  return [1, .042 + heat * .37, .013, smooth(1.1, .83, edge) + .24 * exp(-edge * edge * .48)];
}
function glare(x, y) {
  const r = x * x + y * y;
  return [1, .15, .023, .52 * exp(-17 * r) + .48 * exp(-57 * r)];
}
function spark(x, y) {
  const r = hypot(x, y);
  const streak = exp(-abs(x) * 11 - abs(y) * 54) + exp(-abs(x) * 88 - abs(y) * 14);
  return [1, .42 + .47 * exp(-sq(r * 10)), .13, streak + .76 * exp(-sq(r * 8))];
}

const frames = [
  ...Array.from({ length: 16 }, (_, i) => flame(i)),
  ...Array.from({ length: 16 }, (_, i) => flame(i + 16)),
  ...Array.from({ length: 12 }, (_, i) => smoke(i + 32)),
  fleck, coal, glare, spark,
];
const size = 192;
png(new URL('sprite.png', import.meta.url), size * 8, size * 6, (u, v, i, j) => {
  const frame = Math.floor(i / size) + 8 * Math.floor(j / size);
  const x = (i % size + .5) / size - .5;
  const y = .5 - (j % size + .5) / size;
  const rgba = frames[frame](x, y);
  rgba[3] *= smooth(.481, .397, max(abs(x), abs(y)));
  return rgba;
});
