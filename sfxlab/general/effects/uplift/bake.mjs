// Run from the repository root with node sfxlab/general/effects/uplift/bake.mjs.
import { World } from '../../tools/world.mjs';
import { clamp, fbm, noise, filteredPng as png, rng, smooth } from '../../tools/texture.mjs';

const file = name => new URL(name, import.meta.url);
const pi = Math.PI, tau = pi * 2;
const { abs, cos, sin, min, max, exp, hypot, floor, pow } = Math;
const fract = x => x - floor(x);
const mix = (a,b,t) => a + (b-a)*t;
const random = rng(59137);
const range = (a,b) => mix(a,b,random());
const pick = a => a[floor(random()*a.length)];
const delta = a => range(-a,a);
const times = (n,fn) => Array.from({length:n},(_,i)=>fn(i));
const scale = (a,s) => a.map(x=>x*s);
const sum = (a,b) => a.map((x,i)=>x+b[i]);
const lerp = (a,b,t) => a.map((x,i)=>mix(x,b[i],t));
const w = new World(import.meta.url, {
  title:'Tectonic Uplift',
  description:'A thrust fault runs through the valley. Red sandstone and slate heave forward in broken shelves, sending scree cascading through sunlit dust.',
  channels:'RGB sedimentary rock albedo / A weathered relief',
  accent:[0.96,0.61,0.31],
  atlas:[4,4],
  layers:['Thrust sheets','Footwall','Scree','Airborne rock','Grit','Dust jets','Dust clouds','Cracks & shadows'],
  curve:[[0,1],[4,1]],
});

// A measured section, starting with the dark crust at the surface. A single
// bedding plane can be traced around a corner and over separately moving chips.
// Base depth, albedo, resistance to erosion, number of joints along the tile.
const beds = [
  [0.041,[0.23,0.206,0.176],0.57,17],
  [0.119,[0.18,0.172,0.179],0.85, 9],
  [0.141,[0.36,0.29,0.224],0.77,15],
  [0.176,[0.15,0.109,0.10],0.29,11],
  [0.252,[0.46,0.249,0.121],0.77, 6],
  [0.266,[0.67,0.474,0.272],0.68,10],
  [0.352,[0.435,0.213,0.116],0.8, 8],
  [0.394,[0.294,0.138,0.085],0.41, 7],
  [0.411,[0.545,0.338,0.245],0.44,16],
  [0.465,[0.26,0.139,0.10],0.64,10],
  [0.512,[0.271,0.218,0.19],0.41,13],
  [0.627,[0.424,0.361,0.289],0.89, 6],
  [0.656,[0.194,0.162,0.149],0.32,12],
  [0.738,[0.192,0.18,0.184],0.77, 8],
  [0.75, [0.398,0.321,0.24],0.64,17],
  [0.837,[0.179,0.171,0.178],0.67,10],
  [0.892,[0.12,0.115,0.119],0.37,15],
  [0.965,[0.246,0.182,0.154],0.81, 8],
  [1,    [0.306,0.211,0.156],0.58,11],
];

// Fractures seen looking down on the rock. Store this relief in alpha,
// independent of the side-wall RGB, so the upper faces are not striped.
const sites=times(64,i=>[0.13+0.74*noise(i/64,0,64,991),
  0.13+0.74*noise(i/64,0,64,513),noise(i/64,0,64,875)]);
function jointHeight(u,v) {
  const x=u*8,y=v*8;
  let best=9,next=9,shade=0;
  for (let i=floor(x)-1; i<=floor(x)+1; i++) {
    for (let j=floor(y)-1; j<=floor(y)+1; j++) {
      const [a,b,d]=sites[(i&7)+(j&7)*8];
      const r=(x-i-a)**2+(y-j-b)**2;
      if (r<best) { next=best; best=r; shade=d; }
      else if (r<next) next=r;
    }
  }
  const edge=Math.sqrt(next)-Math.sqrt(best);
  return 0.43+0.2*shade-0.31*(1-smooth(0,0.067,edge))+0.051*(1-smooth(0.07,0.21,edge));
}

