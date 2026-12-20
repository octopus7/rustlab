// Run with node bake.mjs. All periodic fields and the particle flipbook are baked offline.
import { writeFileSync } from 'node:fs';
import { png, noise, fbm, rng, clamp, smooth } from '../../tools/texture.mjs';

const path = file => new URL(file, import.meta.url);
const tau = 2 * Math.PI;
const wrap = (x, n) => (x % n + n) % n;
const dim = 512;

// Distance to a stone joint, in texels. Both jitter and the face tint wrap at tile edges.
function joints(n, seed) {
    const random = rng(seed);
    const cells = Array.from({ length: n * n }, () =>
        [0.06 + 0.88 * random(), 0.06 + 0.88 * random(), random()]);
    return (u, v) => {
        const x = u * n, y = v * n;
        let near = 99, next = 99, ax, ay, bx, by, face;
        for (let j = Math.floor(y) - 1; j <= Math.floor(y) + 1; ++j) {
            for (let i = Math.floor(x) - 1; i <= Math.floor(x) + 1; ++i) {
                const [sx, sy, tone] = cells[wrap(i, n) + n * wrap(j, n)];
                const dx = i + sx - x, dy = j + sy - y;
                const d = dx * dx + dy * dy;
                if (d < near) {
                    next = near; bx = ax; by = ay;
                    near = d; ax = dx; ay = dy; face = tone;
                } else if (d < next) {
                    next = d; bx = dx; by = dy;
                }
            }
        }
        return [(next - near) * dim / (2 * n * Math.hypot(ax - bx, ay - by)), face];
    };
}

const faults = joints(5, 997), hairlines = joints(13, 3329);
const tone = new Float32Array(dim * dim);
const fissure = new Float32Array(dim * dim);
const relief = new Float32Array(dim * dim);
for (let y = 0; y < dim; ++y) {
    for (let x = 0; x < dim; ++x) {
        const i = x + y * dim, u = (x + 0.5) / dim, v = (y + 0.5) / dim;
        const warp = fbm(u, v, 3, 6, 12) - 0.5;
        const grit = noise(u, v, 437, 82);
        const rough = fbm(u, v, 41, 4, 519);
        const a = u + 0.13 * warp + 0.015 * (rough - 0.5);
        const b = v + 0.11 * (fbm(u, v, 4, 6, 67) - 0.5) + 0.004 * (grit - 0.5);
        const [d, face] = faults(a, b);
        const [dd] = hairlines(a + 0.021 * rough, b);
        const wear = fbm(u, v, 6, 4, 39);
        const width = 0.55 + 2.6 * smooth(0.32, 0.72, wear) + 0.75 * rough;
        const gap = 1 - smooth(0.24 * width, width + 0.8, d);
        const bevel = 1 - smooth(0.35 * width, width + 3.7, d);
        const branch = (1 - smooth(0.08, 1.45, dd)) * smooth(0.41, 0.67, wear + 0.19 * warp);
        const grain = 0.55 * grit + 0.45 * rough;
        const pit = smooth(0.77, 0.95, grain);
        const seam = Math.max(gap, 0.77 * branch, 0.52 * pit);

        // Folded bedding with occasional thin, pale calcite inclusions.
        const bed = 8 * b + 2 * a + 1.58 * warp + 0.19 * (rough - 0.5);
        const sediment = Math.sin(tau * bed) + 0.34 * Math.sin(3 * tau * bed + 1.3);
        const vein = (1 - smooth(0.018, 0.092, Math.abs(bed - Math.round(bed)))) *
            smooth(0.21, 0.66, fbm(u, v, 4, 3, 241));
        const flint = fbm(u, v, 9, 5, 905);
        tone[i] = clamp(0.49 + 0.23 * (face - 0.5) + 0.35 * (flint - 0.5) +
            0.059 * sediment + 0.28 * vein + 0.43 * (grain - 0.5) + 0.12 * (bevel - gap));
        fissure[i] = seam;
        relief[i] = 0.91 * flint + 0.53 * rough + 0.12 * grit + 0.16 * face +
            0.11 * vein + 0.08 * sediment - 0.77 * bevel - 0.41 * seam;
    }
}
const height = (x, y) => relief[wrap(x, dim) + dim * wrap(y, dim)];
png(path('surface.png'), dim, dim, (u, v, x, y) => {
    const i = x + y * dim;
    return [tone[i], fissure[i],
        0.5 + 0.49 * (height(x - 1, y) - height(x + 1, y)),
        0.5 + 0.49 * (height(x, y - 1) - height(x, y + 1))];
});

