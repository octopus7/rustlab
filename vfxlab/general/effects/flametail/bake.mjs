// Offline flame advection, trail geometry and a four-second tracking shot.
// Run with node vfxlab/general/effects/flametail/bake.mjs.
import { World } from '../../tools/world.mjs';
import { filteredPng as png, rng, smooth, fbm, noise, clamp } from '../../tools/texture.mjs';

const { abs, cos, exp, floor, hypot, max, min, PI, sin, sqrt } = Math;
const file = name => new URL(name, import.meta.url);
const TAU = 2*PI;
const sq = a => a*a;
const mix = (a,b,u) => a+(b-a)*u;
const N = 224;

// Deposit a hot gas jet in a moving train of vortex pairs. Trace the
// temperature field upstream with bilinear interpolation. Cooling along
// its exposed boundaries leaves holes and detached flamelets in the wake.
function combustion(seed, fork) {
  const size = N*N;
  const frames = [];
  let gas = new Float32Array(size), next = new Float32Array(size);
  const field = Float32Array.from({length:size}, (_,i) =>
    fbm(i%N/N,floor(i/N)/N,8,5,seed)-.5);
  for (let tick=0;tick<100;tick++) {
    const phase = tick*.113 + seed*4.5;
    const eddies = [];
    for (const side of [-1,1]) {
      for (let j=0;j<5;j++) {
        const x = ((tick*.0135 + j*.26 + side*.071 + 1.3)%1.3) - .11;
        const r = .11+.06*x+.027*cos(3*phase+j);
        eddies.push({
          x,y:.5+side*r+.088*sin(2*phase+j*7)*x,
          width:.87/(.01+.028*x),speed:side*(.14+.046*sin(.9*phase+4*j)),
        });
      }
    }
    const inlet = .50+.064*sin(phase*1.54)+.022*cos(phase*3.7);
    const band = .094+.026*cos(phase*1.7);
    for (let j=1;j<N-1;j++) {
      const y=(j+.5)/N;
      const drift = sin(phase*2+7*y)*.004;
      const base = .0185+.010*exp(-sq(4.8*(y-.5)));
      const advect = ((j+tick+seed)%N)*N;
      for (let i=1;i<N-1;i++) {
        const x=(i+.5)/N;
        const a = field[advect+(i+5*N-4*tick)%N];
        const b = field[(i+3*N-3*tick)%N*N+(j+N-tick)%N];
        let vx=base+drift+.025*a, vy=.023*b+.004*sin(phase*1.82-9*x);
        for (const eddy of eddies) {
          const dx=x-eddy.x, dy=y-eddy.y;
          const strength = eddy.speed/(1+eddy.width*(dx*dx+dy*dy));
          vx -= dy*strength;
          vy += dx*strength;
        }
        const px = i-vx*N, py = j-vy*N;
        const ix = floor(px), iy=floor(py), k=ix+N*iy;
        let heat=0;
        if (ix>=0 && ix<N-1 && iy>=0 && iy<N-1) {
          heat = mix(mix(gas[k],gas[k+1],px-ix),mix(gas[k+N],gas[k+N+1],px-ix),py-iy);
        }
        heat = max(0,heat*(.99+.027*b)-.009-.017*abs(a)-.011*(1-clamp(heat)));
        if (x<.26) {
          const cross = (y-inlet-.052*a)/band;
          const fuel = fork ? min(abs(cross-.83),abs(cross+.94)) : cross;
          const source = 1.12 + .28*b + .24*a - .5*(sq((x-.124)/.082)+sq(fuel*.82));
          heat=max(heat,source);
        }
        next[i+j*N]=heat;
      }
    }
    [gas,next]=[next,gas];
    if (tick>=60 && tick%2===0) frames.push(gas.slice());
  }
  return frames;
}

