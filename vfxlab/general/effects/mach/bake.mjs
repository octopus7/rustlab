// A high-speed research plane crosses a bank of humid air. The condensation
// rides on the fuselage, then separates under its own expansion and drag.
import { World } from '../../tools/world.mjs';
import { filteredPng as png, rng, fbm, noise, smooth } from '../../tools/texture.mjs';

const w = new World(import.meta.url, {
  title: 'Mach Cone',
  description: 'Water vapour condenses into a thick cone around a climbing jet, then bursts away in a widening ring.',
  channels: 'R cloud mass / G fine eddies / B streamlines / A erosion',
  accent: [.66, .84, 1], atlas: [4, 2],
  layers: ['Stratosphere jet', 'Thrusters', 'Compression', 'Vapour shell', 'Turbulence', 'Breakaway', 'Slipstream', 'Cirrus'],
  curve: [[0, 1], [4, 1]],
});
const { sin, cos, PI, hypot, atan2, asin, exp, abs } = Math, tau = 2 * PI;
const rand = rng(142332);
const add = (p, q) => p.map((v, i) => v + q[i]);
const round = p => p.map(x => +x.toFixed(6));
const sq = v => v * v;

png(new URL('surface.png', import.meta.url), 1024, 1024, (u, v) => {
  const x = fbm(u, v, 4, 5, 47) - .5, y = fbm(u, v, 6, 4, 34) - .5;
  const billow = fbm(u + .26*y, v + .22*x, 8, 6, 1);
  const curl = fbm(u + .12*x, v + .16*y, 21, 5, 19);
  const fibres = fbm(u + .18*x, 5*v + .32*y, 15, 5, 63);
  return [smooth(.16,.84,billow), smooth(.18,.82,curl), smooth(.2,.79,fibres),
    .8 * fbm(u + .31*x, v + .32*y, 5, 6, 67) + .2 * noise(u, v, 97, 15)];
});

png(new URL('sprite.png', import.meta.url), 1024, 512, (u, v) => {
  const k = Math.floor(u*4) + 4*Math.floor(v*2), seed = 33*k;
  const x = 2*(u*4 % 1)-1, y = 2*(v*2 % 1)-1;
  const edge = smooth(.98, .79, Math.max(abs(x), abs(y)));
  if (k === 5) return [1, 1, 1, edge * exp(-36*sq(y)-3*sq(x))];
  if (k === 6) return [1, 1, 1, edge * (.87*exp(-44*(sq(x)+sq(y)))+.41*exp(-6*(sq(x)+sq(y))))];
  if (k === 7) {
    const f = (x+1)*.5;
    const cells = .67+.29*cos(49*f/(1+f));
    const d = y/(.12 + .096*cells + .14*f);
    return [.77 - .45*f, .87, 1, smooth(0,.086,f) * (1-f) * cells * edge * exp(-sq(d))];
  }
  const a = fbm(x*.44, y*.44, 5, 5, seed) - .5, b = fbm(x*.44, y*.44, 4, 5, seed+5) - .5;
  const curl = fbm(x*.51+b*.4, y*.51-a*.39, 7, 6, seed+8);
  const fine = fbm(x*.58+a*.23, y*.58+b*.23, 14, 5, seed+11);
  const d = hypot(x+.46*b, y+.5*a);
  const volume = smooth(.93, .08, d) * smooth(.05, .87, curl*.62 + fine*.38 + .35 - .41*d);
  const light = .25 + .69*curl + .23*fine - .23*y;
  return [light, .04 + .93*light, .15 + .84*light, edge * volume];
});

function flight(t) {
  const p = [-45 + 17*t + 4.2*t*t, 93 + 1.55*t + .86*sin(t*1.45), -.58*t*t + .34*t];
  const dx = 17 + 8.4*t, dy = 1.55 + .86*1.45*cos(t*1.45), dz = -1.16*t+.34;
  const roll = .97 + .15*smooth(.15,1.72,t) - .52*smooth(2.07,2.71,t) + .38*smooth(2.63,3.67,t);
  return { p, r: [roll, -asin(dz/hypot(dx,dy,dz)), atan2(dy,dx)] };
}

