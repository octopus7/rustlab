// The original stone is composed entirely of its eventual fragments. All
// nine share a rotation until rupture, then follow separate ballistic paths.
import { World } from '../../tools/world.mjs';
import { rng, smooth } from '../../tools/texture.mjs';
import { atlas, crust, splitRock } from '../../tools/bolide.mjs';

const world = new World(import.meta.url, {
  title: 'Aerial Breakup',
  description: 'A bright airburst opens the body into nine spinning masses. Glowing fragments draw separate arcs through the sky.',
  channels: 'R cracks / G basalt relief / B melt pools / A mineral grain',
  accent: [1,.73,.36],
  atlas: [4,4],
  layers: ['Parent and shards','Leading glow','Flaming trails','Ash streams','Airburst','Molten spray','Secondary flares'],
  curve: [[0,1],[4,1]],
});
const { ceil, cos, exp, floor, max, min, PI, sin } = Math;
const rand = rng(128435);
const range = (a,b) => a+rand()*(b-a);
const pick = (first,count) => first+floor(rand()*count);
const angle = () => 2*PI*rand();
const add = (a,b,k=1) => a.map((x,i) => x+k*b[i]);
const scale = (a,k) => a.map(x => x*k);
const pulse = (u,rise=.1,fall=.56) => smooth(0,rise,u)*smooth(1,fall,u);
const fracture = .88;
const radius = 5.52;
const origin = [0,239,0];
const body = t => {
  const dt = t-fracture;
  return add(origin,[62*dt,-19*dt-2*dt*dt,4*dt]);
};
const tumble = [.51,.91,-.57];
function rotate([x,y,z],[a,b,c]) {
  const y1 = y*cos(a)-z*sin(a), z1 = y*sin(a)+z*cos(a);
  const x1 = x*cos(b)+z1*sin(b);
  return [x1*cos(c)-y1*sin(c),x1*sin(c)+y1*cos(c),z1*cos(b)-x*sin(b)];
}

world.camera(t => {
  const dt = t-fracture;
  const d = max(dt,0);
  const recoil = sin(54*d)*exp(-6*d);
  const distance = 98+22*smooth(0,1,-dt)+d*17+17.2*d*d+18*smooth(.91,2.2,d);
  const turn = -.19+.057*t;
  const elevation = .307+.049*smooth(1.28,3.8,t);
  const aim = add(origin,[
    10+min(dt,0)*62+37*d+1.93*d*d+recoil*.41,
    -4-min(dt,0)*19-17*d-4.17*d*d+recoil*.9-9*smooth(.77,2.74,d),
    4*dt,
  ]);
  return {
    aim,eye: add(aim,scale([sin(turn)*cos(elevation),-sin(elevation),cos(turn)*cos(elevation)],distance)),
    fov: 39+3*smooth(1.24,3.5,t),roll: -.025*cos(t*1.7)+.008*recoil,
  };
});

// Fracture sites inside the parent, initial velocity in m/s, drag, trail
// radius and thermal energy. Faster massive pieces outlast the others.
const fragments = [
  [[ .43,-.19, .16],[86,-26, 10],.046,2.88,1.14],
  [[ .53, .45,-.18],[78,  4,-12],.083,2.38,1.04],
  [[ .07,-.69, .16],[55,-49,  2],.090,2.26,1.09],
  [[ .27, .25, .79],[57, -8, 24],.115,1.77,.84],
  [[ .04, .12,-.43],[52,-17,-26],.132,1.95,.90],
  [[-.39,-.41,-.58],[34,-41,-22],.152,1.73,.76],
  [[-.19, .64, .11],[43, 12,  7],.117,2.19,.99],
  [[-.68, .07, .23],[18,-10, 17],.204,1.84,.78],
  [[-.34,-.29, .62],[36,-29, 23],.144,1.68,.82],
];
const chunks = splitRock(world,5353,4,[1.14,.97,.92],fragments.map(f => f[0]));
const paths = fragments.map(([,velocity,drag,size,heat],i) => {
  const {pivot,mesh} = chunks[i];
  const spin = [range(-3,3),range(-4,4),range(-4,4)];
  const offset = scale(pivot,radius);
  const start = add(origin,offset);
  function path(t) {
    const dt = t-fracture;
    if (dt<=0) return add(body(t),rotate(offset,scale(tumble,dt)));
    const [x,y,z] = velocity;
    const forward = (1-exp(-drag*dt))/drag;
    return add(start,[x*forward,y*dt-4.905*dt*dt,z*forward]);
  }
  function meshKey(t) {
    const dt = t-fracture;
    const p = path(t);
    const r = add(scale(tumble,dt),spin,max(0,dt));
    const k = dt<0 ? .87+.62*smooth(-.24,0,dt)
      : 1.49*heat*(.74+.27*cos(3.5*i+.76*dt))*(1-.44*smooth(0,3.2,dt));
    return {p,r,s:radius,fx:[...(dt<0?body(t):p),k]};
  }
  world.track(0,'mesh',0,4,100,meshKey,{mesh});
  return {path,size,heat,begin:fracture,end:4};
});

