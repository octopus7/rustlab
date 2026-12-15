// Tracking shot of a nine-metre bolide. The wake is shed at the position
// occupied at birth, so the moving camera can look into and across it.
import { World } from '../../tools/world.mjs';
import { rng, smooth } from '../../tools/texture.mjs';
import { atlas, crust, rock, shock } from '../../tools/bolide.mjs';

const world = new World(import.meta.url, {
  title: 'Meteor Entry',
  description: 'A tumbling mass of basalt sheds incandescent chips and a rolling column of soot on its descent.',
  channels: 'R fissures / G crust relief / B thermal stress / A granular detail',
  accent: [1,.49,.17],
  atlas: [4,4],
  layers: ['Meteor','Compression bow','Fire sheets','Hot wake','Smoke','Sparks','Spalling rock'],
  curve: [[0,1],[4,1]],
});
const { cos, sin, hypot, atan2, PI, exp, min, max, floor, ceil } = Math;
const rand = rng(193517);
const range = (lo,hi) => lo+(hi-lo)*rand();
const angle = () => 2*PI*rand();
const pick = (first,count) => first+floor(rand()*count);
const radius = 4.75;
const centre = t => [64*(1.7-t),195-36*t-1.2*t*t,6*t];
const pitch = t => atan2(36+2.4*t,64);
const yaw = t => atan2(6,hypot(64,36+2.4*t));

// Orthonormal flight frame. x trails the meteor, y points across the wake.
function wake(t,x,y=0,z=0) {
  const p = centre(t);
  const a = pitch(t), b = yaw(t);
  const along = cos(b)*x+sin(b)*z;
  return [p[0]+along*cos(a)-y*sin(a),p[1]+along*sin(a)+y*cos(a),p[2]+z*cos(b)-x*sin(b)];
}

world.camera(t => {
  const close = smooth(.04,1.87,t);
  const distance = 83-50*close+16*smooth(2.35,3.94,t);
  const orbit = -.43+.192*t;
  const elevation = .41+.115*sin(.93*t);
  // Let the body escape the tracked frame during the last half-second.
  const lag = .54*smooth(3.29,4.13,t);
  const aim = wake(t-lag,distance*(.14+.09*close),-.033*distance,0);
  return {
    aim,
    eye: [aim[0]+distance*sin(orbit)*cos(elevation),
      aim[1]-distance*sin(elevation),aim[2]+distance*cos(orbit)*cos(elevation)],
    fov: 39, roll: .024*sin(t*2.33),
  };
});

const meteor = rock(world,1087,5,[1.08,.93,1.025]);
const bow = shock(world);
const chips = [rock(world,853,2,[.8,.66,1.24]),rock(world,154,1,[1.32,.74,.79])];
world.track(0,'mesh',0,4,100,t => {
  const p = centre(t);
  return {p,s:radius,r:[-.55+t*.69,.22+.82*t,.83-.51*t],fx:[...p,1+.048*sin(t*14)]};
},{mesh:meteor});
world.track(1,'mesh',0,4,100,t => {
  // The centre of pressure follows the exposed ridges as the body rolls.
  const shoulder = exp(-3.2*(t-1.08)**2);
  const underside = exp(-4.4*(t-2.51)**2);
  const p = wake(t,-.13-.18*shoulder,.46*shoulder-.38*underside-.12,.64*shoulder);
  return {p,s:radius,r:[.32*t,yaw(t),pitch(t)],fx:[0,0,0,-1],
    c:[.96+.08*sin(17*t),.93,.88]};
},{mesh:bow,add:true});

for (const [x,y,z,size,colour] of [
  [-4.1,0,0,34,[.81,.118,.016]],
  [6,0,-1,42,[.54,.076,.008]],
  [-5.4,-1,1,13,[1.12,.207,.028]],
]) {
  world.track(1,'sprite',0,4,72,t => ({
    p:wake(t,x,y,z),s:size,c:colour,a:.8+.06*cos(14*t+y),frame:12,
  }),{add:true});
}

function track(layer,kind,birth,life,steps,sample,opts) {
  const start = max(0,birth), end = min(4,birth+life);
  if (end-start<.001) return;
  world.track(layer,kind,start,end,max(1,ceil(steps*(end-start)/life)),
    t => sample(t,t-birth,(t-birth)/life),opts);
}
function emit(rate,warmup,create) {
  for (let i=-ceil(rate*warmup);i<rate*4;i++) create((i+rand()*.85)/rate);
}
const pulse = (u,peak=.13,decay=.44) => smooth(0,peak,u)*smooth(1,decay,u);

// A dense insulating spine and loose, wind-torn outriders. Each parcel
// entrains slower air and curls away from the flight axis as it expands.
for (const outer of [false,true]) emit(outer?47:28,1.74,birth => {
  const life = range(1.05,1.79);
  const az = angle(), frame = pick(0,6);
  const radial = outer?range(2.5,5.2):range(0,2.4);
  const side = outer?range(2.4,7.6):range(1.7,3.2);
  const width = (outer?range(7.4,13.6):range(13.2,21.3));
  const twist = range(-.88,.88), spin = range(-.96,.96);
  const dark = range(.46,.98)*(outer?1:.66);
  const drag = range(10,21);
  const light = range(.67,1.22);
  const offset = range(.75,3.6);
  const form = outer?range(.038,.16):range(.104,.18);
  const alpha = outer?range(.54,.95):range(.87,1);
  track(4,'sprite',birth,life,17,(t,age,u) => {
    const turn = az+.21*sin(4.8*age+twist);
    const spread = radial+side*age;
    const p = wake(birth,offset-drag*(1-exp(-2.5*age))*.4,
      spread*cos(turn)+2.65*age*age,spread*sin(turn)-1.54+twist);
    const warm = smooth(.69,.12,age)*light;
    const fill = .76+.24*smooth(.3,.8,age);
    const c = [dark*.47*fill+warm*.91,dark*.449*fill+warm*.19,dark*.46*fill+warm*.027];
    const s = width*(.25+.68*smooth(0,.6,age)+.57*u);
    return {p,c,s,r:[0,0,twist+age*spin],a:alpha*smooth(form,form+.126,age)*smooth(1,.58,u),frame};
  });
});