function fireSheet(seed,fork) {
  const front = combustion(seed,fork), back = combustion(seed+32,!fork);
  return front.map((slice,frame)=>(x,y,i,j)=>{
    // Entrainment from the surrounding air tears the hot centreline
    // into threads. Small-scale eddies travel faster than the large rolls.
    const u=.63*x-frame*.046;
    const curl=fbm(u,y,4,5,seed+14)-.5;
    const fold=fbm(.51*x-frame*.031+.38*curl,y+.21*curl,8,4,seed+8)-.5;
    const n=fbm(.54*x-frame*.04+.08*fold,y+.19*curl,17,4,seed+1)-.5;
    const shear=smooth(-1,.34,x);
    const offset=(.21+.41*shear)*(curl+.49*fold+.12*n);
    const k=clamp((j+offset*N)/N)*(N-1);
    const a=slice[floor(k)*N+i];
    const b=back[frame][floor(clamp(j/N-.73*offset)*(N-1))*N+i];
    const heat = max(a,b*.72);
    if (heat<.012) return [0,0,0,0];
    const f=clamp(heat + n*.55 + fold*.87 + .30*curl -.08 - .23*shear);
    const frontEdge = smooth(.015,.29,a)*smooth(.66,.23,a);
    const white=smooth(.56,1.24,f);
    const yellow=smooth(.12,.91,f);
    const thin=smooth(.01,.21,f)*(.24+.76*smooth(.08,.52,f));
    const envelope=smooth(-.94,-.51,x+.26*n)*smooth(.91,.24,x+.58*fold+.41*n);
    return [.83+.17*yellow,.025+.46*yellow+.38*white,.006+.032*yellow+.51*white,
      envelope*(thin*(.61+.38*smooth(.1,.66,a))+.11*frontEdge)];
  });
}

// Smoke breaks into counter-rotating lobes. A difference toward the
// upper left approximates the rim light, keeping the centre in shadow.
function smokeSheet(seed) {
  const roll=rng(seed);
  const lobes = Array.from({length:19},(_,i)=>{
    const theta = TAU*(i+roll())/19;
    const radius = .29+.26*roll();
    return [cos(theta)*radius,sin(theta)*radius,.18+.18*roll(),theta];
  });
  return Array.from({length:16},(_,i)=>{
    const phase = i/15;
    const depth = new Float32Array(N*N);
    const spheres = lobes.map(([x,y,r,a])=>[
      x+.12*sin(3.3*phase+a*3), y+.095*cos(4.4*phase+a*2),r,
    ]);
    for (let j=0;j<N;j++) for (let k=0;k<N;k++) {
      const x=(k+.5)/N*2-1, y=1-2*(j+.5)/N;
      const curl = fbm(x-.21*phase,y-.24*phase,4,5,seed+74)-.5;
      const f = fbm(x+.21*curl+.17*phase,y+.14*curl,7,5,seed)-.5;
      const u=x+.25*curl+.16*f;
      const v=y+.21*f+.054*sin(6*x-3.2*phase);
      let core=.47-sqrt(u*u+v*v);
      for (const [a,b,r] of spheres) core=max(core,r-sqrt(sq(u-a)+sq(v-b)));
      depth[k+N*j]=core+.24*f+.29*curl-.056*phase;
    }
    return (x,y,i,j)=>{
      const d = depth[i+j*N], above = depth[max(0,i-6)+max(0,j-8)*N];
      const light = smooth(-.32,.30,d-above);
      const ash=.041+.097*light+.019*y-.029*smooth(.07,.41,d);
      const hot=smooth(.56,-.55,y)*sq(1-phase);
      return [ash+.37*hot,ash*.93+.066*hot,ash*.87+.021,smooth(-.13,.32,d)*.93];
    };
  });
}

function garnish(frame,x,y) {
  const d=hypot(x,y);
  switch(frame) {
    case 56: return [1,1,1,.73*exp(-9*d*d)+.27*exp(-3*d*d)];
    case 57: {
      const core=exp(-sq(y*2.36));
      return [1,.32+.63*core,.11+.43*core,core*smooth(-1,.58,x)*smooth(1,.59,x)];
    }
    case 58: {
      const fleck=d+.31*(noise(x,y,4,64)-.5);
      const hot=smooth(.63,.18,fleck);
      return [1,.11+.76*hot,.04+.46*hot,hot+.31*exp(-5*d*d)];
    }
    case 59: return [1,1,.86,exp(-abs(x)*4-abs(y)*31)+.47*exp(-sq(x*2.7)-sq(y*12))];
    case 60: {
      const f = fbm(x*.39,y*.7,12,5,28)-.5;
      const hot = smooth(.37,.03,abs(y+.32*f)+.23*x);
      return [1,.07+.39*hot,.03,hot*smooth(-.97,-.64,x)*smooth(.93,.15,x+.4*f)];
    }
    case 61: return [1,.77,.39,exp(-sq(y*4.36)-sq(x*1.88))];
    case 62: return [1,.37,.058,exp(-sq(d*1.84))];
    case 63: return [1,.97,.87,exp(-sq(d*2.96))];
  }
}