function track(layer,type,birth,life,steps,fn,opts) {
  const start = max(0,birth), end = min(4,birth+life);
  if (end-start<.001) return;
  world.track(layer,type,start,end,max(1,ceil(steps*(end-start)/life)),
    t => fn(t,t-birth,(t-birth)/life),opts);
}

function trail({path,size,heat,begin,end},parent=false) {
  const rate = parent ? 37 : 32;
  const phase = angle();
  const from = parent?-1.27:begin;
  const offset = (t,j) => {
    const a = 3.5*t+phase+2.7*j;
    return [-.11*size,.62*size*cos(a),.69*size*sin(a)];
  };
  const on = t => parent?1:smooth(begin,begin+.13,t);
  // Continuous tapered jets lock the small-scale fire to the tumbling cores.
  for (let j=0;j<3;j++) {
    const width = size*[2.98,1.57,.78][j], frame = [9,11,13][j];
    const length = [.205,.324,.226][j]*heat;
    const gain = [1.68,1.45,3.14][j]*heat;
    world.track(2,'beam',begin,end,ceil((end-begin)*21),t => {
      const delay = length*(1+.133*sin(21*t+phase+j));
      const a = add(path(t),offset(t,j));
      const b = add(path(parent?t-delay:max(begin,t-delay)),offset(t-delay,j),1.29);
      return {p:a,q:b,s:[width,width*(j===2 ? .12 : 1.24),1],
        c:[gain,gain*(j===2 ? .43 : 1.08),gain*.49],a:on(t)*.87,frame};
    },{add:true});
  }
  world.track(1,'sprite',begin,end,ceil((end-begin)*24),t => {
    const p = add(path(t),[.35,-.21,.21],size);
    return {p,frame:12,s:size*6.78,c:scale([1.64,.299,.051],heat),a:on(t)*(.89+.1*sin(23*t+phase))};
  },{add:true});
  // Overlapping smoke sheets connect the path between individual billows.
  // Both ends advect with the same rising parcel and widen as it diffuses.
  for (let birth=from;birth<end;birth+=.122) {
    const interval = .282;
    const a = path(birth);
    const b = path(min(end,birth+interval));
    const axis = add(b,a,-1);
    const length = Math.hypot(...axis);
    const offset = cos(8*birth+phase);
    track(3,'beam',birth,2.7,11,(t,age,u) => {
      const wind = [age*.77,1.27*age*age+age*.58*offset,-.77*size];
      const advance = .142*(1-exp(-2.16*age));
      const p = add(add(a,axis,advance),wind);
      const q = add(p,axis,smooth(0,interval,age));
      const width = size*(2.16+1.73*u+.28*offset)+.054*length;
      const glow = smooth(.58,.08,age)*heat;
      return {p,q,frame:10,s:[width,width*1.03,1],
        c:[.43+glow,.47+.25*glow,.56+.08*glow],a:.97*smooth(.1,.34,age)*smooth(1,.43,u)};
    });
  }
  // Soot is liberated at a specific world position, retaining some of the
  // original forward speed. Turbulence broadens the plume as it cools.
  for (let i=0; ;i++) {
    const birth = from+(i+rand()*.68)/rate;
    if (birth>=end) break;
    const life = range(1.83,3.14);
    const frame = pick(0,6), spin = range(-1.34,1.34), a = angle();
    const s = size*range(2.7,4.03);
    const origin = add(path(birth),[0,cos(a),sin(a)],size*range(.13,.52));
    const velocity = scale(add(path(birth+.012),path(birth),-1),1/.012);
    const angleOfFlow = Math.atan2(velocity[1],velocity[0]);
    const drift = [range(.25,1.2),range(-.72,1.24),range(-1.23,1.23)];
    const colour = range(.58,1.09), opacity = range(.66,.93);
    track(3,'sprite',birth,life,14,(t,age,u) => {
      const p = add(add(origin,velocity,.053*(1-exp(-2.8*age))),drift,age);
      p[1] += 1.31*age*age+age*.61*sin(13*birth+age*2);
      const hot = smooth(.65,.025,age)*heat;
      const c = [.44*colour+.87*hot,.5*colour+.21*hot,.62*colour+.033*hot];
      const width = s*(.54+.42*smooth(0,.64,age)+.63*u);
      const stretch = 1.39-.32*u;
      return {p,frame,c,s:[width*stretch,width*.95,1],
        r:[0,0,angleOfFlow+.27*spin+age*.55*spin+(spin<0?PI:0)],
        a:opacity*smooth(.029,.169,age)*smooth(1,.42,u)};
    });
    if (i%2===0) {
      const duration = range(.219,.52)*heat;
      const frame = pick(6,3);
      track(2,'sprite',birth,duration,6,(t,age,u) => {
        const p = add(origin,velocity,age*.16);
        const power = (1-u*.82)*heat;
        return {p,frame,r:[0,0,a+spin*age],s:s*(.74+.47*u),c:[2.62*power,2.08*power**2,1.24*power**2],
          a:.92*pulse(u,.11,.47)};
      });
    }
  }
}
trail({path:body,size:radius,heat:1.09,begin:0,end:fracture},true);
for (const shard of paths) trail(shard);

