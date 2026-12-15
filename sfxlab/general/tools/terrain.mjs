// Six metres of basalt scree and rain-polished volcanic ash. Run with Node.
// Linear RG = normal XZ remapped to 0..1, B = reflectance, A = wetness.
import { mkdirSync } from 'node:fs';
import { clamp, fbm, noise, filteredPng as png, rng, smooth } from './texture.mjs';

const N = 1024, random = rng(724259);
const { abs, sin, cos, floor, ceil, hypot, max, min, PI } = Math;
const at = (x, z) => ((z & (N - 1)) * N) + (x & (N - 1));
const field = () => new Float32Array(N * N);
const height = field(), tone = field(), water = field(), grit = field();
const chips = field(), density = field(), fissure = field(), rock = field();

// Warp all strata together. Integer shears preserve periodicity while giving
// ash washed into ripples a preferred direction. Height units are texels.
for (let z = 0; z < N; z++) for (let x = 0; x < N; x++) {
  const i = at(x, z), u = x / N, v = z / N;
  const a = u + 0.115 * (fbm(u, v, 4, 5, 30) - .5);
  const b = v + 0.115 * (fbm(u, v, 5, 5, 47) - .5);
  const bank = fbm(a, b, 3, 5, 89) - .5;
  const wash = fbm(a + b, a - 3*b, 9, 4, 10) - .5;
  const gravel = fbm(a, b, 17, 4, 15) - .5;
  const ripple = abs(noise(a, a - 4*b, 15, 72) - .48);
  const dust = fbm(u + v, u - v, 99, 3, 80) - .5;
  const grain = random() + random() - 1;
  const wet = smooth(.085, -.27, bank + .45*wash + .23*gravel);
  const coarse = smooth(-.22, .22, gravel - .53*wash + .38*bank);
  const crust = smooth(.22, .81, coarse) * (1 - .76*wet);
  density[i] = coarse;
  grit[i] = grain;
  chips[i] = dust;
  water[i] = .055 + .81*wet + .07*dust;
  height[i] = 9*bank + 3.1*wash + 1.7*gravel + .84*ripple
    + (.55 + .9*crust)*dust + (.18 + .24*crust)*grain;
  tone[i] = .49 + .115*bank + .2*wash - .092*gravel + .086*ripple
    + .205*dust + (.099 + .082*crust)*grain - .075*wet;
}

// Progressive shrinkage fractures. Branches peter out in damp deposits.
function fracture(x, z, direction, length, width, depth) {
  let drift = direction, w = width;
  for (let step = 0; step < length; step++) {
    if (random() < .09) drift = direction + (random() - .5)*1.6;
    if (depth && random() < .019) {
      fracture(x, z, drift + (random() < .5 ? -1 : 1)*(.6 + random()),
        length*(.15 + .35*random()), .65*w, depth - 1);
    }
    const r = w * smooth(0, .09, step/length) * smooth(1, .68, step/length);
    for (let j = floor(z)-2; j <= z+2; j++) for (let k = floor(x)-2; k <= x+2; k++) {
      const i = at(k, j);
      const d = r + .46*grit[i] - hypot(k-x, j-z);
      fissure[i] = max(fissure[i], smooth(-.65, .65, d)*min(1, r*1.7));
    }
    const angle = drift + (random() - .5)*1.45;
    x += .83*cos(angle);
    z += .83*sin(angle);
    w = max(.36*width, min(1.35*width, w + (random() - .5)*.14));
  }
}
for (let i = 0; i < 23; i++) {
  fracture(N*random(), N*random(), random()*2*PI, 75 + 208*random(), .63 + .85*random(), 2);
}
for (let i = 0; i < height.length; i++) {
  const gap = fissure[i]*(1 - .81*water[i]);
  height[i] -= 1.85*gap;
  tone[i] -= .185*gap;
  water[i] += .15*gap;
}