function textures() {
  const frames = [...fireSheet(7,false),...fireSheet(91,true),...smokeSheet(552)];
  png(file('sprite.png'),N*8,N*8,(u,v,i,j)=>{
    const frame=floor(i/N)+8*floor(j/N);
    const x=2*((i%N+.5)/N)-1,y=1-2*((j%N+.5)/N);
    const rgba=frame<56? frames[frame](x,y,i%N,j%N) : garnish(frame,x,y);
    rgba[3]*=smooth(.976,.80,max(abs(x),abs(y)));
    return rgba;
  });
  // Advection, filament grain and holes are separate repeating fields.
  png(file('surface.png'),512,512,(u,v)=>{
    const wind=fbm(u,2*v,4,6,102);
    const curl=fbm(u+.12*wind,v,5,5,109);
    const grain=fbm(u+.04*curl,4*v+.15*curl+.31*wind,9,5,114);
    const sheets=fbm(u+.16*wind,2*v+.28*curl,6,6,337);
    return [wind,curl,grain,sheets];
  });
}
if (!process.argv.includes('--motion')) textures();

const w=new World(import.meta.url,{
  title:'Flame Trail',
  description:'White-hot ribbons bank over the ground, shedding tongues of gold, rising soot and long copper sparks.',
  channels:'R wind / G curl / B filament grain / A torn sheets',
  atlas:[8,8],accent:[1,.52,.21],
  layers:['Flame core','Ribbons','Windblown fire','Smoke wake','Sparks','Glare','Ground light'],
  curve:[[0,0],[.12,1],[3.69,1],[3.85,.84],[4,0]],
});
const roll=rng(42312);
const range=(a,b)=>mix(a,b,roll());
const advance=(p,d,amount)=>p.map((v,i)=>v+amount*d[i]);
const cross=([x,y,z],[a,b,c])=>[y*c-z*b,z*a-x*c,x*b-y*a];
const unit=v=>advance([0,0,0],v,1/hypot(...v));
const fade=(u,start=.1,end=.72)=>smooth(0,start,u)*smooth(1,end,u);
const rise=(freq,t)=>1-exp(-freq*max(0,t));
const add={add:true};
const stop=3.81;

function path(t) {
  const phase=5.1*(t-1.45);
  return [
    10.85*(t-1.7)+.25*sin(3.1*t),
    2.74+1.8*sin(phase)+.45*cos(3.66*t+.3)-.28*cos(7.1*t-.4),
    1.62*cos(phase)+.82*sin(2.1*t+.5),
  ];
}
function basis(t) {
  const tangent=unit(advance(path(t+.001),path(t-.001),-1));
  const side=unit(cross(tangent,[0,1,0]));
  const normal=cross(side,tangent);
  return {
    tangent,normal,side,
    radial:theta=>advance(advance([0,0,0],normal,cos(theta)),side,sin(theta)),
  };
}

w.camera(t=>{
  const follow=t-.426*smooth(-.2,.85,t)-.11*sq(smooth(3.66,4.11,t));
  const x=path(follow)[0], z=.51*sin(2.03*t+.77);
  return {
    eye:[x+1.4*cos(t*1.34),3.58+.82*cos(1.8*t),z+13.73-.52*sin(2.64*t)],
    aim:[x,3.13+.19*sin(5.1*(t-1.77)),z],
    roll:.032*cos(4.62*t),fov:38.3+1.24*sin(2.1*t),
  };
});