function pt({p, r: [a,b,c]}, x, y, z) {
  [y,z] = [y*cos(a)-z*sin(a), z*cos(a)+y*sin(a)];
  [x,z] = [x*cos(b)+z*sin(b), z*cos(b)-x*sin(b)];
  return add(p, [x*cos(c)-y*sin(c), x*sin(c)+y*cos(c), z]);
}

w.camera(t => {
  const {p} = flight(t);
  const approach = smooth(-.13,1.84,t), release = smooth(1.84,2.75,t), follow = smooth(2.29,4.04,t);
  return {
    eye: add(p,[14 - 5.3*approach - 8*release - 21*follow, -5.23 - 2.18*approach + 8.4*follow, 17.3 + .38*approach + 5*release - 9.4*follow]),
    aim: add(p,[.85 - 3.4*release - follow, -.91 + .23*release, 0]),
    fov: 35.7 + 4.7*approach + 4.5*release - 6.4*follow, roll: -.21 + .05*cos(3*t) + .4*follow,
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
function hull(paint, z, rows, n = 24) {
  loft(rows, n, paint, ([x, y, ry, rz], c, s) => [x, y + c * ry, z + s * rz]);
}
function wing(paint, side, rows) {
  loft(rows, 14, paint, ([z, y, back, front, depth], c, s) =>
    [back + (front - back) * (.5 + .5 * c), y + s * depth * (.85 + .32 * c), side * z], side < 0);
}

hull(0, 0, [[-5.92,.04,.11,.32],[-5.1,.07,.34,.92],[-3.8,.11,.52,1.26],
  [-1.3,.06,.72,1.35],[.75,.04,.76,1.17],[2.35,.035,.7,.97],[3.92,-.009,.56,.7],
  [5.37,-.024,.39,.49],[7.09,-.063,.173,.214],[8.48,-.106,.016,.024]]);
hull(2, 0, [[-3.61,.39,.11,.45],[-.56,.651,.28,.59],[2.68,.62,.41,.673],
  [3.82,.51,.45,.621],[4.81,.35,.31,.504],[5.79,.187,.06,.28]]);
hull(3, 0, [[1.82,.774,.105,.28],[2.65,.83,.281,.52],[3.41,.778,.459,.567],
  [3.96,.716,.441,.532],[4.68,.529,.312,.47],[5.34,.325,.107,.347]]);
hull(5, 0, [[-6.72,.038,.075,.16],[-5.57,.11,.189,.38],[-3.32,.164,.26,.47]]);
for (const side of [-1, 1]) {
  // Cranked delta, a canted twin tail and a pair of short forward lifting surfaces.
  wing(8, side, [[.21,0,-5.45,4.88,.44],[1.01,-.03,-5.36,3.17,.42],
    [2.32,-.08,-4.78,.42,.309],[4.62,.027,-5.08,-2.47,.135],
    [5.43,.16,-5.33,-4.12,.069],[5.74,.52,-5.36,-5.02,.021]]);
  wing(7, side, [[.45,.015,1.77,4.64,.116],[1.04,.08,1.81,3.78,.084],[2.19,.2,1.58,2.05,.023]]);
  loft([[.98,.27,-5.51,-1.56,.141],[1.29,.79,-5.54,-2.72,.111],
    [2.11,2.17,-6.07,-4.81,.043],[2.24,2.39,-6.11,-5.29,.024]], 14, 1,
    ([z,y,back,front,d],c,s) => [back+(front-back)*(.5+.5*c),y,(z+s*d)*side], side > 0);
  const z = 1.31*side;
  hull(2, z, [[-5.85,-.186,.477,.494],[-4.52,-.18,.647,.716],[-2.11,-.168,.73,.78],
    [1.753,-.29,.496,.51],[2.104,-.313,.369,.41]]);
  hull(0, z, [[-5.46,-.14,.468,.57],[-4,-.131,.649,.762],[-2.01,-.114,.734,.76],
    [.78,-.161,.583,.611],[2.153,-.14,.222,.435]]);
  hull(5, z, [[-6.21,-.154,.434,.441],[-5.95,-.154,.466,.477],[-5.52,-.154,.551,.576]]);
  hull(4, z, [[-6.23,-.154,.358,.36],[-6.12,-.154,.37,.373]]);
  hull(6, side*5.69, [[-5.44,.47,.022,.029],[-5.24,.465,.067,.065],[-4.97,.462,.022,.03]],12);
}
w.track(0, 'mesh', 0, 4, 100, t => {
  const pose = flight(t);
  return {...pose, fx:[0,...pose.r]};
}, {mesh: w.mesh(vertices,faces,uv)});
for (const side of [-1,1]) {
  const z = side*1.31;
  w.track(1, 'beam', 0, 4, 120, t => {
    const power = smooth(.09,2.2,t) + .27*exp(-sq((t-2.18)*4));
    return {
      p: pt(flight(t),-5.87,-.154,z), q: pt(flight(t),-8.6-3.88*power-.311*sin(61*t),-.154,z),
      s: [2.97,.83,1], c: [.73,1.87,3.81], frame: 7,
    };
  }, {add:true});
  w.track(1, 'sprite', 0, 4, 96, t => ({
    p: pt(flight(t),-6.34,-.154,z), s: 2.73+.13*cos(49*t), frame: 6, c: [.23,1.01,3.14],
  }), {add:true});
  w.track(0, 'sprite', 0, 4, 96, t => ({
    p: pt(flight(t),-5.28,.49,5.71*side), s: 1.35, frame: 6, c: [.3,1.83,3.32],
  }), {add:true});
}

// The envelope initially travels with the aircraft. On release it coasts
// while the plane continues to accelerate, tearing the skirt into mist.
const release = 2.085;
function envelope(t) {
  const age = Math.max(0,t-release);
  const pose = flight(Math.min(t,release));
  const growth = smooth(.27,1.51,t);
  const surge = .11*exp(-sq((t-2.113)*10));
  const sx = .44 + .56*growth + age*.34;
  const sy = .27 + .73*growth + surge + age*1.21 + .015*sin(t*17.42);
  const x = -2.65*(1-growth) + age*(28.4 - 13.15*age);
  const p = add(pose.p,[x,age*.51,-age*2.23]);
  return {p, r:pose.r, s:[sx,sy,sy], age};
}

function shellMesh(rows, sides, profile) {
  const v = [], f = [], coords = [];
  for (let i=0; i<=rows; ++i) {
    const u = i/rows;
    const [x,r] = profile(u);
    for (let j=0; j<=sides; ++j) {
      const theta = tau*j/sides;
      v.push(round([x,r*cos(theta),r*sin(theta)]));
      coords.push(round([u,j/sides]));
      const a = i*(sides+1)+j;
      if (i && j) f.push([a-sides-2,a-1,a],[a-sides-2,a,a-sides-1]);
    }
  }
  return w.mesh(v,f,coords);
}
const outer = u => [2.43-8.14*u,.57+5.305*u**.86];
const inner = u => [1.96-7.73*u,.41+4.72*u**.91];
const lip = u => [-5.59-.71*sin(PI*u),5.76-4.91*u];
for (const [kind, profile, strength] of [[3,lip,.92],[2,inner,1],[1,outer,1]]) {
  const mesh = shellMesh(kind === 1 ? 37 : 29, kind === 1 ? 144 : 108, profile);
  w.track(3,'mesh',.26,3.29,99,t => {
    const e = envelope(t);
    return {...e, a:strength*smooth(.26,1.23,t)*smooth(3.22,2.24,t), fx:[kind,e.age,0,0]};
  }, {mesh,transparent:true});
}

// A smaller compression shoulder follows the cockpit before the main skirt tears off.
const shoulder = shellMesh(12,72,u => [4.55 - 3.7*u, .512 + 2.37*u**.78]);
w.track(2,'mesh',.42,2.68,80,t => ({
  ...flight(t), a:.34*smooth(.42,1.53,t)*smooth(2.68,2.13,t), fx:[4,0,0,0],
}), {mesh:shoulder,transparent:true});
const breakaway = shellMesh(15,120,u => [-2.01 - 2.17*u, 3.84 + 1.97*u]);
w.track(5,'mesh',1.98,2.83,45,t => {
  const e = envelope(t);
  const r = e.s[1] + e.age*.75;
  return {...e, s:[e.s[0],r,r], a:.67*smooth(1.98,2.14,t)*smooth(2.83,2.16,t), fx:[5,e.age,0,0]};
}, {mesh:breakaway,add:true});
w.track(5,'flash',2.012,2.297,16,t => ({a:exp(-sq((t-2.126)*23)), c:[.086,.12,.163]}));

// Turbulent parcels race down the slope. Their drift and rotation separate
// at the rear, with a second population launched along the expanding rim.
for (let i=0; i<1430; ++i) {
  const burst = i >= 1120;
  const start = burst ? release - .04 + .22*rand() : .19 + (release-.19)*rand();
  const life = burst ? .51 + .73*rand() : .224 + .36*rand();
  const phi = tau*rand(), swirl = (rand()-.5)*1.25, spin = (rand()-.5)*4.8;
  const begin = burst ? .28 + .67*rand() : .08 + .72*rand();
  const end = burst ? begin+.34*rand() : .92+.26*rand();
  const size = .94 + rand()*1.45, aspect = .65+rand()*.68;
  const frame = Math.floor(5*rand()), variation = rand();
  const offset = (rand()-.45)*.79;
  const strength = .24 + .28*rand();
  w.track(burst?5:4,'sprite',start,start+life,10,(t,u) => {
    const e = envelope(t);
    const theta = phi + swirl*u*(.67-.29*u);
    const f = begin + u*(end-begin);
    const [x,r] = outer(f);
    const radius = (r+offset)*e.s[1] + e.age*variation*(burst?9:1.5);
    const p = pt(e, (x-.7*u*u)*e.s[0], radius*cos(theta), radius*sin(theta));
    const light = .36 + .28*variation + .28*cos(theta+e.r[0]) - .11*sin(theta+e.r[0]);
    const d = size*(.52 + .82*f + u*u*.7)*e.s[1];
    const alpha = smooth(.17,1.04,t)*smooth(0,.23,u)*smooth(1,.41,u)*strength;
    return {p, s:[d,d*aspect,1], a:alpha, frame, r:[0,0,phi + spin*(t-start)],
      c:[.14 + 1.15*light, .31 + .86*light, .57 + .54*light]};
  });
}

// Short-lived wisps on the lifting surfaces precede and outlast the burst.
for (let i=0; i<422; ++i) {
  const start = 3.99*rand(), side = i%2 ? 1 : -1;
  const life = .156 + .174*rand(), z = side*(2.3+3.13*rand());
  const x = 2.54 - abs(z)*1.025, h = .29 + .24*rand();
  const frame = Math.floor(5*rand()), d = .93+1.32*rand(), angle = tau*rand();
  w.track(6,'sprite',start,Math.min(4,start+life),6,t => {
    const u = (t-start)/life;
    const p = pt(flight(t),x-u*7.14,h+u*.41,z*(1+.082*u));
    const size = (.45+u*1.35)*d;
    return {p,s:[size,size*.69,1],a:.48*smooth(0,.21,u)*smooth(1,.3,u)*smooth(4.12,3.31,t),
      r:[0,0,angle+u*.63],frame,c:[.84,1.02,1.32]};
  });
}

// Thin banks of cirrus hang in the distance. Closer ice crystals streak by
// in the opposite direction to make the changing speed legible.
for (let i=0; i<59; ++i) {
  const x = (rand()-.32)*301, y = 55+65*rand(), z = -18-87*rand();
  const d = 17+28*rand();
  for (let j=0; j<3; ++j) {
    const p = [x+d*(rand()-.5),y+d*(rand()-.5)*.18,z+rand()*8];
    const s = [d,d*(.076+.23*rand()),1], frame = Math.floor(5*rand());
    w.track(7,'sprite',0,4,1,() => ({p,s,frame,c:[.66,.67,.74],a:.15}));
  }
}
for (let i=0; i<98; ++i) {
  const home = flight(rand()*4).p;
  const p = add(home,[(rand()-.5)*25,(rand()>.45?1:-1)*(2.4+rand()*8),4+8*rand()]);
  const q = add(p,[2.34+rand()*7.2,.18*rand(),-.35*rand()]);
  const a = .032+.13*rand(), size = .073+.143*rand();
  w.track(6,'beam',0,4,1,() => ({p,q,s:size,a,frame:5,c:[.68,.88,1.22]}),{add:true});
}
w.save();
