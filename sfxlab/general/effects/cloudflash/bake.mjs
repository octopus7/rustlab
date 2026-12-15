// Six cloud volumes, each photographed both at rest and with a light buried
// inside it. During playback the flash travels along the front by compositing
// the two exposures of each cell, with an independent, branching leader.
import {World} from '../../tools/world.mjs';
import {filteredPng as png, rng, fbm, clamp, smooth} from '../../tools/texture.mjs';

const file = name => new URL(name,import.meta.url);
const {exp, sqrt, abs, sin, cos, floor, PI} = Math;
const N = 512, area = N*N, slice = () => new Float32Array(area);
const mix = (x,y,k) => x+(y-x)*k;

// Erode the bases into wisps. A warped high-frequency layer breaks up the
// silhouette of the cauliflower tops separately from the long low shears.
function field(u,v) {
  const x = fbm(u,v,5,6,405), y = fbm(u,v,7,6,162);
  const detail = fbm(u+0.071*y,v+0.057*x,14,6,224);
  const w = fbm(u+0.24*detail,v*2+0.21*y,9,6,845);
  return [x,y,detail,smooth(0.26,0.78,0.56*w+0.44*detail)];
}

function volume(index,profile) {
  const random = rng(26512 + index*148);
  const plume = [];
  function puff(x,y,z,r,h,d,count) {
    plume.push([x,y,z,r,h,d]);
    for (let i=0; i<count; i++) {
      const angle = (i+random())*2*PI/count, inclination = 2.7*(random()-0.42);
      const size = (0.27+0.36*random())*r;
      puff(x+r*cos(angle)*cos(inclination)*0.92, y+h*sin(angle)*cos(inclination)*0.95,
        z+d*sin(inclination)*0.91, size, size*(0.69+0.57*random()),size*0.87,count>5 ? 4 : 0);
    }
  }
  for (const [x,y,r,h] of profile) puff(x,y,122+random()*29,r,h,0.76*r,13);
  const shape = slice(), offsets = new Uint32Array(area), erosion = slice(), border = slice();
  for (let i=0; i<area; i++) {
    const x = i%N, y = i>>9, [a,b,c,w] = field(x/N+index*0.487,y/N+index*0.342);
    const u = Math.max(1,Math.min(N-2,Math.round(x+38*(a-0.5)+12*(c-0.5))));
    const v = Math.max(1,Math.min(N-2,Math.round(y+39*(b-0.5)+9*(w-0.5))));
    offsets[i] = v*N+u;
    erosion[i] = (c-0.5)*37+(w-0.5)*17+(a-0.5)*21;
    border[i] = smooth(8,47,Math.min(x,N-x-1,y,N-y-1));
  }

  // The far-to-near sweep advects the solar optical depth in a straight
  // line. The embedded flash sees the preceding slice in perspective, so
  // sample that second depth field along the ray to its point of origin.
  const opacity = slice(), diffuse = slice(), rim = slice(), energy = slice();
  const px = 251+sin(index*2.45)*33, py = 239+cos(index*1.37)*33, pz = 82;
  let sky = slice(), nextSky = slice(), flash = slice(), nextFlash = slice();
  for (let z=0;z<=264;z+=4) {
    shape.fill(-128);
    for (const [x,y,cz,r,h,d] of plume) {
      const f = (1-((z-cz)/d)**2)*r*0.5, limit = (f+29)*2/r;
      if (limit<0) continue;
      const top = Math.max(0,floor(y-sqrt(limit)*h)), bottom = Math.min(N,y+sqrt(limit)*h);
      for (let iy=top;iy<bottom;iy++) {
        const gap = f-0.5*r*((iy-y)/h)**2;
        if (gap < -29) continue;
        const span = sqrt(2*r*(gap+29));
        const left = Math.max(0,floor(x-span)), right = Math.min(N,x+span);
        for (let ix=left,i=iy*N+left; ix<right; ix++,i++) {
          shape[i] = Math.max(shape[i],gap-0.5*(ix-x)**2/r);
        }
      }
    }
    const shrink = z<=pz+4 ? 0 : 1-4/(z-pz);
    for (let y=8;y<N-8;y++) {
      const v = mix(py,y,shrink), row = floor(v)*N, ky = v-floor(v);
      for (let x=8,i=y*N+8; x<N-8;x++,i++) {
        const dSun = sky[i-5*N-2], u = mix(px,x,shrink), j = row+floor(u), kx = u-floor(u);
        const dFlash = z<=pz+4 ? 0 : mix(mix(flash[j],flash[j+1],kx),mix(flash[j+N],flash[j+N+1],kx),ky);
        const layer = shape[offsets[i]];
        let mass = 0;
        if (layer > -29) {
          const shift = ((z>>2)&63)*N+((z*3)&127);
          const n = erosion[i]*0.84 + 0.43*erosion[(i+shift)&(area-1)];
          mass = 0.49*border[i]*smooth(-13,19,layer+n);
          if (mass>0) {
            const trans = exp(-mass), a = 1-trans;
            const sun = exp(-0.83*dSun-0.3*mass), ambient = exp(-0.153*dSun-0.24*mass);
            const dx = (x-px)/112, dy = (y-py)/100, dz = (z-pz)/137;
            const falloff = 1/(0.48+dx*dx+dy*dy+dz*dz);
            const multiple = exp(-0.096*dFlash) * 0.66 + 0.34*exp(-0.39*dFlash);
            const light = falloff*(0.14 + multiple*1.05)*(1+0.37*ambient);
            opacity[i] = opacity[i]*trans + a;
            rim[i] = rim[i]*trans + a*sun;
            diffuse[i] = diffuse[i]*trans + a*ambient;
            energy[i] = energy[i]*trans + a*light;
          }
        }
        nextSky[i] = dSun + mass;
        nextFlash[i] = dFlash + (z>pz ? mass : 0);
      }
    }
    [sky,nextSky] = [nextSky,sky];
    [flash,nextFlash] = [nextFlash,flash];
  }
  return [false,true].map(lit => (u,v,i) => {
    const k = 1/Math.max(0.0001,opacity[i]);
    const a = diffuse[i]*k, b = rim[i]*k, e = lit ? energy[i]*k : 0;
    return [0.016+0.073*a+0.17*b+0.52*e**1.47,
      0.023+0.11*a+0.18*b+0.62*e**1.28,0.047+0.184*a+0.19*b+0.99*e,opacity[i]];
  });
}