// The U coordinate is the passage time at a given station. Woven strips
// and a crossed inner pair keep the trail readable from an orbiting eye.
function ribbon(layer,width,radius,angle,frequency,life,color,turbulence) {
  const points=[],uv=[],faces=[];
  const steps=207, seed=range(.1,9.8);
  for (let i=0;i<=steps;i++) {
    const t=stop*i/steps;
    const frame=basis(t);
    const twist=angle+t*frequency+.43*sin(8.62*t+seed);
    const center=advance(path(t),frame.radial(twist),radius*(.82+.29*sin(12*t+seed)));
    const axis=frame.radial(twist+.21*cos(11*t+seed));
    for (const v of [0,1]) {
      const distance=(v-.5)*width*(1+.12*sin(16*t+seed));
      points.push(advance(center,axis,distance).map(a=>+a.toFixed(6)));
      uv.push([+t.toFixed(6),v]);
    }
    const a=i*2;
    if (i>0) faces.push([a-2,a,a-1],[a-1,a,a+1]);
  }
  const mesh=w.mesh(points,faces,uv);
  w.track(layer,'mesh',0,4,1,()=>({
    c:color,fx:[seed,life,turbulence,stop],
  }),{mesh,add:true});
}
ribbon(0,1.14,0,.21,.18,.97,[3.47,1.73,.48],.38);
ribbon(0,1.27,0,1.76,.18,.92,[3.22,1.26,.29],.48);
ribbon(1,2.47,.12,-.24,1.8,1.24,[2.55,.62,.13],1.12);
ribbon(1,2.08,.22,1.1,-2.64,1.17,[2.38,.28,.06],1.26);
ribbon(1,1.02,.52,.88,7.84,1.14,[2.94,1.12,.21],1.05);
ribbon(1,.58,.57,3.71,7.84,1.22,[2.73,.64,.18],.76);
ribbon(1,.21,.76,.74,-9.25,1.32,[3.68,1.39,.26],.62);

// A narrow, overexposed leading edge rises and snaps shut as the source
// goes out. Keep its halo separate from the hotter strip in the middle.
for (let i=0;i<3;i++) {
  const width=[.34,.87,1.57][i], length=[.119,.184,.224][i];
  const c=[[8.9,8.4,7.3],[4.64,2.95,.68],[2.77,.62,.16]][i];
  w.track(0,'beam',0,stop,125,(t,u)=>({
    p:path(t+.024),q:path(max(0,t-length)),
    s:[width*.34,width*(1.57+.22*sin(t*35+i)),1],
    c,frame:i===0?61:60,a:fade(u,.041,.97),
  }),add);
}
for (const [size,c,frame,d] of [
  [1.17,[6.3,4.7,2.9],63,-.013],
  [2.71,[1.27,.34,.087],56,-.035],
  [4.97,[.47,.056,.012],56,-.077],
  [6.91,[2.12,1.06,.51],59,-.017],
]) {
  w.track(5,'sprite',0,stop+.07,112,(t,u)=>({
    p:path(min(stop,max(0,t+d))),s:[size,size*(frame===59?.13:1),1],
    r:[0,0,.04*cos(5*t)],frame,c,
    a:(.82+.15*sin(t*31))*fade(u,.046,.946),
  }),add);
}

function emit(every,life,fn) {
  for (let i=0;i<every;i++) {
    const start=(i+roll())/every*stop;
    const length=range(...life);
    const root=path(start), axes=basis(start);
    fn({
      start,root,axes,
      track(layer,type,intervals,sample,opts) {
        w.track(layer,type,start,min(start+length,4),intervals,
          t=>sample(t-start,(t-start)/length),opts);
      },
    });
  }
}

// Hot, turbulent sheets move with a fraction of the forward velocity.
// Wind stretches their tips upstream. The outer tongues break free and
// keep climbing even as the next bend heads back down toward the floor.
emit(258,[.52,1.23],({start,root,axes,track})=>{
  const outer=roll()<.56;
  const phi=range(0,TAU), radial=axes.radial(phi);
  const width=outer?range(.83,1.51):range(1.78,2.74);
  const distance=range(1.36,3.44),spread=outer?range(.52,1.37):range(.11,.64);
  const lift=range(.24,.83), tumble=range(-.97,.97);
  const first=roll()<.5?0:20;
  const heat=range(.74,1.25);
  track(2,'beam',14,(dt,u)=>{
    const opening=rise(6.8,dt);
    const p=advance(advance(root,axes.tangent,.91*opening),radial,spread*(.16+.68*u));
    p[1]+=lift*dt*dt;
    const drift=axes.radial(phi+tumble*(.35+u));
    const length=distance*(.52+opening*.69);
    const behind=path(start+(.91*opening-length)/13.3);
    const q=advance(advance(p,axes.tangent,-length),drift,spread*(.12+.82*opening));
    for (let i=0;i<3;i++) q[i]=mix(q[i],behind[i],.65);
    q[1]+=lift*(.18+.91*u);
    for (const point of [p,q]) {
      if (point[1]>5) point[1]=5+1.31*Math.tanh((point[1]-5)/1.31);
      if (point[1]<.93) point[1]=.93+.71*Math.tanh((point[1]-.93)/.71);
    }
    return {
      p,q,s:[width*(.86+.39*opening),width*(.48+.64*u),1],frame:first+19*clamp(u),
      c:[(2.44-1.16*u)*heat,(.67-.46*u)*heat,.19-.15*u],a:fade(u,.18,.45)*(outer?.82:.48),
    };
  },add);
});