function stone(u,v) {
  const grain = noise(u,v,831,3)-0.5;
  const pits = fbm(u,v,125,4,20)-0.5;
  const chips = fbm(u,v,33,5,17)-0.5;
  const clouds = fbm(u,v,6,5,95)-0.5;
  const salts = fbm(u,v,12,4,79)-0.5;
  const x = u + 0.086*salts + 0.021*chips + 0.008*pits;
  const y = fract(v + 0.067*(fbm(u,v,3,5,252)-0.5) + 0.035*clouds + 0.014*chips + 0.004*pits);
  let id = 0;
  while (y > beds[id][0]) id++;
  const [bot,albedo,hardness,freq] = beds[id];
  const top = id ? beds[id-1][0] : 0;
  const dist = min(y-top,bot-y);
  const rake = (id%2 ? 0.51 : -0.27) + sin(id*12.53)*0.36;
  const joint = fract((x+rake*(y-top))*freq+id*0.43);
  const fade = smooth(-0.12,0.09,salts+clouds*0.62);
  const d = min(dist, min(joint,1-joint)/freq + 0.018*(1-fade));
  const flake = smooth(0.001,0.006,d)*(1-smooth(0.006,0.016,d));
  const cavity = (1-smooth(0,0.0055+0.006*chips,d))*(0.64+0.36*smooth(-0.12,0.17,clouds+salts));
  const lamina = fbm(x,y*22,9,4,49)-0.5;
  const stain = smooth(0.02,0.28,salts + 0.53*chips);
  const sparkle = smooth(0.42,0.62,grain+0.6*pits);
  const tone = (1 + clouds*0.75 + chips*0.75 + pits*0.48 + grain*0.31 + lamina*0.74)
    * (1-0.82*cavity) * (1+0.29*flake+0.6*sparkle) * (0.92+0.14*hardness);
  return [
    (albedo[0]+stain*0.048)*tone,
    (albedo[1]+stain*0.008)*tone,
    (albedo[2]-stain*0.016)*tone,
    jointHeight(u+salts*0.067+chips*0.025,v+clouds*0.063+pits*0.013)
      + chips*0.41 + pits*0.26 + clouds*0.28 + grain*0.13,
  ];
}

// Bake a height and optical-depth field first. Probe the field along the
// incident light to give the billows a broken, backlit lip and a dense core.
const tileSize = 256;
function billow(seed) {
  const rand = rng(seed);
  const lobes = [[0,0,0.65],...times(27,i => {
    const a = rand()*tau, d = 0.27+rand()*0.39;
    return [cos(a)*d,sin(a)*d, min(0.92-d,0.12+0.27*rand())*(i<12 ? 1 : 0.55)];
  })];
  const field = new Float32Array(tileSize**2);
  for (let i=0; i<field.length; ++i) {
    const u = ((i%tileSize)+0.5)/tileSize, v = (floor(i/tileSize)+0.5)/tileSize;
    const x = u*2-1, y = v*2-1, r = hypot(x,y);
    if (r>0.98) continue;
    const dx = x+0.31*(fbm(u,v,5,6,seed+9)-0.5);
    const dy = y+0.31*(fbm(u,v,6,6,seed+91)-0.5);
    let h = -2;
    for (const [cx,cy,width] of lobes) {
      const l = width - Math.sqrt((dx-cx)**2+(dy-cy)**2);
      h = max(h,l)+0.014*smooth(0.085,0,abs(l-h));
    }
    const turbulent = fbm(u,v,10,6,seed+31)-0.5;
    const wisps = fbm(u,v,37,4,seed+4)-0.5;
    field[i] = max(0,0.093+h+turbulent*0.44+wisps*0.15)*(1-smooth(0.78,0.97,r));
  }
  const at = (x,y) => x<0 || y<0 ? 0 : field[y*tileSize+x];
  return (x,y) => {
    const d = at(x,y);
    const block = (at(x-3,y-5)+at(x-9,y-12)+at(x-15,y-23)+at(x-22,y-37))*0.25;
    const glint = clamp((d-block)*5);
    const illumination = 0.28+0.53*exp(-4*block)+0.18*glint;
    return [illumination,illumination,illumination,1-exp(-3.9*d)];
  };
}

function groundFracture() {
  const rand = rng(441), segments=[];
  function cut(p,q,r,level) {
    if (level===0) { segments.push([...p,...q,r]); return; }
    const d=hypot(q[0]-p[0],q[1]-p[1]);
    const mid=lerp(p,q,0.36+rand()*0.28);
    mid[0]+=(rand()-0.5)*d*0.24;
    mid[1]+=(rand()-0.5)*d*0.53;
    cut(p,mid,r*(0.8+0.41*rand()),level-1);
    cut(mid,q,r*(0.72+0.37*rand()),level-1);
    if (level===3) {
      const end=[mid[0]+0.1+rand()*0.12,mid[1]+(rand()<0.5?-1:1)*(0.18+rand()*0.17)];
      cut(mid,end,r*0.42,2);
    }
  }
  cut([0.01,0.5],[0.99,0.53],0.031,5);
  return (x,y) => {
    const rubble=noise(x,y,119,85);
    const offset=0.027*(fbm(x,y,23,4,37)-0.5);
    let field=1, lip=false;
    for (const [u,v,w,h,r] of segments) {
      const dx=w-u,dy=h-v;
      const s=clamp(((x-u)*dx+(y-v)*dy)/(dx*dx+dy*dy));
      const d=hypot(x-u-s*dx,y-v-s*dy+offset)-r*(0.81+0.43*rubble)*(1.27-x);
      if (d<field) { field=d; lip=(y-v)*dx>(x-u)*dy; }
    }
    const a=(1-smooth(0.002,0.021,field))*smooth(0.01,0.096,x)
      *(1-smooth(0.86,0.98,x))*(1-smooth(0.39,0.482,abs(y-0.5)));
    const c=lip ? smooth(-0.004,0.006,field)*(0.4+0.56*rubble) : 0.06*rubble;
    return [c,c,c,a];
  };
}

