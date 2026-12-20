// Bake from the repository root with node vfxlab/general/effects/fireball/bake.mjs.
import { World } from '../../tools/world.mjs';
import { clamp, fbm, noise, filteredPng as png, rng, smooth } from '../../tools/texture.mjs';

const { abs, cos, exp, floor, hypot, max, min, PI, sin, sqrt } = Math;
const TAU = 2 * PI;
const mix = (a, b, t) => a + (b - a) * t;
const sq = x => x * x;
const random = rng(0x7af175);
const range = (a, b) => mix(a, b, random());
const file = name => new URL(name, import.meta.url);
const size = 240;

// A small periodic volume lets the baking pass advect many octaves along
// each ray without calling a hash for every octave of every sample.
function turbulence() {
  const roll = rng(61872);
  const field = new Float32Array(128 ** 3);
  for (let step = 32, gain = 1; step >= 1; step /= 2, gain *= .57) {
    const n = 128 / step;
    const lattice = Float32Array.from({length:n ** 3}, () => (roll() * 2 - 1) * gain);
    const fade = Array.from({length:step}, (_, i) => smooth(0, step, i));
    for (let z = 0; z < 128; z++) {
      const fz = fade[z % step];
      const a = floor(z / step) * n * n, b = (a + n * n) % lattice.length;
      for (let y = 0; y < 128; y++) {
        const fy = fade[y % step];
        const c = floor(y / step) * n, d = (c + n) % (n * n);
        function yz(i) {
          return mix(mix(lattice[a+c+i], lattice[a+d+i], fy),
                     mix(lattice[b+c+i], lattice[b+d+i], fy), fz);
        }
        let left = yz(0), index = (128 * z + y) * 128;
        for (let i = 1; i <= n; i++) {
          const right = yz(i % n);
          for (let j = 0; j < step; j++) field[index++] += mix(left, right, fade[j]);
          left = right;
        }
      }
    }
  }
  return (x, y, z) => {
    const i = floor(x), j = floor(y), k = floor(z);
    const a = i & 127, b = (i+1) & 127;
    const c = (j & 127) * 128, d = ((j+1) & 127) * 128;
    const e = (k & 127) * 16384, f = ((k+1) & 127) * 16384;
    const u = x-i, v = y-j, w = z-k;
    return mix(mix(mix(field[e+c+a], field[e+c+b], u), mix(field[e+d+a], field[e+d+b], u), v),
               mix(mix(field[f+c+a], field[f+c+b], u), mix(field[f+d+a], field[f+d+b], u), v), w);
  };
}

// March a toroidal roll of fuel toward its dark, cooling outer crust.
// Two different volumes supply the lobes. The third is neutral ash, lit
// from the upper left so it can also be tinted as low airborne dust.
function volume(field, frame) {
  const ash = frame >= 44;
  const age = ash ? (frame - 44) / 11 : frame >= 24 ? (frame - 24) / 19 : frame / 23;
  const seed = ash ? 17 : frame >= 24 ? 48 : 91;
  const spin = (ash ? -.69 : 1) * (age - .38) * 2.35;
  const temp = 1.01 - .90 * age - .55 * smooth(.68, 1, age);
  const step = 1 / 32;
  return (x,y) => {
    if (x*x + y*y > .955) return [0,0,0,0];
    const fine = fbm(x+.11 * age, y-.38 * age, 18, 4, seed) - .5;
    const curl = fbm(x + .052*fine, y + .21*age, 11, 4, seed+7) - .5;
    x += .034 * fine + .044 * curl;
    y += .061 * fine;
    let r = 0, g = 0, b = 0, transmittance = 1;
    // A stationary sub-step dither suppresses contouring on grazing rays.
    const offset = noise(x,y,154,202) * step;
    for (let z = 1-offset; z >= -1 && transmittance > .009; z -= step) {
      const radial = sqrt(x*x + z*z + .00001);
      const radius = sqrt(radial*radial + y*y);
      if (radius > 1.02) continue;
      const dx = radial-.46, dy = y-.05;
      const angle = spin / (1 + 6*(dx*dx + dy*dy));
      const sa = sin(angle), ca = cos(angle);
      const f = (.46 + dx*ca - dy*sa) / radial;
      const u = x * f * 92 + seed, v = (dx*sa + dy*ca) * 92 - 14*age;
      const w = z * f * 92 + age*9;
      const warp = field(u*.78,v*.78,w*.78);
      const lump = field(u + warp*22, v + warp*15 + seed, w - warp*23);
      const eddy = field(w*2.18 + warp*28, u*2.18 - lump*15, v*2.18 + seed);
      const edge = .632 + .221*lump + .088*eddy + .055*warp - radius + .045*fine;
      if (edge < -.068) continue;
      const thickness = smooth(-.068, .092, edge);
      const opacity = thickness * (ash ? .31 : .465) * (1 - .22*age);
      const weight = opacity * transmittance;
      transmittance *= 1-opacity;
      const sun = smooth(-.54,1, y-x + .38*eddy - .7*thickness);
      const bounce = .017 + .045*sun + .017*(.8+warp) + .017*(1-thickness);
      if (ash) {
        const shade = .028 + .095*sun + .026*(.65 + eddy) + .012*(1-thickness);
        r += weight * shade;
        g += weight * (shade*.95 + .006);
        b += weight * (shade*.88 + .018);
      } else {
        const fuel = field(v*1.42 + lump*26, w*1.42 + 13*age, u*1.42 + warp*25);
        const heat = clamp(temp + .48*fuel + .18*eddy + .15*lump + .69*(.62-radius)
          - .107*y + .41*fine - .19*curl - .116*(1-thickness));
        const hot = heat*heat;
        const gold = hot*hot;
        // The runtime tint restores HDR above the linear PNG range.
        r += weight * (bounce + 6.2*hot);
        g += weight * (bounce*.82 + .34*hot + 3.04*gold*heat);
        b += weight * (bounce*.84 + .036*hot + 1.07*gold*gold);
      }
    }
    const a = 1-transmittance, d = max(.001,a);
    return ash ? [r/d,g/d,b/d,a] : [r/(6.3*d),g/(3.5*d),b/(1.2*d),a];
  };
}