function textures() {
  const tiles = [
    [[112,263,62,68],[200,246,79,90],[317,204,78,100],[395,267,54,63]],
    [[131,214,65,83],[249,251,104,87],[374,276,68,63]],
    [[129,282,69,74],[221,209,83,98],[317,262,74,82],[397,298,47,59]],
    [[136,221,68,68],[231,287,86,80],[333,235,84,70],[411,253,43,73]],
    [[129,298,62,77],[212,244,80,114],[334,239,99,86]],
    [[113,237,58,77],[193,271,65,85],[296,254,89,108],[390,254,68,67]],
  ].flatMap((profile,i) => volume(i,profile));
  // Diffuse halo, two widths of leader and a long streamer of scud.
  tiles.push((u,v) => {
    const q = 4*((u-0.5)**2+(v-0.5)**2);
    return [1,1,1,smooth(0.94,0.42,q)*(0.72*exp(-14*q)+0.28*exp(-4*q))];
  });
  for (const wide of [true,false]) {
    tiles.push((u,v) => {
      const q = (v-0.5)**2;
      const a = exp(-q*(wide ? 281 : 110));
      return [0.25+0.75*a,0.46+0.54*a,1,
        smooth(0.003,0.012,Math.min(u,1-u))*smooth(0.48,0.26,abs(v-0.5))*(0.83*a+0.17*exp(-19*q))];
    });
  }
  tiles.push((u,v) => {
    const [a,b,c,d] = field(u*0.6,v*0.45);
    const k = smooth(0.49,0.19,abs(u-0.5))*smooth(0.45,0.06,abs(v-0.47+0.046*sin(8*u)));
    return [0.056+0.07*a,0.083+0.09*b,0.112+0.14*c,k*d*smooth(0.008,0.075,Math.min(v,1-v))];
  });
  png(file('sprite.png'),4*N,4*N,(u,v,x,y) => {
    const ix=x%N, iy=y%N;
    return tiles[floor(x/N)+4*floor(y/N)]((ix+0.5)/N,(iy+0.5)/N,iy*N+ix);
  });
  png(file('surface.png'),N,N,field);
}