function dustAtlas() {
  const clouds = times(8,i=>billow(19+i*137));
  const fissure = groundFracture();
  const rand = rng(794);
  const grit = times(4,k => times([27,9,5,2][k],i => {
    const a=rand()*tau, d=i===0?0:rand()*0.77, b=rand()*tau;
    const width=(0.04+rand()*0.089)*(i===0 ? [1,1.38,2.1,4.4][k] : 0.57);
    return [cos(a)*d,sin(a)*d,cos(b),sin(b),min(width,0.91-d),0.35+rand()*0.65];
  }));
  png(file('sprite.png'),4*tileSize,4*tileSize,(u,v,i,j) => {
    const f = floor(u*4)+4*floor(v*4);
    if (f<8) return clouds[f](i%tileSize,j%tileSize);
    const s = fract(u*4), l = fract(v*4), x = 2*s-1, y = 2*l-1;
    if (f===10) return fissure(s,l);
    if (f<10) {
      // A jet starts at the left of the tile with a narrow high-pressure core.
      const h = fbm(s,l,5,6,8*f)-0.5;
      const micro = fbm(s,l*3,14,4,19*f)-0.5;
      const w = 0.055+(f===8?0.96:0.62)*s;
      const radius = abs(y+h*s*0.45)/(w*(0.95+h*0.7));
      const density = clamp(0.8+h*1.28+micro*0.98-radius);
      const a = density*smooth(0.01,0.087,s)*(1-smooth(0.29,0.97,s))*(1-smooth(0.72,0.95,abs(y)));
      const light = clamp(0.81+micro*0.35-0.25*y);
      return [light,light,light,a];
    }
    if (f<15) {
      let a = 0, light = 0;
      for (const [dx,dy,c,b,r,m] of grit[f-11]) {
        const X = ((x-dx)*c-(y-dy)*b)/r;
        const Y = ((x-dx)*b+(y-dy)*c)/r;
        const edge = max(X+0.21*Y,-X+0.52*Y,1.85*Y,-1.5*Y-0.27*X,0.8*X-1.19*Y);
        const opacity = 1-smooth(0.91-0.004/r,1+0.004/r,edge);
        if (opacity>a) { a=opacity; light=m*(Y<-0.12 ? 1 : 0.38); }
      }
      return [light,light,light,a*(1-smooth(0.91,0.98,hypot(x,y)))];
    }
    const d = hypot(x,y);
    return [1,1,1,(1-smooth(0.32,0.97,d))*(1-0.26*d)];
  });
}

png(file('surface.png'),1024,1024,stone);
dustAtlas();

const rotate = ([x,y,z],[a,b,c]) => {
  const y1 = y*cos(a)-z*sin(a), z1 = y*sin(a)+z*cos(a);
  const x2 = x*cos(b)+z1*sin(b), z2 = z1*cos(b)-x*sin(b);
  return [x2*cos(c)-y1*sin(c), x2*sin(c)+y1*cos(c), z2];
};
const point = ({p,r},local) => sum(p,rotate(local,r));
const round = x => Math.round(x*100000)/100000;
const box = x => Math.sign(x)*pow(abs(x),0.61);