// The first and last columns are the foot and tip of a projected finger.
// A pair of offset curls causes the edge to tear into luminous shreds.
function finger(x, y) {
  const u = (x+1)*.5;
  const n = fbm(.39*x,y,6,6,33)-.5;
  const f = fbm(x*.46 + .46*n,y+.18*n,14,4,53)-.5;
  const v = y + .4*n + .32*f + .10*sin(9*x)*u;
  const fuel = 1-.66*u + .72*n + .5*f - abs(v)*1.8;
  return [1,.034+.55*sq(clamp(fuel)),.017+.28*clamp(fuel)**5,
    smooth(-.15,.45,fuel)*smooth(1,.69,u+.18*f)*smooth(0,.12,u)];
}

function garnish(frame,x,y) {
  const d = hypot(x,y);
  switch (frame) {
    case 56: return finger(x,y);
    case 57: {
      const core = exp(-4*sq(y));
      return [1,.32+.54*core,.06+.25*core,
        smooth(-.94,.4,x)*smooth(.97,.55,x)*(core+.21*exp(-1.35*sq(y)))];
    }
    case 58: return [1,1,1,.60*exp(-8*d*d)+.4*exp(-36*d*d)];
    case 59: {
      const fissures = fbm(.74*x,.74*y,8,5,6);
      const rim = abs(d-.54+.31*(fissures-.5));
      return [.7,.57,.54,clamp(.84*smooth(.74,.18,d+.31*(fissures-.5))+.4*exp(-sq(21*rim)))];
    }
    case 60: {
      const fleck = fbm(x,y,7,5,91)-.5;
      const ring = d-.81+.066*fleck;
      return [1,.77,.51,(.72+fleck)*(.54*exp(-sq(31*ring)) + .46*exp(-sq(11*ring)))];
    }
    case 61: return [1,.84,.56,exp(-abs(4*x)-abs(16*y)) + exp(-sq(25*y)-sq(2*x))*.5];
    case 62: return finger(-x,-y);
    case 63: {
      const q = d+.51*(noise(x,y,3,22)-.5);
      const core = smooth(.59,.2,q);
      return [1,.10+.64*core,.045+.28*core,core+.36*exp(-6*d*d)];
    }
  }
}


