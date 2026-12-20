// Metres, seconds. In the aircraft frame +X is starboard and the nose is -Z.
import { clamp } from '../../tools/texture.mjs';

export const rad = Math.PI / 180;
export const mix = (a, b, u) => a + (b - a) * u;
export const add = (a, b) => a.map((x, i) => x + b[i]);
export const mul = (a, f) => a.map(x => x * f);
export const lerp = (a, b, f) => a.map((x, i) => mix(x, b[i], f));
const { sin, cos, atan2, asin } = Math;

// Shape-preserving Hermite curves keep the wings off the ground between keys.
function curve(keys) {
  const slopes = keys.slice(1).map(([t, y], i) => (y - keys[i][1]) / (t - keys[i][0]));
  const d = keys.map((_, i) => {
    const a = slopes[i - 1] ?? slopes[0], b = slopes[i] ?? slopes.at(-1);
    return a * b > 0 ? 2 * a * b / (a + b) : 0;
  });
  return t => {
    let i = 0;
    while (i < keys.length - 2 && t > keys[i + 1][0]) ++i;
    const [t0, a] = keys[i], [t1, b] = keys[i + 1];
    const u = clamp((t - t0) / (t1 - t0));
    return mix(a, b, u * u * (3 - 2 * u))
      + (t1 - t0) * u * (1 - u) * ((1 - u) * d[i] - u * d[i + 1]);
  };
}

const descent = curve([[-1,-6],[0,-17],[.49,-32],[.89,-25],[1.2,-14],
  [1.43,-3.8],[1.62,0],[2.37,0],[2.63,4],[2.91,16],[3.29,37],[3.63,43],[4,39]]);
const bank = curve([[-1,-3],[0,-24],[.68,-57],[1.12,-36],[1.42,-16.5],
  [1.62,-11],[1.95,-8],[2.33,1],[2.58,9],[2.85,24],[3.35,61],[3.7,47],[4,20]]);
const incidence = curve([[-1,1],[.65,1.3],[1.24,4.5],[1.74,2.1],
  [2.22,1.6],[2.85,5.6],[3.35,3.8],[4,1.4]]);
const speed = curve([[-1,22],[0,32],[.7,45],[1.7,55],[2.43,57],[3,52],[4,40]]);

// Integrate the velocity vector. Trails sample this same path before frame 0.
const hz = 240;
const path = [[0, 0, 0, .68]];
for (let i = 1; i <= 5 * hz; ++i) {
  const t = (i - .5) / hz - 1, [x, y, z, a] = path[i - 1];
  const da = .57 * bank(t) * rad / hz, pitch = descent(t) * rad;
  const ds = speed(t) / hz, ground = ds * cos(pitch);
  path.push([x - ground * sin(a + da / 2), y + ds * sin(pitch),
    z - ground * cos(a + da / 2), a + da]);
}
const origin = path[Math.round(2.7 * hz)];
const memo = new Map();
export function flight(t) {
  if (memo.has(t)) return memo.get(t);
  const h = (1 + t) * hz, i = Math.min(path.length - 2, Math.max(0, Math.floor(h)));
  const [x, y, z, yaw] = lerp(path[i], path[i + 1], h - i);
  const p = [x - origin[0], 1.18 + y - origin[1], z - origin[2]];
  const pitch = (descent(t) + incidence(t)) * rad, roll = bank(t) * rad;
  const a = cos(yaw), b = sin(yaw), c = cos(pitch), d = sin(pitch);
  const e = cos(roll), f = sin(roll);
  // Roll about the nose, then pitch and yaw. Convert to the runtime's XYZ order.
  const right = [a*e + b*d*f, c*f, a*d*f - b*e];
  const up = [b*d*e - a*f, c*e, b*f + a*d*e];
  const tail = [b*c, -d, a*c];
  const r = [atan2(up[2], tail[2]), asin(-right[2]), atan2(right[1], right[0])];
  const offset = (x, y, z) => [x*a + z*b, y, z*a - x*b];
  const at = (x, y, z) => p.map((v, j) => v + right[j]*x + up[j]*y + tail[j]*z);
  const pose = { p, r, yaw, pitch, roll, offset, at };
  memo.set(t, pose);
  return pose;
}

// A single tracking shot, crossing the wing and settling into the slipstream.
const bearing = curve([[0,141],[.56,121],[1.12,89],[1.7,36],[2.32,5],
  [2.7,-3],[3.2,-25],[3.65,-46],[4,-55]]);
const distance = curve([[0,16.4],[.7,14.4],[1.2,13.4],[1.7,12.2],
  [2.31,12.77],[2.69,13.3],[3.21,15.45],[3.54,16.7],[4,22]]);
const elevation = curve([[0,-4.8],[.56,-1.7],[1.21,1.6],[1.7,3.65],
  [2.45,1.85],[2.85,1.35],[3.3,-2.6],[3.72,-8],[4,-13]]);
const lens = curve([[0,34],[.69,39],[1.24,38.5],[1.76,39],[2.47,43],[3.23,42],[4,34]]);
const tilt = curve([[0,-7],[.64,9],[1.37,4],[1.88,-4],[2.6,-2],[3.4,-10],[4,3]]);
const lead = curve([[0,.17],[.7,.61],[1.04,.74],[1.4,-.03],[1.7,.1],[2.3,.36],[3.3,.42],[4,.14]]);
const focusHeight = curve([[0,-.1],[.68,.86],[.94,.83],[1.26,.015],[1.65,-.34],
  [2.3,.14],[2.83,-.29],[3.21,-.84],[3.52,-.71],[4,.06]]);
export function camera(t) {
  const { p, offset } = flight(t), angle = rad * bearing(t), d = distance(t);
  return {
    eye: add(p, offset(d * sin(angle), elevation(t), d * cos(angle))),
    aim: add(p, offset(0, focusHeight(t), lead(t))),
    fov: lens(t), roll: rad * tilt(t),
  };
}
