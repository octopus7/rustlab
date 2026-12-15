// Offline authoring for four-second General SFX clips. See ../DYNAMICS.md.
import { existsSync, writeFileSync } from 'node:fs';
import { deflateSync } from 'node:zlib';

const kinds = ['sprite', 'beam', 'plane', 'mesh', 'light', 'flash'];
const duration = 4, fps = 30, cameraKeys = duration * fps + 1;
const zero = [0, 0, 0], one = [1, 1, 1];

const material = `fn shade(p:vec3f, local:vec3f, n:vec3f, v:vec3f, uv:vec2f, c:vec4f, fx:vec4f, t:f32) -> vec4f {
    let sun = normalize(vec3f(-0.64, 0.65, -0.4));
    let light = vec3f(0.27, 0.31, 0.41) + vec3f(0.91, 0.78, 0.62) * max(dot(n, sun), 0.0);
    return vec4f(c.rgb * tile(uv).rgb * light, c.a);
}
`;

function check(ok, message) {
  if (!ok) throw new Error(message);
}

function finite(value, name) {
  check(Number.isFinite(value) && Number.isFinite(Math.fround(value)), `${name} must be a finite float32, got ${value}`);
  return value;
}

function vector(values, length, name) {
  check(Array.isArray(values) && values.length === length, `${name} must be an array of length ${length}`);
  for (let i = 0; i < length; i++) finite(values[i], `${name}[${i}]`);
  return values;
}

function text(value, name) {
  check(typeof value === 'string' && value.trim() && value.isWellFormed(), `${name} must be a non-empty Unicode string`);
}

function manifest({ title, description, channels, accent, atlas, layers, curve }) {
  text(title, 'title');
  text(description, 'description');
  text(channels, 'channels');
  check(vector(accent, 3, 'accent').every(x => x >= 0 && x <= 1), 'accent must be in 0..1');
  check(vector(atlas, 2, 'atlas').every(x => Number.isInteger(x) && x > 0)
    && atlas[0] * atlas[1] <= 0xffffffff, 'Invalid atlas dimensions');
  check(Array.isArray(layers) && layers.length >= 3 && layers.length <= 8, 'Expected 3..8 layers');
  for (const [i, name] of layers.entries()) text(name, `layers[${i}]`);
  check(Array.isArray(curve) && curve.length > 0, 'curve needs at least one key');
  let previous = -1;
  for (const [i, key] of curve.entries()) {
    const [t, a] = vector(key, 2, `curve[${i}]`);
    check(t >= 0 && t <= duration && Math.fround(t) > previous, `curve[${i}] time must increase within 0..4`);
    check(a >= 0 && a <= 1, `curve[${i}] opacity must be in 0..1`);
    previous = Math.fround(t);
  }
  const fields = { title, description, channels, accent, light: zero, atlas, curve, layers };
  return Object.entries(fields).map(([name, value]) =>
    `${name} = ${JSON.stringify(value).replaceAll('\x7f', '\\u007f')}\n`).join('');
}

// GFX2 uses little-endian words throughout, including the camera and track headers.
function floats(buffer, offset, values) {
  for (const x of values) offset = buffer.writeFloatLE(x, offset);
}

export class World {
  #folder;
  #manifest;
  #layers;
  #tiles;
  #camera;
  #tracks = [];
  #keys = 0;
  #objects = [];
  #vertices = 0;
  #texcoords = 0;
  #triangles = 0;
  #meshEvents = [];

  constructor(source, info) {
    this.#folder = new URL('./', source);
    this.#manifest = manifest(info);
    this.#layers = info.layers.length;
    this.#tiles = info.atlas[0] * info.atlas[1];
  }

  camera(sample) {
    check(typeof sample === 'function', 'camera needs a sampler');
    const data = Buffer.alloc(8 + cameraKeys * 32);
    data.write('GFX2');
    data.writeUInt32LE(cameraKeys, 4);
    for (let i = 0; i < cameraKeys; i++) {
      const name = `camera sample ${i}`;
      const { eye, aim, fov, roll = 0 } = sample(i / fps) ?? {};
      vector(eye, 3, `${name}.eye`);
      vector(aim, 3, `${name}.aim`);
      check(eye[1] >= 0.12, `${name} eye height must be at least 0.12 m`);
      check(Math.fround(eye[0]) !== Math.fround(aim[0]) || Math.fround(eye[2]) !== Math.fround(aim[2]),
        `${name} needs a nonvertical view`);
      finite(fov, `${name}.fov`);
      check(Math.fround(fov) > 0 && Math.fround(fov) < 180, `${name} fov must be between 0 and 180 degrees`);
      finite(roll, `${name}.roll`);
      floats(data, 8 + i * 32, [...eye, ...aim, fov, roll]);
    }
    this.#camera = data;
  }