function textures() {
  const field = turbulence();
  const flames = Array.from({length:56}, (_,i) => volume(field,i));
  png(file('sprite.png'),size*8,size*8, (u,v,i,j) => {
    const frame = floor(i/size) + 8*floor(j/size);
    const x = 2*((i%size+.5)/size)-1, y = 1-2*((j%size+.5)/size);
    const rgba = frame < 56 ? flames[frame](x,y) : garnish(frame,x,y);
    rgba[3] *= smooth(.98,.84,max(abs(x),abs(y)));
    return rgba;
  });
  png(file('surface.png'),512,512,(u,v) => {
    const bend = fbm(u,v,3,5,30)-.5;
    const ash = fbm(u+.19*bend,v-.21*bend,8,5,43);
    const mineral = fbm(u,v,19,5,7);
    const veins = abs(fbm(u+.15*bend, v+.11*ash, 5, 5, 229)-.5);
    return [ash,mineral,.24+.76*fbm(u,v,32,4,5),smooth(.063,.004,veins)*smooth(.34,.64,ash)];
  });
}
if (!process.argv.includes('--motion')) textures();

const w = new World(import.meta.url, {
  title:'Fireball Explosion',
  description:'A ground flash throws out incandescent jets. A second pocket ignites beneath the rolling crown of smoke.',
  channels:'R ash / G mineral grain / B roughness / A molten seams',
  accent:[1,.43,.16], atlas:[8,8],
  layers:['Fireball','Afterburn','Flame jets','Smoke column','Dust wave','Rock debris','Embers','Light'],
  curve:[[0,1],[4,1]],
});
const add = {add:true};
const rise = (speed, t) => 1 - exp(-speed*max(0,t));
const fade = (u, first=.10, last=.75) => smooth(0,first,u)*smooth(1,last,u);
const from = (p,d,s) => p.map((v,i) => v+d[i]*s);
const azimuth = (a,y,r) => [cos(a)*r,y,sin(a)*r];
const toss = (p, v, t, drag=1.15, gravity=9.81) => {
  const out = from(p,v,rise(drag,t)/drag);
  out[1] -= gravity*(t-rise(drag,t)/drag)/drag;
  return out;
};

// A short damped kick on the two largest pressure fronts.
w.camera(t => {
  const kick = time => time < 0 ? 0 : exp(-6*time)*sin(34*time);
  const jolt = kick(t-.135) + .6*kick(t-1.31);
  return {
    eye:[1.38-1.4*t,2.17+.36*t+.11*jolt,14.1+2.45*rise(1.1,t)+.14*jolt],
    aim:[.10*t+.07*jolt,2.12+1.82*rise(1.05,t)+.13*jolt,0],
    fov:38.2+3.4*rise(1.65,t),roll:.006*jolt,
  };
});

// Nested billows roll outward, then lift as a single mass. Each billow
// has an independent burn rate and cools into its own opaque smoke.
function billow(layer,start,life,root,throwBy,diameter,lift,speed,heat=1,phase=0) {
  const first = random() < .5 ? 0 : 24;
  const count = first === 0 ? 23 : 19;
  const rot = range(-2.3,2.3), tumble = range(.28,1.04)*(throwBy[0]<0 ? 1 : -1);
  const noiseSeed = range(0,TAU), aspect = range(.86,1.24);
  const jet = layer===2;
  w.track(layer,jet?'beam':'sprite',start,min(4,start+life),24,(t,u)=>{
    const dt = t-start;
    const outward = rise(speed,dt);
    const p = from(root,throwBy,outward);
    p[0] += (.09 + .33*u)*dt + sin(3.8*u+noiseSeed)*diameter*.042*outward;
    p[1] += lift*dt*(.64+.36*u);
    const size = diameter*(.14+.70*rise(speed*1.54,dt)+.38*u);
    const hot = heat*(.60+.46*smooth(.08,.61,u))*(1-.14*u);
    const spread = size/Math.hypot(...throwBy);
    return {
      p:jet?from(p,throwBy,-1.42*spread):p,
      q:jet?from(p,throwBy,.61*spread):[0,0,0],
      s:jet?[size*1.21,size*.39*aspect,1]:[size,size*aspect,1], r:[0,0,rot+tumble*u],
      c:[5.51*hot,1.96*hot,.56*hot],a:fade(u,.077,jet?.37:.71)*(jet?.73:1),
      frame:first+count*clamp(phase+u*(1-phase)),
    };
  });
}

const center = [0,.38,0];
billow(0, .04,2.61,center,[.12,2.44,-.55],6.94,1.84,4.04,1.16);
billow(0, .09,2.98,center,[-.92,3.66,-.75],5.24,1.76,3.18,.86,.11);
billow(0, .16,2.49,center,[1.36,3.01,.39],4.26,1.45,3.12,.96,.06);
for (let i=0;i<9;i++) {
  const a = TAU*i/9 + range(-.15,.15);
  const arm = azimuth(a, range(.12,2.06),range(1.56,3.60));
  billow(0,range(.05,.33),range(1.52,2.38),center,arm,range(2.26,4.47),
    range(.75,1.68),range(3.7,6.1),range(.72,1.13),range(.07,.22));
}

