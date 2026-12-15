// Offline texture authoring for General SFX. PNG channels store linear values.
import { writeFileSync } from 'node:fs';
import { crc32, deflateSync } from 'node:zlib';

export const clamp = x => Math.max(0, Math.min(1, x));
const ease = t => t * t * (3 - 2 * t);
export const smooth = (a, b, x) => ease(clamp((x - a) / (b - a)));

function hash(n) {
  n = Math.imul(n ^ (n >>> 16), 0x7feb352d);
  n = Math.imul(n ^ (n >>> 15), 0x846ca68b);
  return ((n ^ (n >>> 16)) >>> 0) / 4294967296;
}

export function rng(seed) {
  return () => hash(seed = (seed + 0x9e3779b9) | 0);
}

const mix = (a, b, t) => a + (b - a) * t;
export function noise(u, v, period, seed = 0) {
  const x = (u - Math.floor(u)) * period;
  const y = (v - Math.floor(v)) * period;
  const i = Math.floor(x), j = Math.floor(y);
  const h = (a, b) => hash((a % period) * 16777619 + (b % period) * 314159 + seed * 65537);
  const f = ease(x - i);
  return mix(mix(h(i,j),h(i+1,j),f),mix(h(i,j+1),h(i+1,j+1),f),ease(y-j));
}

export function fbm(u, v, period, octaves = 5, seed = 0) {
  let sum = 0, w = 1, weight = 0;
  for (let i = 0; i < octaves; i++) {
    sum += noise(u, v, period, seed+i) * w;
    weight += w;
    w *= 0.5;
    period *= 2;
  }
  return sum / weight;
}

function chunk(name, data) {
  const bytes = Buffer.alloc(data.length + 12);
  bytes.writeUInt32BE(data.length, 0);
  bytes.write(name, 4, 4, 'ascii');
  data.copy(bytes, 8);
  bytes.writeUInt32BE(crc32(bytes.subarray(4, -4)), bytes.length - 4);
  return bytes;
}

export function png(file, w, h, pixel) {
  const head = Buffer.alloc(13);
  head.writeUInt32BE(w);
  head.writeUInt32BE(h,4);
  head[8] = 8;
  head[9] = 6;
  const stride = 4 * w + 1;
  const data = Buffer.alloc(stride * h);
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const c = pixel((x+.5)/w, (y+.5)/h, x, y);
      for (let i = 0; i < 4; i++) {
        if (!Number.isFinite(c[i])) throw new Error(`Nonfinite pixel at ${x},${y}`);
        data[y * stride + x * 4 + i + 1] = Math.round(clamp(c[i]) * 255);
      }
    }
  }
  writeFileSync(file, Buffer.concat([
    Buffer.from([137,80,78,71,13,10,26,10]), chunk('IHDR',head),
    chunk('IDAT', deflateSync(data,{level:9})), chunk('IEND',Buffer.alloc(0))
  ]));
}