const w = new World(import.meta.url, {
  title:'Cloud Lightning',
  description:'A blue-white discharge crawls from cloud to cloud, briefly revealing the folds inside the storm front.',
  channels:'R water vapour / G turbulence / B fine erosion / A cloud cover',
  accent:[0.61,0.69,1],atlas:[4,4],
  layers:['Storm front','Sheet lightning','Leaders','Forks','Air glow','Low scud','Valley light'],
  curve:[[0,1],[4,1]],
});
const tilt = 0.256, st = sin(tilt), ct = cos(tilt), random = rng(349341);
const rand = (a,b) => mix(a,b,random());
const world = (x,y,d) => [x*d/100,1.7+d*(st+0.01*y*ct),100-d*(ct-0.01*y*st)];
w.camera(t => {
  const u = t-1.7, eye=[u*1.54,1.7+0.13*u,100-u*1.76];
  return {eye,aim:[eye[0],eye[1]+st*100,eye[2]-ct*100],fov:44-0.51*u};
});

// Four independent paths. Only the two central events light the entire
// bank. Travel time along each path is preserved through all subdivisions.
const paths = [
  {start:0.22,span:0.245,power:0.65,depth:107,
    line:[[-68,15],[-57,11],[-52,12],[-43,8],[-42,10],[-35,9],[-24,16],[-19,15]]},
  {start:1.28,span:0.404,power:1,depth:97,
    line:[[-64,9],[-51,15],[-47,13],[-37,17],[-29,10],[-31,9],[-24,6],[-18,8],[-12,3],
      [-6,5],[0,3],[4,8],[12,9],[18,16],[25,14],[23,12],[30,10],[43,14],[46,12],[57,19],[64,17]]},
  {start:2.67,span:0.367,power:0.94,depth:100,
    line:[[67,10],[57,8],[50,12],[45,11],[38,15],[34,13],[29,18],[18,19],[10,12],
      [1,14],[-6,11],[-13,13],[-20,10],[-27,12],[-33,6],[-42,9],[-48,7],[-58,12]]},
  {start:3.54,span:0.173,power:0.42,depth:110,
    line:[[-56,19],[-51,17],[-46,20],[-41,16],[-31,15],[-27,12],[-22,12]]},
];
function pulse(t,delay,tail) {
  return smooth(delay-0.055,delay,t) * exp(-Math.max(0,t-delay)/tail);
}
function charge(t,x,y) {
  let exposure = 0;
  for (const {line,start,span,power} of paths) {
    const a = line[0][0], b = line.at(-1)[0], u = clamp((x-a)/(b-a));
    const distance = ((y-11-4*sin(8*u))/24)**2 + ((x-mix(a,b,u))/17)**2;
    const local = t-start-u*span, ret = t-start-span;
    const leader = pulse(local,0,0.114)+0.32*pulse(local,0.11,0.153);
    const echo = 0.64*pulse(ret,0.012,0.138)+0.32*pulse(ret,0.146,0.209);
    exposure += power*exp(-distance)*(0.85*leader+echo);
  }
  return exposure;
}