// Twelve frames of rolling mineral dust. The same noise field advects throughout.
function plume(x, y, t) {
    const r = Math.hypot(x, y);
    const curl = (0.45 - r) * t * 2.9;
    const a = x * Math.cos(curl) - y * Math.sin(curl);
    const b = y * Math.cos(curl) + x * Math.sin(curl);
    const p = a + 0.17 * fbm(x, y + 0.12 * t, 3, 4, 84);
    const q = b + 0.23 * t + 0.19 * fbm(x, y, 4, 4, 17);
    const billow = fbm(p, q, 5, 5, 992);
    const speck = fbm(p, q, 26, 3, 117);
    const shape = 1 - smooth(0.03, 0.35 + 0.13 * t, r);
    const density = shape * (0.25 + billow * 0.85 + 0.32 * speck) - 0.23 * t;
    const value = 0.51 + 0.69 * billow + 0.14 * speck - 0.25 * y;
    return [value, value, value, smooth(0.08, 0.97, density)];
}

const random = rng(6503);
const gritCloud = Array.from({ length: 25 }, () => {
    const a = random() * tau, d = 0.39 * random() ** 0.7;
    return [d * Math.cos(a), d * Math.sin(a), 0.011 + random() ** 2 * 0.049, random() * tau];
});
function gritParticle(x, y) {
    let alpha = 0, tone = 1;
    for (const [u, v, r, a] of gritCloud) {
        const dx = x - u, dy = y - v;
        if (Math.abs(dx) > r || Math.abs(dy) > r) continue;
        const p = (dx * Math.cos(a) + dy * Math.sin(a)) / r;
        const q = (dy * Math.cos(a) - dx * Math.sin(a)) / r;
        const edge = Math.max(p * 1.4, -p * 1.9, Math.abs(q) + Math.abs(p + 0.12) * 0.65);
        const coverage = 1 - smooth(0.65, 1.04, edge);
        if (coverage > alpha) {
            alpha = coverage;
            tone = p + q * 0.56 > 0.1 ? 0.4 : 0.98;
        }
    }
    return [tone, tone, tone, alpha];
}
png(path('sprite.png'), 512, 512, (u, v, px, py) => {
    const tile = Math.floor(px / 128) + 4 * Math.floor(py / 128);
    const x = u * 4 % 1 - 0.5, y = v * 4 % 1 - 0.5;
    if (tile < 12) return plume(x, y, tile / 11);
    if (tile === 12) return gritParticle(x, y);
    if (tile === 13) {
        const r = Math.hypot(x, y);
        const halo = 0.37 * Math.exp(-28 * r * r) * (1 - smooth(0.33, 0.47, r));
        const core = 1 - smooth(0.08, 0.16, Math.abs(x) * 1.3 + Math.abs(y) * 0.77);
        return [1, 0.64 + 0.36 * core, 0.34 + 0.66 * core, halo + core];
    }
    if (tile === 14) {
        const d = Math.max(Math.abs(y + x * 0.21) * 1.22, x - 0.1, -x * 1.45,
            0.85 * x + 0.78 * y, -x - 0.65 * y);
        const light = y > 0.6 * x ? 0.44 : x + 0.4 * y > 0.14 ? 0.71 : 1;
        return [light, light, light, 1 - smooth(0.31, 0.34, d)];
    }
    return plume(x * 0.91, y * 1.09, 0.42);
});

// Irregular cleavage fragment. Each supporting triangle of the convex hull
// faces away from the interior. Check that every edge meets exactly two faces.
const vertices = [
    [-0.18, 0.00, 0.15], [0.27, 0.05, 0.14], [0.14, 0.09, -0.23],
    [-0.39, 0.24, -0.11], [-0.34, 0.52, 0.20], [0.05, 0.41, 0.32],
    [0.37, 0.34, 0.04], [0.23, 0.47, -0.25], [-0.24, 0.73, -0.18],
    [-0.14, 0.91, 0.08], [0.04, 1.00, -0.09], [0.22, 0.69, 0.09],
];
const sub = (a, b) => a.map((v, i) => v - b[i]);
const cross = ([a,b,c], [x,y,z]) => [b*z-c*y, c*x-a*z, a*y-b*x];
const dot = (a, b) => a.reduce((sum, v, i) => sum + v * b[i], 0);
const lines = vertices.map(v => 'v ' + v.join(' '));
const edges = new Map();
for (let i = 0; i < vertices.length; ++i) {
    for (let j = i + 1; j < vertices.length; ++j) {
        for (let k = j + 1; k < vertices.length; ++k) {
            const a = vertices[i];
            const n = cross(sub(vertices[j], a), sub(vertices[k], a));
            const side = vertices.map(p => dot(n, sub(p, a)));
            const outside = Math.max(...side) < 1e-7;
            if (!outside && Math.min(...side) < -1e-7) continue;
            const face = outside ? [i, j, k] : [i, k, j];
            lines.push('f ' + face.map(x => x + 1).join(' '));
            for (const edge of [[i,j],[j,k],[i,k]]) {
                const key = edge.join(',');
                edges.set(key, (edges.get(key) ?? 0) + 1);
            }
        }
    }
}
if (![...edges.values()].every(n => n === 2)) throw Error('Open stone fragment');
writeFileSync(path('mesh.obj'), lines.join('\n') + '\n');
