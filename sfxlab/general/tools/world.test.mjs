import assert from 'node:assert/strict';
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { pathToFileURL } from 'node:url';
import { inflateSync } from 'node:zlib';
import { World } from './world.mjs';

const info = {
  title: 'A "test" clip', description: 'Test motion.', channels: 'R depth',
  accent: [0.5, 0, 1], atlas: [2, 2], curve: [[0, 1], [4, 1]],
  layers: ['Mist', 'Rock', 'Light'],
};
const camera = t => ({ eye: [0, 2, 12 - t], aim: [0, 3, 0], fov: 43, roll: t / 2 });
const vertices = [[0, 16, 0], [-3, -7, 0], [1, 0, 0]];
const uv = [[0.5, 0], [0, 1], [1, 1]];

function fixture(t) {
  const dir = mkdtempSync(join(tmpdir(), 'sfx world-'));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  const file = name => join(dir, name);
  return { world: new World(pathToFileURL(file('bake.mjs')).href, info), file };
}

test('GFX2 encodes the full camera, track headers and samples in little-endian order', t => {
  const { world, file } = fixture(t);
  world.camera(camera);
  world.mesh(vertices, [[0, 1, 2]]);
  const mesh = world.mesh(vertices, [[2, 1, 0]], uv);
  const kinds = ['sprite', 'beam', 'plane', 'mesh', 'light', 'flash'];
  for (const [i, kind] of kinds.entries()) {
    world.track(i % 3, kind, 0.25, 3.75, 2, (seconds, u) => u === 0 ? {} : {
      p: [seconds, 1, 2], q: [3, 4, 5], s: 6, r: [7, 8, 9], c: [10, 11, 12],
      a: 1 - u, frame: 3 * u, fx: [13, 14, 15, 16],
    }, { mesh: i === 3 ? mesh : 0, add: !!(i & 1), transparent: !!(i & 2) });
  }
  world.save();
  const bytes = readFileSync(file('motion.bin'));
  world.save();
  assert.deepEqual(readFileSync(file('motion.bin')), bytes);
  const data = inflateSync(bytes);
  let offset = 4;
  const uint = () => data.readUInt32LE((offset += 4) - 4);
  const floats = n => Array.from({ length: n }, () => data.readFloatLE((offset += 4) - 4));
  assert.equal(data.toString('ascii', 0, 4), 'GFX2');
  assert.equal(uint(), 121);
  for (let i = 0; i <= 120; i++) {
    assert.deepEqual(floats(8), [0, 2, 12 - i / 30, 0, 3, 0, 43, i / 60].map(Math.fround));
  }
  assert.equal(uint(), 6);
  for (let i = 0; i < 6; i++) {
    assert.deepEqual([uint(), uint(), uint(), uint()], [i % 3, i, i & 3, i === 3 ? 1 : 0]);
    assert.deepEqual(floats(2), [0.25, 3.75]);
    assert.equal(uint(), 3);
    assert.deepEqual(floats(21), [0, 0, 0, 0, 0, 0, 1, 1, 1, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0]);
    for (const u of [0.5, 1]) {
      assert.deepEqual(floats(21), [0.25 + 3.5 * u, 1, 2, 3, 4, 5, 6, 6, 6, 7, 8, 9, 10, 11, 12, 1 - u, 3 * u, 13, 14, 15, 16]);
    }
  }
  assert.equal(offset, data.length);
});

test('manifest fields, independent OBJ index spaces and custom shader preservation', t => {
  const { world, file } = fixture(t);
  world.camera(camera);
  world.track(0, 'sprite', 0, 4, 1, () => ({}));
  world.save();
  assert.equal(existsSync(file('mesh.obj')), false);
  assert.match(readFileSync(file('material.wgsl'), 'utf8'), /fn shade\(/);
  const fields = readFileSync(file('effect.toml'), 'utf8').trim().split('\n');
  const parsed = Object.fromEntries(fields.map(line => {
    const [key, value] = line.split(' = ');
    return [key, JSON.parse(value)];
  }));
  assert.deepEqual(parsed, { ...info, light: [0, 0, 0] });
  writeFileSync(file('material.wgsl'), 'custom material');
  assert.equal(world.mesh(vertices, [[0, 1, 2]], uv), 0);
  assert.equal(world.mesh(vertices, [[1, 2, 0]]), 1);
  assert.equal(world.mesh(vertices, [[2, 1, 0]], uv), 2);
  world.save();
  assert.equal(readFileSync(file('material.wgsl'), 'utf8'), 'custom material');
  const obj = readFileSync(file('mesh.obj'), 'utf8');
  assert.deepEqual(obj.match(/^[of] .+$/gm), [
    'o mesh0', 'f 1/1 2/2 3/3', 'o mesh1', 'f 5 6 4', 'o mesh2', 'f 9/6 8/5 7/4',
  ]);
  assert.equal(obj.match(/^vt /gm).length, 6);
  assert.doesNotMatch(obj, /^vn /m);
});

test('invalid data is reported with context before any assets are written', t => {
  const { world, file } = fixture(t);
  assert.throws(() => new World(import.meta.url, { ...info, layers: [] }), /layers/);
  assert.throws(() => new World(import.meta.url, { ...info, curve: [[1, 1], [1, 0]] }), /curve/);
  assert.throws(() => world.save(), /camera/);
  assert.throws(() => world.camera(t => ({ ...camera(t), roll: Infinity })), /camera sample 0.roll/);
  assert.throws(() => world.mesh(vertices, [[0, 1, 3]]), /mesh0.face.*invalid vertex/);
  assert.throws(() => world.mesh(vertices, [[0, 1, 2]], []), /UV/);
  assert.throws(() => world.track(0, 'mesh', 0, 1, 1, () => ({})), /mesh index/);
  assert.throws(() => world.track(0, 'beam', 1, 1 + 1e-10, 1, () => ({})), /start/);
  assert.throws(() => world.track(0, 'beam', 0, 4, 513, () => ({})), /intervals/);
  assert.throws(() => world.track(0, 'beam', 0, 4, 1, () => ({ q: [0, 0, 1e40] })), /sample 0.q\[2\]/);
  assert.throws(() => world.track(0, 'beam', 0, 4, 1, () => ({ frame: 4 })), /frame/);
  world.camera(camera);
  assert.throws(() => world.save(), /track/);
  assert.equal(existsSync(file('motion.bin')), false);
});

test('mesh limits count overlapping instances including shared endpoints', t => {
  const { world, file } = fixture(t);
  world.camera(camera);
  const mesh = world.mesh(vertices, Array(1000).fill([0, 1, 2]));
  const add = (a, b) => world.track(0, 'mesh', a, b, 1, () => ({}), { mesh });
  for (let i = 0; i < 250; i++) add(0, 1);
  add(1.5, 4);
  world.save();
  const motion = readFileSync(file('motion.bin'));
  add(1, 2);
  assert.throws(() => world.save(), /simultaneous mesh triangles at 1 s/);
  assert.deepEqual(readFileSync(file('motion.bin')), motion);
});