// Each bright sample sits on the same moving sprite as the corresponding
// dark exposure. Keep these separate so the discharge can be muted alone.
function bank(id,depth,x,y,width,height,angle,tint,opacity,power,speed) {
  const phase = rand(0,2*PI), scale = depth/100;
  function motion(t,offset=0) {
    const u=t-1.7, left=x+speed*u, up=y+0.66*sin(phase+1.33*t);
    return {p:world(left,up,depth-offset),s:[width*scale*(1+u*0.018),height*scale*(1+u*0.027),1],
      r:[0,0,angle+0.038*sin(phase+u*1.1)],frame:2*id};
  }
  w.track(0,'sprite',0,4,24,t => ({...motion(t),c:tint,a:opacity}));
  if (!power) return;
  const violet = 0.5+0.5*sin(phase);
  w.track(1,'sprite',0,4,144,t => {
    const light = charge(t,x+speed*(t-1.7),y)*power;
    // A slight depth bias keeps the two plates in the same order between
    // samples. Put the varying part in alpha so dark cells can be culled.
    const k = Math.max(1,light);
    return {...motion(t,0.041),frame:2*id+1,c:[k*(1.17+0.84*violet),k*(1.57-0.58*violet),k*2.09],
      a:opacity*clamp(light)};
  },{add:true});
}
for (let i=0;i<9;i++) {
  bank(i%6,173-i, (i-4)*21,-10+rand(-1.4,2.6), rand(42,63),rand(10,23),rand(-0.1,0.1),
    [0.98,0.71,0.69],0.63,0.17,1.4);
}
for (let i=0;i<8;i++) {
  bank((i*5+1)%6,154-i,(i-3.5)*25,13+rand(-4,5), rand(47,76),rand(49,72),rand(-0.18,0.21),
    [0.63,0.7,0.89],0.97,0.79,2.13);
}
for (let i=0;i<7;i++) {
  bank((i+3)%6,138-i,(i-3)*27+rand(-3,3),32+rand(-3,3),rand(54,80),rand(40,61),rand(2.8,3.38),
    [0.41,0.52,0.66],0.98,0.49,2.7);
}
for (let i=0;i<9;i++) {
  const x = (i-4)*20, y = 9+5*sin(i*1.09);
  bank([3,0,4,1,5,3,2,0,1][i],126-i,x,y,rand(37,57),rand(29,53),rand(-0.29,0.3),
    [0.74,0.78,0.93],0.92,0.72,2.8);
}
for (let i=0;i<7;i++) {
  const x = (i-3)*27+rand(-4,4);
  bank([4,3,5,1,2,0,4][i],89-i,x,-3+rand(-3,3),rand(46,71),rand(22,32),rand(-0.22,0.16),
    [0.51,0.55,0.63],0.985,0.155,3.9);
}
for (const [id,x,y,width,h,r] of [[4,-64,28,76,53,3.3],[1,-25,35,64,40,3.31],
  [3,8,32,59,36,3.04],[2,41,36,49,57,2.82],[0,69,26,57,50,3.1]]) {
  bank(id,78+x*0.038,x,y,width,h,r,[0.26,0.35,0.5],0.97,0.17,4.44);
}
for (let i=0;i<11;i++) {
  const x = (i%6-2.5)*31+rand(-4,4), y = i<6 ? rand(-9,-3) : rand(20,28);
  const d=58+i,angle=rand(-0.2,0.21);
  w.track(5,'sprite',0,4,8,t => ({p:world(x+6*(t-1.7),y+0.43*t,d),s:[0.86*d,0.125*d,1],
    r:[0,0,angle],frame:15,c:[0.51,0.62,0.88],a:0.54}));
}