// Hot gas breaks into turbulent islands, cooling from white-gold to red.
emit(84,.59,birth => {
  const life = range(.225,.53);
  const az = angle(), frame = pick(6,3), spin = range(-3.9,3.9);
  const d = range(.5,4.5), out = range(1.8,7.7);
  const drift = range(8,24), width = range(3.3,8.7);
  const energy = range(.83,2.7);
  const offset = range(1,3);
  track(3,'sprite',birth,life,10,(t,age,u) => {
    const r = d+age*out;
    const p = wake(birth,offset-drift*age,r*cos(az),r*sin(az)-.36);
    const s = width*(.55+.73*u);
    const hot = smooth(.92,.11,u);
    const c = [energy*(.23+hot),energy*(.06+.84*hot**2),energy*(.019+.58*hot**3)];
    return {p,s,r:[0,0,az+age*spin],c,a:.91*pulse(u,.17,.51),frame};
  });
});

// Short streams skim the edge of the stone. A few longer, thinner sheets
// pull the fire down the centre of the turbulent wake.
emit(117,.39,birth => {
  const life = range(.16,.34);
  const az = angle(), frame = pick(9,3);
  const d = range(3.34,5.07), out = range(1.44,5.58);
  const offset = range(-3.6,.7), skew = range(-.27,.27);
  const width = range(1.96,4.55), length = range(7.3,17.5);
  const speed = range(16,42);
  const gain = range(.7,2.48);
  const thin = rand()<.57;
  track(2,'beam',birth,life,8,(t,age,u) => {
    const r = d+age*out;
    const x = offset+age*speed;
    const p = wake(t,x,r*cos(az),r*sin(az)-.83);
    const q = wake(t,x+length*(.69+.51*u),(r+.86)*cos(az+skew),(r+.86)*sin(az+skew)-1.1);
    const heat = gain*(1.22-.85*u);
    return {p,q,s:[width*.75,width*1.32,1],c:[heat,heat*.79,heat*.38],
      a:pulse(u,.19,.36)*(thin ? .57 : .88),frame};
  },{add:thin});
});

// Fast incandescent splinters. World trajectories diverge radially and
// leave tapered streaks pointing back along the relative airflow.
emit(325,.81,birth => {
  const life = range(.24,.76);
  const az = angle(), d = range(3.36,5.1);
  const out = range(2.2,20.5), drag = range(12,66);
  const offset = range(-3.3,3.8);
  const streak = .4+7.4*rand()**3;
  const width = range(.072,.25);
  const energy = range(1,5.2);
  const spray = rand()<.091;
  const freq = range(14,47);
  track(5,'beam',birth,life,7,(t,age,u) => {
    const d0 = d+out*age*(1-.28*age);
    const y = d0*cos(az)-4.9*age*age, z = d0*sin(az);
    const x = offset+drag*age+15*age*age;
    const p = wake(t,x,y,z);
    const q = wake(t,x+streak,y+.047*streak*cos(az),z+.044*streak*sin(az));
    const a = pulse(u,.065,.36)*(.74+.26*sin(age*freq));
    const w = width*(spray?9.5:1);
    return {p,q,s:[w,w*.38,1],c:[energy,energy*(.5-.42*u),energy*.063],a,frame:spray?14:13};
  },{add:true});
});

emit(21,1.24,birth => {
  const large = rand()<.22;
  const az = angle();
  const life = large?range(.81,1.23):range(.39,.85);
  const d = range(3.4,4.55);
  const out = range(5.5,14.9), drag = range(14.7,45.6);
  const size = large?range(.27,.58):range(.07,.29);
  const spin = [range(-9,9),range(-8,8),range(-5,5)];
  function chip(t,age) {
    return wake(t,-.7+drag*age+age*age*12,
      (d+out*age)*cos(az)-4.9*age*age,(d+out*age)*sin(az));
  }
  track(6,'mesh',birth,life,11,(t,age,u) => {
    const p = chip(t,age);
    return {p,s:size*(.13+.87*pulse(u,.09,.51)),r:spin.map(v => t*v),fx:[...p,2.2-1.93*u]};
  },{mesh:chips[large?0:1]});
  if (large) {
    track(6,'beam',birth,life,11,(t,age,u) => ({
      p:chip(t,age),q:chip(t,age+.13),s:[size*3.5,size*5,1],
      frame:10,c:[2.89,1.3,.58],a:pulse(u,.12,.36),
    }),{add:true});
  }
});

if (!process.argv.includes('--motion-only')) {
  crust(import.meta.url,7476);
  atlas(import.meta.url,65537);
}
world.save();