  mesh(vertices, faces, uv) {
    const index = this.#objects.length;
    const name = `mesh${index}`;
    check(Array.isArray(vertices) && vertices.length >= 3, `${name} needs at least three vertices`);
    check(Array.isArray(faces) && faces.length, `${name} needs triangle faces`);
    check(uv === undefined || Array.isArray(uv) && uv.length === vertices.length, `${name} needs one UV per vertex`);
    check(index < 8192, 'Maximum 8192 objects per mesh.obj');
    check(this.#vertices + vertices.length <= 500000, 'Maximum 500000 vertices per mesh.obj');
    check(this.#triangles + faces.length <= 200000, 'Maximum 200000 faces per mesh.obj');
    const lines = [`o ${name}`];
    for (const [i, v] of vertices.entries()) lines.push('v ' + vector(v, 3, `${name}.v[${i}]`).join(' '));
    if (uv) {
      for (const [i, v] of uv.entries()) lines.push('vt ' + vector(v, 2, `${name}.vt[${i}]`).join(' '));
    }
    // OBJ positions and texture coordinates have independent, file-wide index spaces.
    for (const [i, face] of faces.entries()) {
      const triangle = vector(face, 3, `${name}.face[${i}]`);
      lines.push('f ' + triangle.map(j => {
        check(Number.isInteger(j) && j >= 0 && j < vertices.length, `${name}.face[${i}] invalid vertex ${j}`);
        const pos = this.#vertices + j + 1;
        return uv ? `${pos}/${this.#texcoords + j + 1}` : pos;
      }).join(' '));
    }
    this.#vertices += vertices.length;
    this.#texcoords += uv?.length ?? 0;
    this.#triangles += faces.length;
    this.#objects.push({ obj: lines.join('\n') + '\n', faces: faces.length });
    return index;
  }

  track(layer, kind, start, end, intervals, sample, { add = false, transparent = false, mesh = 0 } = {}) {
    const name = `track ${this.#tracks.length} (${kind})`;
    const type = kinds.indexOf(kind);
    check(type >= 0, `${name} unknown kind`);
    check(Number.isInteger(layer) && layer >= 0 && layer < this.#layers, `${name} invalid layer ${layer}`);
    finite(start, `${name}.start`);
    finite(end, `${name}.end`);
    check(start >= 0 && Math.fround(start) < Math.fround(end) && end <= duration, `${name} needs 0 <= start < end <= 4`);
    check(Number.isInteger(intervals) && intervals >= 1 && intervals <= 512, `${name} needs 1..512 intervals`);
    check(this.#tracks.length < 8192, 'Maximum 8192 tracks per effect');
    check(this.#keys + intervals + 1 <= 80000, 'Maximum 80000 keys per effect');
    check(typeof sample === 'function', `${name} needs a sampler`);
    check(typeof add === 'boolean' && typeof transparent === 'boolean', `${name} flags must be boolean`);
    check(Number.isInteger(mesh) && mesh >= 0 && (kind === 'mesh' ? mesh < this.#objects.length : mesh === 0),
      `${name} invalid mesh index ${mesh}`);

    const data = Buffer.alloc(28 + (intervals + 1) * 84);
    data.writeUInt32LE(layer, 0);
    data.writeUInt32LE(type, 4);
    data.writeUInt32LE((add ? 1 : 0) | (transparent ? 2 : 0), 8);
    data.writeUInt32LE(mesh, 12);
    data.writeFloatLE(start, 16);
    data.writeFloatLE(end, 20);
    data.writeUInt32LE(intervals + 1, 24);
    for (let i = 0; i <= intervals; i++) {
      const u = i / intervals;
      const key = `${name} sample ${i}`;
      const value = sample(i === intervals ? end : start + (end - start) * u, u);
      check(value && typeof value === 'object' && !Array.isArray(value), `${key} needs an object`);
      const { p = zero, q = zero, s = one, r = zero, c = one, a = 1, frame = 0, fx = [0, 0, 0, 0] } = value;
      const scale = typeof s === 'number' ? [s, s, s] : s;
      vector(p, 3, `${key}.p`);
      vector(q, 3, `${key}.q`);
      vector(scale, 3, `${key}.s`);
      vector(r, 3, `${key}.r`);
      vector(c, 3, `${key}.c`);
      vector(fx, 4, `${key}.fx`);
      finite(a, `${key}.a`);
      finite(frame, `${key}.frame`);
      check(a >= 0 && a <= 1, `${key} opacity ${a} outside 0..1`);
      check(type > 2 || frame >= 0 && frame <= this.#tiles - 1, `${key} frame ${frame} outside atlas`);
      floats(data, 28 + i * 84, [...p, ...q, ...scale, ...r, ...c, a, frame, ...fx]);
    }
    this.#tracks.push(data);
    this.#keys += intervals + 1;
    if (kind === 'mesh') {
      const n = this.#objects[mesh].faces;
      this.#meshEvents.push([Math.fround(start), n], [Math.fround(end), -n]);
    }
  }

  save() {
    check(this.#camera, 'Set a camera before saving');
    check(this.#tracks.length, 'Add at least one track before saving');
    // The renderer draws both endpoints. Count arrivals before departures at ties.
    let active = 0;
    this.#meshEvents.sort(([t, a], [u, b]) => t - u || b - a);
    for (const [t, change] of this.#meshEvents) {
      active += change;
      check(active <= 250000, `More than 250000 simultaneous mesh triangles at ${t} s`);
    }
    const obj = this.#objects.map(model => model.obj).join('');
    check(Buffer.byteLength(obj) <= 32 * 1024 * 1024, 'mesh.obj exceeds 32 MiB');
    const count = Buffer.alloc(4);
    count.writeUInt32LE(this.#tracks.length);
    const raw = Buffer.concat([this.#camera, count, ...this.#tracks]);
    const file = name => new URL(name, this.#folder);
    writeFileSync(file('motion.bin'), deflateSync(raw, { level: 9 }));
    if (obj) writeFileSync(file('mesh.obj'), obj);
    if (!existsSync(file('material.wgsl'))) writeFileSync(file('material.wgsl'), material);
    writeFileSync(file('effect.toml'), this.#manifest);
  }
}