function burst(point,time,scaleFactor,main) {
  const layer = main?4:6;
  const size = scaleFactor;
  const duration = main ? .53 : .32;
  track(layer,'sprite',time-.065,duration,13,(t,age,u) => ({
    p:point,frame:12,s:size*(28+37*u),c:[4.42,1.29,.188],
    a:pulse(u,.154,.207),
  }),{add:true});
  track(layer,'sprite',time-.048,duration*.79,11,(t,age,u) => ({
    p:point,frame:15,s:[size*93,size*11,1],c:[6.31,4.87,2.98],a:pulse(u,.154,.207),
  }),{add:true});
  if (main) {
    track(layer,'flash',time-.052,.245,10,(t,age,u) => ({
      c:[.32,.137,.055],a:pulse(u,.26,.31),
    }));
  }
  for (let i=0;i<(main?42:13);i++) {
    const a = angle(), d = range(.42,1.08);
    const birth = time+range(-.016,.095);
    const width = range(6.1,13.1)*size;
    const spin = range(-1.14,1.14);
    const frame = pick(0,6), fire = pick(6,3);
    const life = main?range(1.66,2.52):range(.61,1.24);
    const offset = scale([cos(a)*d+.31,sin(a)*d,range(-.94,.94)],size*5.4);
    const pos = age => add(add(point,offset,1.43*(1-exp(-5*age))),[5,age*1.45,0],age);
    track(layer,'sprite',birth,life,12,(t,age,u) => {
      const warm = smooth(.97,.1,age);
      return {p:pos(age),frame,s:width*(.42+.81*u+.3*smooth(0,.37,age)),r:[0,0,a*.74+age*spin],
        c:[.44+1.33*warm,.48+.33*warm,.57+.051*warm],a:.83*pulse(u,.114,.36)};
    });
    track(layer,'sprite',birth,life*.43,9,(t,age,u) => ({
      p:pos(age),frame:fire,s:width*(.55+.53*u),r:[0,0,a*.74+age*spin],
      c:[3.26-2.16*u,3.17*(1-u)**2,.95*(1-u)],a:.89*pulse(u,.094,.42),
    }),{add:i%3===0});
  }
}
burst(origin,fracture,1.54,true);
const events = [[6,1.43,.63],[0,1.86,.78],[5,2.19,.56],[2,2.51,.82],[1,2.93,.69],[8,3.26,.49]];
for (const [index,t,size] of events) burst(paths[index].path(t),t,size,false);

// The fine ejecta decelerate much faster than the major fragments. Their
// beams connect two samples of the same ballistic path, including gravity.
function spray(point,time,velocity,count,gain) {
  for (let i=0;i<count;i++) {
    const birth = time+range(-.03,.094), life = range(.37,1.33)*gain;
    const a = angle(), speed = range(12,55)*gain;
    const impulse = [velocity[0]+cos(a)*speed,velocity[1]+sin(a)*speed,velocity[2]+range(-26,26)];
    const drag = range(.58,1.42), width = range(.17,.62)*gain;
    const delay = range(.021,.16);
    const energy = range(1.7,6.14);
    const frame = rand()<.17?14:13;
    const path = age => {
      const offset = (1-exp(-age*drag))/drag;
      const p = add(point,impulse,offset);
      p[1] -= 4.905*age*age;
      return p;
    };
    track(5,'beam',birth,life,8,(t,age,u) => ({
      p:path(age),q:path(age-delay),s:scale([1,.224,1],width*(frame===14?6:1)),
      frame,c:scale([1,.53-.39*u,.137-.121*u],energy),a:pulse(u,.052,.41),
    }),{add:true});
  }
}
spray(origin,fracture,[44,-19,4],249,1.25);
for (const [index,t,size] of events) {
  const p = paths[index].path(t);
  const v = scale(add(paths[index].path(t+.05),p,-1),12.3);
  spray(p,t,v,37,size*1.22);
}

if (!process.argv.includes('--motion-only')) {
  crust(import.meta.url,3831,512);
  atlas(import.meta.url,71252,256,true);
}
world.save();