// Closed polygon sections. Only the back edge has a seam. Duplicate the cap
// there and assign it a planar projection in a separate range of U.
function body(rings,station,depth,cap) {
  const v=[], uv=[], f=[], n=rings[0].length;
  const vertex = (p,t) => { uv.push(t.map(round)); return v.push(p.map(round))-1; };
  for (const [j,ring] of rings.entries()) {
    const offset = v.length;
    for (let i=0; i<=n; i++) {
      vertex(ring[i%n],[station[i],depth[j]]);
      if (i<n && j>0) {
        const a=offset+i-n-1, b=a+1, c=offset+i, d=c+1;
        if ((i+j)%2) f.push([a,b,d],[d,c,a]);
        else f.push([a,b,c],[c,b,d]);
      }
    }
  }
  const capPoint=p=>vertex(p,[30+p[0],p[2]]);
  const centre = capPoint(cap);
  const edge = rings[0].map(capPoint);
  if (n<9) {
    for (let i=0; i<n; i++) f.push([centre,edge[(i+1)%n],edge[i]]);
  } else {
    // Split the crust into an uneven annular strip and a smaller crown.
    // Retain a separate inside vertex for each wall of a narrow joint so
    // triangles never bridge the cut, including on the sharpest concavity.
    const inside=[];
    for (let i=0; i<n; i++) {
      const p=lerp(cap,rings[0][i],0.38+0.12*cos(7*i+cap[0]*10));
      p[1]=mix(cap[1],p[1],0.47)+0.072*sin(4.31*i+cap[1]*10);
      inside.push(capPoint(p));
    }
    for (let i=0; i<n; i++) {
      const j=(i+1)%n, a=inside[i],b=inside[j];
      f.push([a,edge[j],edge[i]],[a,b,edge[j]],[centre,b,a]);
    }
  }
  const last = (rings.length-1)*(n+1);
  for (let i=1; i<n-1; i++) f.push([last,last+i,last+i+1]);
  return w.mesh(v,f,uv);
}

function strata(width,length,high,small,id) {
  let n = small ? 13 : 19;
  const thick=range(3.96,6.05);
  const relief=rng(82079+id*732);
  const outline = times(n,i => {
    const a = tau*(i+delta(0.21))/n-pi/2, r = range(0.85,1.1);
    const x = width*box(cos(a))*0.5*r, z = length*box(sin(a))*0.5*r;
    return [x,delta(small ? 0.11:0.2),z];
  });
  // Insert paired fracture walls at two irregular stations. Keeping each
  // channel narrow at the surface, then excavating the joint deep into the
  // block, gives the silhouette real changes in depth even in profile.
  const breaks = [floor(n*(0.31+0.13*relief())),floor(n*(0.53+0.14*relief()))];
  for (const i of breaks.slice().reverse()) {
    const middle=outline[i];
    const low=lerp(middle,outline[i-1],0.18+relief()*0.38);
    const high=lerp(middle,outline[i+1],0.19+relief()*0.22);
    const reach=0.48+0.28*relief();
    middle[0]*=reach;
    middle[1]-=0.26+0.3*relief();
    middle[2]*=reach;
    for (const p of [low,high]) {
      p[0]*=1+0.12*relief();
      p[1]+=0.27*relief();
      p[2]*=1+0.12*relief();
    }
    outline.splice(i,1,low,middle,high);
  }
  n=outline.length;
  const station=[range(0.4,1.5)];
  for (let i=0; i<n; i++) {
    const [x,,z]=outline[i], next=outline[(i+1)%n];
    station.push(station[i]+hypot(next[0]-x,next[2]-z)/thick);
  }
  const depth=[],rings=[];
  const section = (d,r,jitter) => {
    depth.push(d);
    rings.push(outline.map(([x,y,z],i)=>{
      const k=r+delta(jitter)+0.1*sin(i*37+d*5)+0.051*sin(i*19+d*18);
      const wave=0.15*sin(x*1.5+id)+0.11*cos(z+id)+0.10*sin(5*d+x*0.9);
      return [x*k,y*(1-0.54*smooth(0,0.27,d))+wave-d*thick,z*k];
    }));
  };
  section(0,0.86,0.064);
  section(0.027,0.976,0.059);
  for (let k=0; depth.at(-1)*thick<high; k++) {
    const [b,,h]=beds[k%beds.length];
    const d = b+floor(k/beds.length);
    if (d < 0.06) continue;
    const r=0.83+h*0.24+0.066*d;
    if (d-depth.at(-1)>0.046) section(depth.at(-1)+0.016,r,0.053);
    section(d,r,0.049);
  }
  const cap=[delta(0.003),range(0.03,0.16),delta(0.003)];
  const mesh=body(rings,station,depth,cap);
  return {mesh,outline:rings[0],cap,fx:[station[breaks[0]+1],station[breaks[1]+3],relief(),relief()]};
}

// Reuse a small library of broken chunks for solid talus, cap blocks and
// ballistic debris. The last shapes are low-poly flecks for distant sprays.
const hulls=[];
const chunks = times(18,id => {
  const n = id<9 ? 6 : 4;
  const points=times(n,i=>{
    const t = tau*(i+delta(0.18))/n;
    return [0.5*box(cos(t))*range(0.67,1.1),delta(0.14),0.5*box(sin(t))*range(0.78,1.12)];
  });
  const base = range(0.29,0.88), size=range(0.13,0.31);
  const depths=id<9 ? [0,0.31,1] : [0,1];
  const rings=depths.map(d=>points.map(([x,y,z])=>{
    const f=range(0.71,1.12)*(d===0.31 ? 1.21:0.93);
    return [x*f,0.36+y-0.76*d,z*f];
  }));
  const cap=[0,0.47,0];
  const mesh=body(rings,times(n+1,i=>0.21+size*3*i/n),depths.map(d=>base+d*size),cap);
  hulls[mesh]=[cap,...rings.flat()];
  return mesh;
});