// A warmer band under the eddies picks up reflected fire. The broad,
// cool part of the smoke lags further behind and has a slower ascent.
emit(145,[1.04,1.89],({root,axes,track})=>{
  const theta=range(0,TAU), radial=axes.radial(theta);
  const offset=range(.24,.92), lift=range(.42,1.63);
  const spin=range(-1.12,.75), size=range(1.46,2.83);
  const aspect=range(.52,1.02), scale=range(.32,.71);
  track(3,'sprite',13,(dt,u)=>{
    const p=advance(advance(root,radial,offset*(.28+rise(3,dt))),axes.tangent,rise(4,dt)*.52);
    p[1]+=lift*dt;
    p[2]-=.44;
    const diameter=size*(.37+.94*rise(2.3,dt)+.39*u);
    return {
      p,s:[diameter,diameter*aspect,1],r:[0,0,.39*spin+spin*u],
      frame:40+15*clamp(u),a:scale*fade(u,.23,.49),
      c:[.76+.94*sq(1-u),.91+.59*sq(1-u),1.24],
    };
  });
});

// Cinders decelerate quickly. Their trajectory segments shrink as they
// lose speed, so the hottest flecks leave the longest curved streaks.
emit(735,[.36,1.32],({root,axes,track})=>{
  const theta=range(0,TAU);
  const direction=axes.radial(theta);
  const v=advance(advance([0,0,0],direction,range(1.9,6.84)),axes.tangent,range(-6.1,6.02));
  v[1]+=range(.31,1.58);
  const width=range(.017,.049), drag=range(1.66,3.3);
  const shutter=range(.027,.115), heat=range(.39,1.32);
  const origin=advance(root,direction,range(.048,.57));
  function flight(t) {
    const dt=max(0,t);
    const p=advance(origin,v,rise(drag,dt)/drag);
    p[1]-=1.13*dt*dt;
    return p;
  }
  track(4,'beam',11,(dt,u)=>{
    const q=flight(dt);
    return {
      p:flight(dt-shutter),q,s:[width*.39,width,1],frame:57,
      c:[7.8*heat,heat*(3.64-2.86*u),.84-.63*u],
      a:fade(u,.094,.49)*smooth(.0,.28,q[1]),
    };
  },add);
});
emit(196,[.68,1.64],({root,axes,track})=>{
  const theta=range(0,TAU), radius=range(.12,2.14);
  const width=range(.034,.094), lift=range(.35,2.34);
  track(4,'sprite',14,(dt,u)=>{
    const p=advance(root,axes.radial(theta+.52*sin(6*dt+theta)),radius*rise(3.4,dt));
    p[0]-=.84*dt;
    p[1]+=lift*dt;
    return {
      p,s:[width,width*1.71,1],r:[0,0,theta+dt*4],frame:58,
      c:[5.33,1.87-1.43*u,.56],a:fade(u,.18,.68)*(.65+.34*sin(27*dt+theta)),
    };
  },add);
});

// Multiple moving light samples keep the reflected pool aligned with
// the curved tail. Height reduces the exposure on the rocky floor.
for (let i=0;i<6;i++) {
  const lag=i*.158;
  w.track(6,'light',lag,min(4,stop+lag),82,(t,u)=>{
    const p=path(t-lag), near=1-smooth(.4,4.9,p[1]);
    return {
      p,s:4.7+p[1]*.49,c:[3.61,.78,.134],
      a:fade(u,.041,.95)*exp(-lag*2.51)*(.27+near*.72),
    };
  });
}
w.save();