const pockets = [
  // Ignition, centre, scale, relative emission.
  [.04,center,1,1],
  [.69,[1.29,.66,.25],.46,.44],
  [1.18,[-1.03,.66,1.16],.82,.81],
  [1.47,[1.13,.44,1.44],.66,.58],
  [2.11,[-1.78,.27,.55],.35,.27],
  [2.59,[.67,.28,.62],.28,.19],
];
for (const [start,p,scale,intensity] of pockets) {
  if (start > .05) {
    const sign = Math.sign(p[0]);
    billow(1,start,1.15+scale*.96,p,[sign*1.2*scale,scale*2.67,-.09],
      scale*5.58,1.53*scale,5.8,1.14);
    for (let i=0;i<4;i++) {
      const spread = azimuth(i*1.57+range(-.42,.42),range(.24,2.65)*scale,range(.7,2.45)*scale);
      spread[0] += sign*.69*scale;
      billow(1,start+range(.04,.28),range(.77,1.21)+scale*.72,p,spread,
        scale*range(2.73,4.4),scale*range(.79,1.56),range(5.14,7),range(.7,1.25),range(0,.19));
    }
  }
  // Split the white flash from the slower diffuse red ground bounce.
  w.track(7,'flash',start,start+.34,14,(t,u)=>({
    c:[.38,.203,.085],a:intensity*fade(u,.07,.09)*exp(-5.2*u),
  }));
  w.track(7,'light',start,min(4,start+1.65),20,(t,u)=>({
    p,s:(8+8*rise(11,t-start))*scale,c:[3.96,.86,.14],
    a:intensity*fade(u,.064,.24)*(.38+.62*exp(-6*u)),
  }));
  w.track(7,'sprite',start,start+.4,10,(t,u)=>({
    p:from(p,[0,.24,1.75],scale),s:scale*(.32+rise(7,u)*7.25),frame:58,
    c:[12.5,6.1,1.92],a:fade(u,.11,.14)*exp(-4.48*u),
  }),add);
  w.track(7,'sprite',start,start+.57,10,(t,u)=>({
    p:from(p,[0,.16,2.1],scale),s:[scale*(5.6+11*u),1.23*scale,1],frame:61,
    c:[6.27,2.63,.53],a:fade(u,.09,.14)*exp(-3.7*u),
  }),add);
  w.track(7,'sprite',start,start+1.23,16,(t,u)=>({
    p:from(p,[0,2.6,2.36],scale*rise(6,u)),s:scale*(4.7+7.5*u),frame:58,
    c:[.46,.074,.009],a:fade(u,.12,.22),
  }),add);
}

// Flames carried along arcs by the first shock and the second ignition.
// The parent jet breaks into smaller incandescent knots and a soot wake.
function jet(start,p,v,width,duration) {
  const flight = t => toss(p,v,t,1.86,8.4);
  const tail = .59*duration;
  w.track(2,'beam',start,start+duration,20,(t,u)=>({
    p:flight(max(0,t-start-tail)),q:flight(t-start),
    s:[width*(2.2-.53*u),width*(.89-.51*u),1],frame:56,
    c:[4.7-3.3*u,1.39-.87*u,.56],a:fade(u,.12,.55),
  }),add);
  for (let i=0;i<13;i++) {
    const age = (.08+.76*(i+random())/13)*duration;
    const root = flight(age), size = width*range(.8,1.47)*(1.47-age/duration);
    const drift = [v[0]*.06,range(.7,1.45),v[2]*.06];
    const time = start+age, roll = range(-1.38,1.38);
    w.track(3,'sprite',time,time+range(.71,1.31),10,(t,u)=>({
      p:from(root,drift,t-time),s:size*(.79+1.53*sqrt(u)),
      frame:44+11*u,r:[0,0,roll+u],a:fade(u,.13,.34)*.81,
      c:[.92+7.5*sq(1-u),.85+1.21*sq(1-u),.91],
    }));
    if (i%3===0) {
      billow(2,time,.31+width*.43,root,from([0,0,0],v,.027),
        size*1.3,.52,8.44,.68,range(.14,.41));
    }
  }
}
for (const [dt,x,y,z,width] of [
  [0,-15,8,-4,.78],[.025,-11,14,3,.58],[.07,4,17,-3,.68],
  [.11,14,9,1,.89],[.19,10,15,-1,.41],[.06,-7,7,11,.44],
  [.23,13,3,7,.53],[.35,-6,15,-4,.36],
]) jet(.07+dt,center,[x,y,z],width,.74);
for (const [dt,x,y,z,width] of [
  [0,-16,7,1,.79],[.05,-12,13,2,.58],[.12,-5,16,2,.63],
  [.18,-14,5,5,.38],[.33,13,11,1,.72],[.38,16,6,2,.41],[.41,8,14,2,.49],
]) jet(1.19+dt,pockets[x<0?2:3][1],[x,y,z],width,.72);