// Each fragment is bounded by irregular broken edges and a slanted cap.
// Take the upper envelope of intersecting stones so loose chips settle into
// the gaps. Fine pits and wear correlate with the roughness of each rock.
function stone(x, z, radius) {
  const angle = random()*2*PI, c = cos(angle), s = sin(angle);
  const aspect = .42 + .54*random(), slope = .87 + 1.16*random();
  const high = .18 + .51*random(), tilt = (random() - .5)*.37;
  const albedo = random() < .13 ? .5 + .25*random() : .2 + .23*random();
  const rough = .45 + .55*random();
  const count = 5 + floor(4*random()), planes = [];
  for (let j = 0; j < count; j++) {
    const theta = (j + .61*random())*2*PI/count;
    planes.push([cos(theta), sin(theta), .71 + .29*random()]);
  }
  const span = ceil(radius*1.43 + 1);
  for (let b = floor(z)-span; b <= z+span; b++) for (let a = floor(x)-span; a <= x+span; a++) {
    const i = at(a, b);
    const u = ((a-x)*c + (b-z)*s)/radius;
    const v = ((b-z)*c - (a-x)*s)/(radius*aspect);
    let edge = 1.16 - hypot(u,v);
    if (edge < -.35) continue;
    for (const [px, pz, d] of planes) edge = min(edge, d - u*px - v*pz);
    const pore = smooth(.17, .43, -chips[i] + .15*grit[i])*rough;
    edge = edge*radius + (.26*radius + .75)*chips[i] + .38*grit[i];
    const h = min(slope*edge, radius*(high + tilt*u - .12*abs(v + .27*u))) - .7*pore;
    if (h <= rock[i]) continue;
    rock[i] = h;
    const cover = smooth(0, min(.78, .36*radius), h);
    const face = albedo + rough*(.24*chips[i] + .114*grit[i]) - .155*pore;
    tone[i] += (face - tone[i])*cover;
    water[i] *= 1 - .65*cover;
  }
}

// Most pieces are centimetre-scale. Debris fans collect next to a few
// larger blocks, interspersed with stretches of comparatively clean silt.
for (const [count, low, high] of [[32, 14, 35], [365, 6, 14], [2700, 2.5, 6], [22000, .8, 2.5]]) {
  for (let i = 0; i < count; i++) {
    let x, z;
    do {
      x = random()*N;
      z = random()*N;
    } while (random() > .13 + .85*density[at(floor(x), floor(z))]);
    const r = low + (high-low)*random()**2;
    stone(x, z, r);
    if (r > 5) {
      const dir = 2*PI*random();
      for (let k = 0; k < r; k++) {
        const a = dir + (random() - .5)*3.1, d = r*(.66 + 1.55*random());
        stone(x + d*cos(a), z + d*sin(a), .85 + r*.31*random()**2);
      }
    }
  }
}
for (let i = 0; i < height.length; i++) height[i] += rock[i];

// Horizon occlusion darkens stone contacts and hollows without baking a
// direction into the reflectance. Sample across both edges of the tile.
const rays = Array.from({length: 12}, (_, n) => {
  const a = n*PI/6;
  return [2, 4, 8, 15, 26].map(r => [Math.round(r*cos(a)), Math.round(r*sin(a)), 1/r]);
});
for (let z = 0; z < N; z++) for (let x = 0; x < N; x++) {
  const i = at(x, z);
  let shadow = 0;
  for (const ray of rays) {
    let slope = 0;
    for (const [dx, dz, inv] of ray) slope = max(slope, (height[at(x+dx, z+dz)] - height[i])*inv);
    shadow += slope / Math.sqrt(1 + slope*slope);
  }
  tone[i] *= 1 - .92*shadow/rays.length;
}

const offset = .45 - tone.slice().sort()[N*N/2];
const folder = new URL('../stage/', import.meta.url);
mkdirSync(folder, { recursive: true });
png(new URL('terrain.png', folder), N, N, (_, __, x, z) => {
  const i = at(x, z);
  const nx = (height[at(x-1,z)] - height[at(x+1,z)])*.5;
  const nz = (height[at(x,z-1)] - height[at(x,z+1)])*.5;
  const scale = .5 / Math.sqrt(1 + nx*nx + nz*nz);
  return [.5 + nx*scale, .5 + nz*scale, max(.15, min(.83, tone[i] + offset)), clamp(water[i])];
});