// x, z, width, depth, peak height, pitch, yaw, roll, arrival, rise time.
// The fracture wave moves left to right. A second echelon of shorter blocks
// breaks open in front of the main scarp on the return of each compression.
const plates = [
  [-7.45,-0.66,2.53,2.35,1.06,0.35, 0.28,-0.28,0.07,0.49],
  [-5.92, 0.65,2.73,3.17,2.24,0.26,-0.25,-0.42,0.18,0.63],
  [-4.24,-0.83,3.10,3.76,3.27,0.48, 0.16,-0.58,0.34,0.68],
  [-2.39, 0.32,3.29,3.23,3.74,0.24,-0.35,-0.17,0.52,0.77],
  [ 0.29,-0.45,4.23,4.04,5.39,0.38, 0.17,-0.54,0.77,0.91],
  [ 2.93,-1.41,3.19,4.01,3.98,0.43,-0.21, 0.19,1.04,0.82],
  [ 4.78, 0.12,3.26,3.57,2.57,0.28, 0.29,-0.48,1.33,0.66],
  [ 6.89,-0.52,2.91,2.94,1.63,0.32, 0.17,-0.61,1.59,0.67],
  [ 8.01,-1.21,1.91,2.19,0.81,0.27,-0.17,-0.27,1.91,0.49],
  [-6.72, 2.38,2.27,1.85,0.72,0.43,-0.39, 0.41,0.33,0.49],
  [-5.03, 2.59,1.91,1.94,1.52,0.31, 0.27,-0.71,0.49,0.48],
  [-3.45, 2.01,1.96,2.35,1.05,0.16,-0.25,-0.16,0.74,0.54],
  [-1.98, 2.45,2.48,2.22,1.91,0.52, 0.46,-0.32,0.92,0.65],
  [-0.39, 2.03,1.75,1.79,1.23,0.25,-0.62, 0.53,1.03,0.48],
  [ 1.71, 1.26,2.93,2.45,2.96,0.38,-0.26,-0.62,1.32,0.65],
  [ 3.23, 2.12,1.92,1.59,1.27,0.25, 0.41,-0.24,1.52,0.56],
  [ 4.51, 2.35,2.17,2.11,0.92,0.51, 0.23,-0.46,1.78,0.47],
  [ 6.31, 1.53,2.25,2.27,1.23,0.44,-0.15, 0.31,1.91,0.58],
].map(([x,z,width,length,h,pitch,yaw,roll,start,duration],i)=>{
  const foot=i>=9, rot=[pitch,yaw,roll], peak=start+duration;
  const size=0.68+0.46*Math.sqrt(h);
  const {mesh,outline,cap,fx}=strata(width,length,(h+max(width,length)*0.77)/rotate([0,1,0],rot)[1],foot,i);
  const color=scale([1.03,1,0.98],range(0.77,1.15));
  const drop=0.12+h*0.067, fall=Math.sqrt(drop/6.7);
  const initial = [x+roll*h*0.38, -0.89, z-0.48*pitch*h];
  function pose(t) {
    const f=clamp((t-start)/duration), d=max(0,t-peak), b=max(0,d-fall);
    const travel=1-pow(1-f*f,2.38);
    const settle=drop*min(1,(d/fall)**2)-0.066*exp(-9*b)*abs(sin(19*b));
    const p=lerp(initial,[x,h,z],travel);
    p[1]-=settle;
    const r=scale(rot,0.44*travel+0.56*smooth(0.16,1,f)-0.094*settle/drop);
    r[0]+=0.032*sin(19*d)*exp(-6*d);
    return {p,r,c:color,fx};
  }
  w.track(+foot,'mesh',start,4,Math.ceil((4-start)*30),pose,{mesh});
  return {x,z,width,length,h,foot,start,duration,size,peak,rot,outline,cap,pose,color};
});