// The first updraft entrains soot from the bottom of the column. Distant
// smoke curls shade the sky behind the fire and linger after it gutters.
for (let i=0;i<41;i++) {
  const start = .18+(i+random())*.054;
  const root = [range(-1.04,1.04),.5,range(-2.1,.26)];
  const v = [range(-1.7,1.7),range(1.04,3.34),range(-.86,1.04)];
  const size = range(1.92,4.35),rot = range(-1.4,1.4);
  const life = range(1.92,3.36);
  w.track(3,'sprite',start,min(4,start+life),16,(t,u)=>{
    const dt = t-start;
    const p = from(root,v,rise(1.83,dt));
    p[0] += .24*sq(dt);
    p[1] += 1.82*dt;
    return {p,s:size*(.42+1.18*sqrt(dt/life)),r:[0,0,rot-.55*u],frame:44+11*u,
      c:[.91+3.78*exp(-dt*2.4),.99+.77*exp(-dt*2.6),1.07],
      a:.79*smooth(0,.48,dt)*smooth(1,.63,dt/life)};
  });
}

// A scorched footprint, two thin shock fronts and low, rolling dust.
w.track(4,'plane',.04,4,18,(t,u)=>({
  p:[0,.015,0],r:[-PI/2,.61,0],s:10.8*rise(7,t-.04),
  c:[.027,.014,.01],a:.78*smooth(0,.08,u),frame:59,
}));
for (const [start,p,scale] of [pockets[0],pockets[2]]) {
  w.track(4,'plane',start,start+.71,16,(t,u)=>({
    p:[p[0],.12,p[2]],s:scale*(1+24*rise(2,u)),r:[-PI/2,start,0],
    c:[1.46,.69,.31],a:fade(u,.069,.17)*.68,frame:60,
  }),add);
  for (let i=0;i<42;i++) {
    const a = (i+random())*TAU/42, radius = range(4.89,8.7)*scale;
    const time = start+range(.032,.22), low = range(.14,.66);
    const size = range(1.15,3.4), roll = range(-.38,.38);
    w.track(4,'sprite',time,time+range(1.27,2.36),14,(t,u)=>{
      const factor = rise(2.86,t-time);
      const q = azimuth(a,low*.53*(.7+u),radius*factor);
      const s = size*(.44+u+.53*factor);
      return {
        p:[p[0]+q[0],q[1],p[2]+q[2]],
        s:[s,s*low,1],r:[0,0,roll*.4],frame:44+11*u,
        c:[1.61+6.2*sq(1-u),1.37+1.18*sq(1-u),1.07],
        a:.62*fade(u,.08,.25),
      };
    });
  }
}