// Break each main segment into skewed, nonuniform steps. The branches are
// rooted exactly on the parent, including their arrival time and depth.
function fracture(line,depth,amount) {
  for (let d=0;d<depth;d++) {
    const next = [line[0]];
    for (let i=1;i<line.length;i++) {
      const [x,y,z,time] = line[i-1], [u,v,w,t] = line[i];
      const s = rand(0.24,0.76), q=rand(-amount,amount);
      next.push([mix(x,u,s)-(v-y)*q,mix(y,v,s)+(u-x)*q,mix(z,w,s)+rand(-0.49,0.49),mix(time,t,s)],line[i]);
    }
    line=next;
    amount*=0.853;
  }
  return line;
}
function thread(path,line,branch,width,brightness) {
  const peak = path.start+path.span+0.013;
  for (let i=1;i<line.length;i++) {
    const [x,y,z,start] = line[i-1], [u,v,d] = line[i];
    const end = Math.min(4,peak+0.27);
    // At game resolution a subpixel wire can blink on an oblique segment.
    // Keep a small finite width and taper the radiance at the tips instead.
    const taper = branch ? smooth(0,0.71,1-i/line.length) : smooth(0,9,Math.min(i,line.length-i));
    const size = Math.max(1.18,width*rand(0.84,1.15)*(0.76+0.24*taper))*z/100;
    const weight = brightness*rand(0.81,1.23)*path.power*taper;
    const bury = branch ? 0 : 19*(1-taper);
    const p=world(x+0.023*(x-u),y+0.023*(y-v),z+bury),q=world(u+0.023*(u-x),v+0.023*(v-y),d+bury);
    const c = [2.81*weight,3.22*weight,5.45*weight];
    w.track(branch?3:2,'beam',start,end,Math.ceil((end-start)*34),t => {
      const local=t-start, age=t-peak;
      const hot=0.81*pulse(local,0.017,0.103)+pulse(age,0,0.055)+0.19*pulse(age,0.133,0.054);
      return {p,q,c,s:[size,size,1],frame:branch?14:13,
        a:clamp(hot)*smooth(0,0.018,local)*smooth(end,end-0.075,t)};
    },{add:true});
  }
}
for (const path of paths) {
  const {start,span,line,depth,power} = path;
  const control = line.map(([x,y],i) => [x,y,depth+rand(-3,3),start+i*span/(line.length-1)]);
  const trunk = fracture(control,3,0.32);
  thread(path,trunk,false,2.38,1);
  for (let i=5;i<trunk.length-6;i+=floor(rand(8,15))) {
    const [x,y,z,t] = trunk[i], [a,b] = trunk[i-5];
    const angle = Math.atan2(y-b,x-a) + (random()>0.45 ? 1 : -1)*rand(0.43,1.21);
    const length = rand(5.4,16.9), dx = length*cos(angle), dy = length*sin(angle);
    const fork = fracture([trunk[i],[x+dx,y+dy,z+rand(-4,5),t+0.047]],4,0.45);
    thread(path,fork,true,1.22,0.61);
    if (random()<0.67) {
      const [px,py,pz,pt] = fork[7];
      const twig = fracture([fork[7],[px+dy*0.43,py-dx*0.43,pz+1.21,pt+0.033]],3,0.38);
      thread(path,twig,true,0.86,0.31);
    }
  }
  for (let i=0;i<control.length;i+=2) {
    const [x,y,z,hit] = control[i], diameter = rand(19,36)*z/100;
    const end = Math.min(4,start+span+0.49);
    w.track(4,'sprite',hit-0.074,end,36,t => {
      const e = pulse(t,hit,0.108)+0.43*pulse(t,start+span+0.021,0.125);
      return {p:world(x,y,z+3),s:[diameter,diameter*0.74,1],frame:12,
        c:[0.35,0.57,1.48],a:clamp(e*power)*smooth(end,end-0.13,t)};
    },{add:true});
  }
  w.track(6,'flash',start-0.06,Math.min(4,start+span+0.56),48,t => ({
    c:[0.084,0.095,0.182],a:clamp(power*(0.42*pulse(t,start,0.16)+pulse(t,start+span+0.013,0.114)))
  }));
  w.track(6,'light',start-0.06,Math.min(4,start+span+0.53),36,t => {
    const u = clamp((t-start)/span);
    return {p:world(mix(line[0][0],line.at(-1)[0],u),10,69),s:101,c:[0.46,0.58,1.19],
      a:clamp(power*(0.52*pulse(t,start,0.32)+pulse(t,start+span+0.013,0.118)))};
  });
}
w.save();
if (!process.argv.includes('--motion-only')) textures();