// The camera rises with the rupture, then moves past it for parallax on the
// front and rear ridges. Impulses arrive when the plates reach their stops.
w.camera(t=>{
  const k=smooth(0.02,2.04,t), pull=smooth(0.07,1.69,t);
  let shake=0;
  for (const {peak,h} of plates) {
    const d=t-peak;
    if (d>0) shake+=0.016*h*exp(-5*d)*sin(d*31);
  }
  return {
    eye:[4.35-1.78*t,3.08-0.99*k+2.31*smooth(1.8,4,t)+0.29*shake,10.38+4.95*pull+0.52*smooth(2,4,t)],
    aim:[-4.84+4.81*pull+0.11*smooth(1.69,4,t),0.45+2.36*pull-0.51*smooth(2.21,4,t)+shake,0.24],
    fov:36.8+2.76*pull,roll:-0.021*sin(1.43*t)+0.034*shake,
  };
});

// A low, diffuse contact shadow supplements the directional shadow from the
// scene. The anchor is the actual intersection of the moving axis and floor.
function contact(start,centre,wid,len,tint,angle=0) {
  const p=[centre[0],0.018,centre[2]];
  w.track(7,'plane',start,4,1,()=>({
    p,s:[wid,len,1],r:[-pi/2,angle,0],frame:15,c:[0.006,0.004,0.009],a:tint,
  }));
}
for (const {start,peak,width,length,outline,cap,pose,foot} of plates) {
  w.track(7,'plane',start,4,20,t=>{
    const {p,r}=pose(t), axis=rotate([0,1,0],r);
    const center=sum(p,scale(axis,-p[1]/axis[1]));
    const u=smooth(start,start+0.22,t);
    return {
      p:[center[0],0.016,center[2]],r:[-pi/2,r[1],0],
      s:[width*(1.38+u*0.47),length*(1.49+u*0.56),1],
      a:u*0.58,c:[0.009,0.009,0.013],frame:15,
    };
  });
  // Crust broken into pitched shelves, still mechanically attached to the
  // parent plate. Match the plate samples so heavy slabs do not drift.
  for (let j=0; j<(foot?3:6); j++) {
    const edge=outline[floor(outline.length*(j+0.41)/(foot?3:6))];
    const local=lerp(cap,edge,range(0.57,0.89));
    local[1]-=0.02;
    const size=width*range(0.18,0.44);
    const s=[size,size*range(0.19,0.42),size*range(0.5,0.96)];
    const tilt=[delta(0.16),delta(1.18),delta(0.22)];
    const c=scale([0.77,0.89,0.98],range(0.74,1));
    const mesh=chunks[floor(range(0,9))];
    // A constant tail after the initial settling allows a compact cache.
    const end=min(4,peak+0.71);
    const sample=t=>{
      const parent=pose(t);
      return {p:point(parent,local),s,r:sum(parent.r,tilt),c};
    };
    w.track(2,'mesh',start,end,Math.ceil((end-start)*26),sample,{mesh});
    if (end<4) w.track(2,'mesh',end,4,1,()=>sample(end),{mesh});
  }
}

const litDust = [1.03,0.611,0.287], sandDust=[0.609,0.386,0.245], coldDust=[0.288,0.214,0.183];
function cloud(start,life,origin,push,dimensions,tint,strength) {
  if (start>=4) return;
  const frame=floor(range(0,8)), rot=delta(0.37), curl=delta(0.9);
  const lift=range(0.1,0.39), drift=range(0.18,0.66);
  w.track(6,'sprite',start,min(4,start+life),9,t=>{
    const u=(t-start)/life, distance=1-exp(-3.55*u);
    const p=sum(origin,scale(push,distance));
    p[0]+=u*u*drift;
    p[1]+=lift*u+0.17*distance;
    const diameter=0.16+0.53*distance+0.37*u;
    return {
      p,s:[diameter*dimensions[0],diameter*dimensions[1],1],frame,c:tint,
      r:[0,0,rot+curl*(distance*0.56+0.44*u)],
      a:strength*smooth(0,0.13,u)*(1-smooth(0.13,1,u)),
    };
  });
}

function spray(start,origin,vector,width,c) {
  const life=range(0.31,0.71), frame=pick([8,9]);
  w.track(5,'beam',start,min(start+life,4),7,(t,u)=>{
    const progress=1-(1-u)**2;
    const p=sum(origin,scale(vector,progress*0.36*u));
    const q=sum(origin,scale(vector,0.05+progress*0.95));
    q[1]-=1.4*life*u*u;
    return {p,q,s:[width*0.69,width*(1+0.76*u),1],frame,c,
      a:0.72*smooth(0,0.12,u)*(1-smooth(0.11,1,u))};
  });
}