// Broken basalt. Integrate each piece up to the impact and let the
// remaining energy drive one shorter, damped skip across the terrain.
const rock = w.mesh([
  [-.42,.11,-.28],[.31,.24,-.23],[.56,.16,.29],[-.19,.37,.32],
  [-.32,-.21,-.29],[.13,-.35,-.18],[.34,-.23,.36],[-.51,-.09,.16],
],[
  [0,3,2],[0,2,1],[4,5,6],[4,6,7],[0,4,7],[0,7,3],
  [1,2,6],[1,6,5],[3,7,6],[3,6,2],[0,1,5],[0,5,4],
]);
for (let i=0;i<96;i++) {
  let [start,root,scale] = pockets[i%3===0?2:0];
  start += range(.027,.42);
  const speed = range(2.4,9.6)*scale;
  const velocity = azimuth(range(0,TAU),range(3.16,11.26),speed);
  const radius = range(.037,.215), aspect = range(.47,1.15);
  const spin = [range(-16,16),range(-9,9),range(-13,13)];
  const heat = range(.11,1), foot = radius*.31;
  const fall = (velocity[1]+sqrt(sq(velocity[1])+19.62*(root[1]-foot)))/9.81;
  const arc = t => [root[0]+t*velocity[0],max(foot,root[1]+t*(velocity[1]-4.905*t)),root[2]+t*velocity[2]];
  const touch = arc(fall), bounce = .31*(9.81*fall-velocity[1]);
  const skip = bounce/4.905;
  w.track(5,'mesh',start,min(4,start+fall+skip+.34),25,(t,u)=>{
    const age = t-start;
    const dt = clamp((age-fall)/skip)*skip;
    const p = dt===0 ? arc(age) : from(touch,velocity,.48*dt);
    if (dt>0) p[1] = foot+dt*(bounce-4.905*dt);
    const s = radius*smooth(1,.91,u);
    return {p,s:[s,s*aspect,s*.82],r:spin.map(v=>v*(min(fall,age)+dt*.62)),
      c:[.12,.087,.075],fx:[heat*exp(-.96*age),0,0,0]};
  },{mesh:rock});
  if (start+fall < 3.92 && radius > .11) {
    w.track(4,'sprite',start+fall,min(4,start+fall+.56),6,(t,u)=>({
      p:[touch[0],foot+.21*u,touch[2]],frame:44+u*11,
      s:[.4+u,.32+.46*u,1],a:.56*fade(u,.15,.24),c:[1.9,1.66,1.3],
    }));
  }
}

// A short segment sampled on each trajectory preserves the direction
// of travel through the apex. Fainter, slower coals ride the updraft.
for (const [time,root,scale] of pockets) {
  for (let i=0;i<210*scale;i++) {
    const start = time+.37*sq(random()), speed = range(3.8,17.3)*sqrt(scale);
    const v = azimuth(range(0,TAU),range(2.43,15.4)*sqrt(scale),speed);
    const drag = range(.83,1.91), width = range(.021,.061);
    const travel = age => toss(root,v,max(0,age),drag);
    const shutter = range(.018,.067), heat = range(.56,1.37);
    const life = range(.38,1.71);
    w.track(6,'beam',start,min(4,start+life),12,(t,u)=>{
      const q = travel(t-start), p = travel(t-start-shutter);
      return {p,q,s:[width*.47,width,1],frame:57,
        c:[9.6*heat,heat*(4.44-3.79*u),1.47*heat*(1-u)],
        a:fade(u,.094,.48)*smooth(.01,.31,q[1])};
    },add);
  }
}
for (let i=0;i<285;i++) {
  const start = range(.17,3.44);
  const root = azimuth(range(0,TAU),range(.08,1.9),range(.6,3.27));
  const v = azimuth(range(0,TAU),range(1.38,4.61),range(.26,2.97));
  const phase = range(0,TAU), size = range(.027,.105);
  const life = range(.82,2.16);
  w.track(6,'sprite',start,min(4,start+life),13,(t,u)=>{
    const age = t-start, p = from(root,v,age);
    p[0] += sin(4*age+phase)*.27 + .29*sq(age);
    const c = .63+.35*sin(phase+17*t);
    return {p,s:[size*.73,size*(1.63-.83*u),1],r:[0,0,sin(phase+7*t)],frame:63,
      c:[5.2,1.77-.97*u,.61],a:c*fade(u,.15,.62)};
  },add);
}

// A bed of embers ties the rising cloud to the impact point. The last
// few tongues gutter at different rates as the ash cloud drifts away.
for (let i=0;i<122;i++) {
  const start=range(.57,3.56);
  const p=azimuth(range(0,TAU),.02,.36+2.18*sqrt(random()));
  const tongue=range(.34,1.21), roll=range(0,TAU);
  const life=range(.37,.97);
  w.track(1,'beam',start,min(4,start+life),10,(t,u)=>{
    const size=tongue*fade(u,.32,.49);
    return {
      p:[p[0],-.16*size,p[2]],
      q:[p[0]+(.13+.31*sin(roll+9*u))*size,.04+size,p[2]+.16*size],
      s:[tongue*1.07,tongue*.26,1],frame:3+13*u,c:[3.86,.97,.21],
      a:fade(u,.12,.39)*smooth(4,2.88,t),
    };
  },add);
}
for (let i=0;i<14;i++) {
  const p=azimuth(range(0,TAU),.033,range(.33,2.47)), diameter=range(.76,2.17);
  w.track(1,'plane',range(.37,1.76),4,11,(t,u)=>({
    p,s:diameter*(1-.49*u),r:[-PI/2,0,0],frame:58,
    c:[.89,.12,.006],a:fade(u,.13,.34),
  }),add);
}
w.save();