// Dust blooms follow the opening at ground level, with a thin cool band in
// front of the cliff and brighter lofted sheets behind the silhouette.
for (const {x,z,h,width,length,start,peak,foot,size,duration} of plates) {
  for (let k=0; k<(foot?6:12); k++) {
    const side=pick([-1,1]), back=!foot && k%3===0;
    const t=start+range(0,0.7)*duration;
    const origin=[x+delta(width*0.52),0.075,z+length*range(0.29,0.56)*(back?-1:1)];
    const v=[side*range(0.18,1.94),range(0.07,0.65)*(back?1.32*h:1),range(0.54,2.51)*(back?-1:1)];
    const d=range(1.28,2.87)*size;
    const color=back ? litDust : pick([sandDust,coldDust]);
    cloud(t,range(1.38,2.62),origin,v,[d,d*(back?1.27:range(0.52,0.97))],color,range(0.36,0.71));
  }
  for (let k=0; k<(foot?4:8); k++) {
    const dir=pick([-1,1]), side=range(0.18,0.57)*dir;
    const origin=[x+width*side,0.051,z+length*range(0.22,0.5)];
    const t=start+range(0.05,0.58)*duration;
    const thrust=[dir*range(0.65,2.4),range(0.83,2.6)*size,range(0.15,2.23)];
    spray(t,origin,thrust,range(0.39,1.09),sandDust);
  }
  if (!foot) {
    for (let k=0; k<5; k++) {
      const t=peak+range(-0.33,0.12);
      const origin=[x+delta(width*0.5),h*range(0.35,0.81),z-0.6*length];
      const v=[range(-1.23,0.49),range(0.8,2.63),-0.25];
      const d=range(1.23,2.44)*size;
      cloud(t,range(1.16,2.16),origin,v,[d,d*1.16],litDust,range(0.24,0.59));
    }
  }
}

// Gravity with two inelastic impacts. The impact velocity determines the
// first hop. Rotation loses speed at both impacts and dies on the last roll.
function rock(start,p0,velocity,size,large) {
  const mesh=large ? chunks[floor(range(0,9))] : chunks[floor(range(9,18))];
  const s=[size,size*range(0.46,0.91),size*range(0.5,1.18)];
  const c=scale(pick([[1.04,1,0.96],[0.81,0.93,1]]),range(0.68,1.28));
  const initial=[delta(1.9),delta(2.7),delta(2.35)];
  const spin=times(3,()=>delta(large?6:11));
  const [vx,vy,vz]=velocity, g=12.8, floorY=0.31*s[1];
  const impact=Math.sqrt(vy*vy+2*g*max(0,p0[1]-floorY));
  const fall=max(0.06,(vy+impact)/g);
  const hop=impact*range(0.12,0.26)*2/g, last=hop*0.33;
  const end=start+fall+hop+last;
  const rest=sum(initial,scale(spin,fall+hop*0.49+last*0.18)).map(a=>Math.round(a/pi)*pi);
  const sample = t=>{
    const u=t-start, d=min(fall,u), b=min(hop,max(0,u-fall)), e=min(last,max(0,u-fall-hop));
    const path=d+0.57*b+0.24*e;
    const p=[p0[0]+vx*path,p0[1]+vy*d-g*d*d/2,p0[2]+vz*path];
    const r=sum(initial,scale(spin,d+b*0.49+e*0.18));
    if (u>=fall) {
      const settle=smooth(0,hop+last,b+e);
      for (const axis of [0,2]) {
        r[axis]=mix(r[axis],rest[axis],0.52*settle);
      }
      const bottom=min(...hulls[mesh].map(v=>rotate(v.map((n,i)=>n*s[i]),r)[1]));
      p[1]=mix(floorY,-bottom-size*0.059,settle)+0.5*g*(b*(hop-b)+e*(last-e));
    }
    return {p,s,r,c};
  };
  const stop=min(4,end);
  w.track(3,'mesh',start,stop,Math.ceil(17*(stop-start))+4,sample,{mesh});
  if (end<4) {
    const saved=sample(end);
    w.track(3,'mesh',end,4,1,()=>saved,{mesh});
    if (large) contact(end,saved.p,size*1.92,size*1.33,0.68);
  }
  if (large && start+fall<4) {
    const hit=sample(start+fall).p;
    cloud(start+fall,range(0.36,0.83),hit,[vx*0.068,0.11,vz*0.061],
      [size*3.71,size*2.1],sandDust,0.49);
  }
}

for (const plate of plates) {
  const {x,z,start,duration,peak,pose,outline,width,length,h,foot,size}=plate;
  for (let j=0; j<(foot?10:21); j++) {
    const large=j<(foot?3:7);
    const d=large ? range(0.19,0.43)*size : range(0.041,0.19);
    // Grit shoots out low before the slower flakes break from the lifted lip.
    if (j%3===1) {
      const side=delta(0.57);
      const p=[x+side*width,0.04,z+length*0.47];
      rock(start+range(0.04,0.4)*duration,p,[side*range(3.3,7.7),range(2.3,6.7),range(1.83,4.17)],d,large);
    } else {
      const a=floor(range(0.25,0.76)*outline.length);
      const edge=outline[a];
      const t=peak+range(-0.3,0.26)*duration, transform=pose(t);
      const local=[0.97*edge[0],edge[1]-range(0,0.22),edge[2]*0.94];
      const p=point(transform,local);
      p[1]=max(0.075,p[1]);
      const speed=(t<peak ? range(1.47,4.6):range(-0.63,1.2));
      const v=[edge[0]*range(0.4,1.61)+delta(1.61),speed,range(1,3.21)];
      rock(t,p,v,d,large);
      if (large) cloud(t,range(0.49,1.15),p,[v[0]*0.21,0.18,v[2]*0.24],[d*3.56,d*2.74],sandDust,0.39);
    }
  }
  // Fine debris travels in pockets along the wave front, overlapping the
  // edges of the large, independently spinning solids.
  for (let j=0; j<(foot?17:35); j++) {
    const raised=j%3!==0;
    const t=raised ? peak+range(-0.34,0.28)*duration : start+range(0.02,0.36);
    const edge=outline[floor(range(0.18,0.81)*outline.length)];
    const p=raised ? point(pose(t),edge) : [x+delta(width*0.5),0.044,z+0.42*length];
    p[1]=max(0.044,p[1]);
    const v=[delta(3.82),range(1.21,6.37)*(raised?0.76:1.21),range(0.38,4.6)];
    const life=min(4-t,(v[1]+Math.sqrt(v[1]**2+26*p[1]))/13);
    const frame=pick([11,12,13,14,14]);
    const diameter=range(0.62,1.54)*[1.27,0.91,0.45,0.22][frame-11];
    const c=pick([[0.15,0.108,0.086],[0.48,0.326,0.175],[0.097,0.072,0.063]]);
    const spin=delta(5), angle=delta(pi);
    w.track(4,'sprite',t,t+life,8,(sec,u)=>{
      const age=sec-t;
      const center=sum(p,scale(v,age));
      center[1]-=6.5*age*age;
      return {p:center,s:diameter*(0.41+0.69*u),c,frame,
        r:[0,0,angle+spin*age],a:smooth(0,0.085,u)*(1-smooth(0.79,1,u))};
    });
  }
}

// A buried seam vents behind the crest shortly before the rock stops moving.
// Most of the material is hidden below the lip until its ballistic apex.
for (const i of [2,3,4,5,6]) {
  const {x,z,width,length,h,peak,pose,outline}=plates[i];
  const side=i%2===0 ? -1:1;
  const t=peak-0.32;
  const edge=outline[side===-1?outline.length-3:2];
  const source=point(pose(t),edge);
  for (let j=0; j<(i===4?18:10); j++) {
    const p=sum(source,[delta(0.57),delta(0.22),delta(0.35)]);
    const velocity=[range(0.34,4.24)*side,range(5.32,7.89)+(i===4?0.66:0),range(-1.51,0.82)];
    const size=j<4 ? range(0.19,0.46):range(0.058,0.17);
    rock(t+range(0,0.07),p,velocity,size,j<4);
  }
  for (let j=0; j<8; j++) {
    const p=[x+delta(width*0.39),h*0.71+delta(0.23),z-length*0.48];
    const v=[side*range(0.25,2.32),range(1.13,3.03),range(-0.4,0.15)];
    const d=range(1.32,3.04);
    cloud(t+range(-0.07,0.3),range(1.21,2.36),p,v,[d,d*1.13],litDust,range(0.24,0.62));
  }
}
// Hairline cracks run ahead of the rupture. Pin their inner ends to the
// ground and widen the cut as the plates separate.
for (const {x,z,start,width,foot} of plates) {
  for (let i=0; i<4; i++) {
    const side=i%2===0 ? -1:1;
    const heading=side*range(0.27,1.29)+(i<2 || foot ? -pi/2:pi/2);
    const origin=[x+delta(width*0.38),0.021,z+delta(0.28)];
    const length=range(2.1,4.26), breadth=range(1.06,1.91);
    const begin=max(0,start-range(0.094,0.23)),end=start+0.12;
    const sample=u=>{
      const d=length*(0.03+0.97*(1-(1-u)**2));
      const p=sum(origin,[cos(heading)*d*0.5,0,-sin(heading)*d*0.5]);
      return {p,s:[d,breadth*(0.28+0.72*u),1],r:[-pi/2,heading,0],
        c:[0.15,0.121,0.091],frame:10,a:0.61*smooth(0,0.28,u)};
    };
    w.track(7,'plane',begin,end,4,(_,u)=>sample(u));
    w.track(7,'plane',end,4,1,()=>sample(1));
  }
}
w.save();
