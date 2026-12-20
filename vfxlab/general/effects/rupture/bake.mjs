// A moving fault and staggered secondary fractures in a brittle cap rock.
import { World } from '../../tools/world.mjs';
import { filteredPng as png, rng, smooth, fbm, noise, clamp } from '../../tools/texture.mjs';

const world=new World(import.meta.url,{
  title:'Ground Rupture',
  description:'The ground splits in a branching fault. Stone edges tilt up, loose chips scatter and the glow recedes into the torn seams.',
  channels:'R weathered slate / G lamination / B fresh fractures / A mineral inclusions',
  accent:[0.87,0.66,0.43],atlas:[4,2],
  layers:['Main fault','Branches','Raised plates','Stone chips','Vented dust','Hot slivers','Ground light'],
  curve:[[0,1],[4,1]],
});
const file=name=>new URL(name,import.meta.url);
const random=rng(0x11eae9);
const mix=(a,b,u)=>a+(b-a)*u;
const range=(a,b)=>mix(a,b,random());
const pick=n=>Math.floor(random()*n);
const {cos,sin,hypot,exp,PI}=Math;
const by=(v,s)=>v.map(x=>x*s);
const add=(v,d,s=1)=>v.map((x,i)=>x+d[i]*s);

// Sheared mineral layers, compressed weathering bands and open fissures.
// Integer coordinate transforms let the complete map repeat across a slab.
png(file('surface.png'),512,512,(u,v)=>{
  const curl=fbm(u,v,6,6,314)-0.5;
  const grain=fbm(u,v,31,5,624);
  const grit=noise(u,v,311,185);
  const x=u+0.1*curl, y=3*v-u+0.21*curl;
  const vein=fbm(x,y,8,5,264);
  const streak=fbm(x,y,34,3,145);
  const stratum=0.5+0.5*cos(2*PI*(4*y+1.25*vein+0.12*streak));
  const flake=fbm(2*u+v+0.16*curl,v,8,6,473);
  const crack=smooth(0.054,0.006,Math.abs(flake-0.51))*smooth(0.25,0.56,grain);
  const chip=smooth(0.047,0.005,Math.abs(vein-0.435))*smooth(0.26,0.48,flake);
  const shine=smooth(0.48,0.71,grain)*smooth(0.51,0.88,grit);
  const weather=0.44*grain+0.23*grit+0.18*streak+0.15*stratum;
  return [weather+0.33*(flake-0.45),stratum*0.35+0.65*vein,
    clamp(crack*0.86+chip*0.75),0.16+0.67*shine+0.25*grit];
});

// Dust is brightest at the edges of the curls where hot air catches the sun.
const flecks=Array.from({length:27},()=>{
  const a=random()*2*PI,r=range(0.06,0.78);
  return [r*cos(a),r*sin(a),range(0.017,0.079),range(-1.45,1.45),range(0.36,1)];
});
png(file('sprite.png'),1024,512,(u,v,i,j)=>{
  const frame=Math.floor(u*4)+4*Math.floor(v*2);
  const x=(i%256+0.5)/128-1, y=(j%256+0.5)/128-1;
  const r=hypot(x,y),fade=smooth(0.982,0.84,r);
  if (frame<3) {
    const seed=121+frame*123;
    const a=x*0.44+0.12*(fbm(x*0.41,y*0.41,6,4,seed)-0.5);
    const b=y*0.43+0.13*(fbm(x*0.4,y*0.4,6,4,seed+12)-0.5);
    const density=fbm(a,b,6,6,seed+30);
    const erosion=fbm(a,b,23,4,seed+42);
    const cloud=0.62-r+(density-0.5)*0.89+(erosion-0.5)*0.39;
    const penumbra=fbm(a-0.026,b-0.02,6,6,seed+30);
    const lit=0.47+0.61*erosion+0.83*(density-penumbra)-0.33*cloud-0.24*y;
    return [lit,lit,lit,fade*smooth(-0.18,0.52,cloud)*(0.38+0.91*density)];
  }
  if (frame===3) {
    let alpha=0,value=0;
    for (const [dx,dy,size,a,c] of flecks) {
      const p=((x-dx)*cos(a)+(y-dy)*sin(a))/size;
      const q=((y-dy)*cos(a)-(x-dx)*sin(a))/size;
      const d=Math.max(p+0.46*q,-p+0.51*q,q*1.87-0.41*p,-2.1*q-0.29*p);
      if (d<1.23) {
        alpha=Math.max(alpha,smooth(1.22,0.86,d));
        value=c*(0.7+0.42*smooth(0.14,0.28,p-q));
      }
    }
    return [value,value,value,alpha*fade];
  }
  if (frame===4) {
    const d=hypot(x*1.64,y*0.62);
    return [1,0.92,0.75,fade*(exp(-15*d*d)+0.28*exp(-8*r*r))];
  }
  if (frame===5) return [1,1,1,fade*exp(-5.9*r*r)];
  if (frame===6) {
    const grain=fbm(x*0.39,y*0.39,15,5,99);
    const lobe=fbm(x*0.48,y*0.48,6,5,585);
    const d=r+0.24*(lobe-0.53)+0.14*(grain-0.51);
    return [1,1,1,fade*smooth(0.94,0.19,d)*(0.63+0.62*grain)];
  }
  const turbulence=fbm(x*0.52,y*0.059,16,4,121);
  const stripes=fbm(x*0.71,y*0.19,41,3,301);
  const grit=noise(x,y,63,15);
  const p=0.71-Math.abs(x)+0.34*(turbulence-0.5);
  const shade=0.14+0.54*turbulence+0.45*stripes;
  return [shade,shade,shade,fade*smooth(0.05,0.69,p)*smooth(0.19,0.81,grit)];
});

// Each path key carries x, z, arrival time and half-width. The succession of
// pauses and jumps follows changes in direction, with independent side faults.
const spine=[
  [-6.8,-3.28,0.04,0.021],[-5.46,-3.64,0.22,0.18],[-4.12,-2.23,0.39,0.24],
  [-2.94,-2.59,0.58,0.25],[-2.01,-1.18,0.82,0.39],[-1.15,-1.39,0.92,0.27],
  [-0.53,-0.44,1.09,0.48],[0.72,-0.2,1.23,0.35],[1.08,0.98,1.49,0.47],
  [2.03,1.03,1.59,0.34],[2.71,2.05,1.81,0.41],[3.81,2.17,1.96,0.33],
  [4.39,3.13,2.18,0.22],[5.52,3.51,2.33,0.021],
];
const paths=[spine];
function fork(root,delay,size,duration,points) {
  const [x,z,start]=root;
  const path=[[x,z,start+delay,size]];
  let length=0;
  for (const [px,pz] of points) {
    const last=path.at(-1);
    length+=hypot(px-last[0],pz-last[1]);
    path.push([px,pz,length]);
  }
  for (let i=1;i<path.length;i++) {
    const u=path[i][2]/length;
    path[i][2]=start+delay+duration*u;
    path[i][3]=i===points.length?0.008:size*range(0.64,1.15)*(1-0.56*u);
  }
  paths.push(path);
  return path;
}
const north=fork(spine[2],0.05,0.132,0.61,[[-3.87,-3.67],[-3.28,-4.05],[-3.52,-5.22],[-2.91,-6.35]]);
const west=fork(spine[3],0.13,0.186,0.8,[[-3.44,-1.15],[-4.72,-0.8],[-5.08,0.39],[-6.43,0.68],[-7.12,1.34]]);
const ridge=fork(spine[5],0.04,0.248,0.98,[[-0.64,-2.53],[0.58,-2.85],[0.4,-3.58],[2.11,-4.83],[2.45,-5.96]]);
const south=fork(spine[6],0.02,0.231,1.09,[[-1.64,0.43],[-1.83,1.54],[-3.14,1.76],[-3.53,2.83],[-4.51,3.53]]);
const east=fork(spine[7],0.07,0.225,1.23,[[1.57,-1.14],[2.64,-1.11],[3.28,-2.04],[4.74,-2.29],[5.71,-3.22],[7.07,-3.47]]);
const near=fork(spine[8],0.26,0.203,1.02,[[0.37,1.85],[0.61,2.73],[-0.42,3.36],[-0.97,4.16]]);
fork(spine[10],0.07,0.162,0.88,[[3.18,0.89],[4.36,0.46],[4.97,-0.45],[6.58,-0.35]]);
fork(spine[11],0.13,0.112,0.64,[[3.22,2.98],[3.72,3.68],[3.28,4.37]]);
fork(north[1],0.31,0.059,0.44,[[-4.18,-4.81],[-4.98,-5.39]]);
fork(west[2],0.08,0.087,0.39,[[-5.81,-1.37],[-6.82,-1.08]]);
fork(ridge[2],0.21,0.116,0.47,[[1.33,-2.48],[2.52,-2.99],[2.97,-3.81]]);
fork(south[1],0.08,0.116,0.64,[[-2.8,0.17],[-4.07,0.84],[-4.44,1.8]]);
fork(south[2],0.36,0.089,0.52,[[-1.34,2.24],[-1.76,3.23],[-1.49,3.91]]);
fork(east[2],0.24,0.076,0.56,[[3.47,-0.46],[4.52,-0.97],[5.53,-0.8]]);
fork(east[4],0.11,0.113,0.55,[[4.63,-3.53],[5.14,-4.22],[5.03,-5.19]]);
fork(near[2],0.19,0.083,0.59,[[1.43,2.74],[1.87,3.53],[2.66,3.91]]);

world.camera(t=>{
  const pan=smooth(0,2.68,t), pull=smooth(0,3.23,t);
  const x=-3.45+3.74*pan,z=-2.1+2.18*pan;
  const shake=0.047*sin(41*t)*smooth(0,0.23,t)*smooth(2.88,2.06,t);
  return {
    eye:[x+1.73-2.27*pull,6.58+4.43*pull,4.59+z+2.62*pull],
    aim:[x,0.17+shake,z],fov:41.7+1.5*pull,roll:0.019*sin(t*1.84)+shake*0.09,
  };
});
function track(layer,type,start,life,intervals,sample,opts) {
  if (start<4) world.track(layer,type,start,Math.min(4,start+life),intervals,
    t=>sample(t-start,(t-start)/life),opts);
}
function jagged(path,main) {
  const points=[path[0]];
  for (let i=1;i<path.length;++i) {
    const a=path[i-1],b=path[i],dx=b[0]-a[0],dz=b[1]-a[1],l=hypot(dx,dz);
    const count=Math.max(2,Math.ceil(l/(main?0.204:0.259)));
    for (let j=1;j<count;++j) {
      const k=(j+range(-0.21,0.21))/count;
      const [x,z,t,width]=a.map((v,index)=>mix(v,b[index],k));
      const shift=range(-0.094,0.094)*(main?1.38:1);
      points.push([x-dz*shift/l,z+dx*shift/l,t,width*range(0.74,1.25)]);
    }
    points.push(b);
  }
  return points.map(([x,z,time,w],i)=>{
    const a=points[Math.max(0,i-1)],b=points[Math.min(points.length-1,i+1)];
    const dx=b[0]-a[0],dz=b[1]-a[1],len=hypot(dx,dz);
    return {x,z,time,w,n:[-dz/len,0,dx/len],yaw:-Math.atan2(dz,dx)};
  });
}

// One continuous mesh per branch. U is arrival time, V is signed position
// across the fault. The shader raises each cross section as the front passes.
function fault(path,index) {
  const vertices=[],faces=[],uv=[];
  const main=index===0, stations=jagged(path,main);
  const floor=0.015+index*0.00051;
  const throats=paths.slice(index+1).filter(q=>path.some(p=>p[0]===q[0][0]&&p[1]===q[0][1]));
  const bands=[-2.83,-1.72,-1.18,-0.98,-0.79,0,0.79,0.98,1.18,1.72,2.83];
  for (const [i,{x,z,time,w,n}] of stations.entries()) {
    // Lower the rise where a fork tunnels out of the parent lip. The seam
    // itself stays continuous and the wall never detaches from the ground.
    const throat=throats.some(p=>hypot(p[0][0]-x,p[0][1]-z)<0.52);
    const lift=(throat?0.13:1)*(main?0.77:0.54);
    const h=[range(0.12,0.89)*lift*w,range(0.11,0.81)*lift*w];
    const width=[w*range(0.74,1.28),w*range(0.76,1.28)];
    for (const [j,k] of bands.entries()) {
      const side=k<0?0:1, band=Math.abs(j-5);
      const height=[0,0.002,0.6*h[side],h[side],0.36*h[side],-0.051][band];
      const dist=k*width[side]*(band>2?range(0.88,1.09):1);
      const vertex=add([x,floor+height,z],n,dist);
      // Cut a channel through the shoulder where a daughter fault emerges.
      for (const [a,b] of throats) {
        const dx=b[0]-a[0],dz=b[1]-a[1];
        const along=clamp(((vertex[0]-a[0])*dx+(vertex[2]-a[1])*dz)/(dx*dx+dz*dz));
        const cross=hypot(vertex[0]-a[0]-along*dx,vertex[2]-a[1]-along*dz);
        if (cross<a[3]*1.29+0.065&&band>1) vertex[1]=Math.min(vertex[1],floor-0.006);
      }
      vertices.push(vertex);
      uv.push([time,k]);
      if (i>0&&j>0) {
        const d=vertices.length-1,c=d-1,a=c-bands.length,b=a+1;
        if (random()<0.5) faces.push([a,b,c],[b,d,c]);
        else faces.push([a,b,d],[a,d,c]);
      }
    }
  }
  const mesh=world.mesh(vertices,faces,uv);
  const heat=main?1:range(0.46,0.89);
  world.track(main?0:1,'mesh',path[0][2],4,1,()=>({
    c:[0.157,0.139,0.127],fx:[1,heat,index*0.271,0],
  }),{mesh});
  return stations;
}
const routes=paths.map(fault);

// Short splinter cracks originate at the lips and taper into unbroken soil.
// Group them into one mesh. A separate seed keeps the larger fractures fixed.
function splinters() {
  const r=rng(4192),vertices=[],faces=[],uv=[];
  for (const [index,route] of routes.entries()) {
    for (const {x,z,time,w,n} of route) {
      if (w<0.032||r()>(index===0?0.28:0.14)) continue;
      const side=r()<0.5?1:-1,heading=Math.atan2(n[2]*side,n[0]*side)+1.91*(r()-0.5);
      const width=0.019+0.037*r(),len=0.31+0.76*r()+0.8*w;
      let px=x, pz=z;
      const count=3+Math.floor(4*r());
      for (let j=0;j<=count;j++) {
        const k=j/count,angle=heading+(r()-0.5)*1.54;
        if (j>0) { px+=cos(angle)*len/count; pz+=sin(angle)*len/count; }
        const span=width*(1-0.976*k)*(0.64+0.89*r());
        const h=0.013+index*0.00048;
        const ix=vertices.length;
        for (const sign of [-1,1]) {
          vertices.push([px-sign*sin(angle)*span,h,pz+sign*cos(angle)*span]);
          uv.push([time+k*0.19,sign]);
        }
        if (j>0) faces.push([ix-2,ix-1,ix],[ix-1,ix+1,ix]);
      }
    }
  }
  const mesh=world.mesh(vertices,faces,uv);
  world.track(1,'mesh',0,4,1,()=>({fx:[2,0,0,0]}),{mesh});
}
splinters();

// A hard outer face, uneven top and a shear plane angled into the crevice.
// The smaller, flatter fragments share the same rock grain as the cap.
function plate(n,tall) {
  const vertices=[],faces=[];
  for (let i=0;i<n;i++) {
    const a=2*PI*(i+range(-0.18,0.18))/n;
    const x=cos(a)*range(0.46,0.68),z=sin(a)*range(0.43,0.69);
    const y=tall?(0.47-0.88*z+range(-0.11,0.14)):range(0.16,0.43);
    vertices.push([0.88*x,range(-0.38,-0.18),0.9*z],[x,y,z]);
  }
  const cap=vertices.length;
  vertices.push([0,0.59,0],[0,-0.43,0]);
  for (let i=0;i<n;i++) {
    const k=2*i,j=2*((i+1)%n);
    faces.push([k,k+1,j],[j,k+1,j+1],[cap,j+1,k+1],[cap+1,k,j]);
  }
  return world.mesh(vertices,faces);
}
const plates=Array.from({length:10},(_,i)=>plate(5+pick(3),i<5));
const stone=[0.175,0.159,0.147],dust=[0.54,0.362,0.214],gold=[3.13,1.14,0.158];
const flat=[-PI/2,0,0];
function raise({x,z,time,w,n,yaw},side) {
  const start=time+range(0.012,0.089);
  const pos=add([x,0,z],n,w*side*range(1.74,2.59));
  const size=range(0.79,1.36)*w+0.107;
  const scale=[range(0.91,1.59)*size,range(0.27,0.79)*size,size*range(0.77,1.05)];
  const rot=yaw+(side<0?PI:0)+range(-0.53,0.53);
  const tilt=range(-0.16,0.21), color=by(stone,range(0.48,1.18));
  const mesh=plates[pick(5)], hue=range(0.38,1);
  const pose=d=>{
    const k=smooth(0,0.18,d),pulse=sin(16*d)*exp(-4.9*d);
    const p=add(pos,n,side*w*(0.13*k+0.14*pulse));
    p[1]=scale[1]*(-1.11*(1-k)-0.085+0.16*pulse);
    return {p,r:[0.022+0.21*pulse,rot,tilt*0.43],s:scale,c:color,
      fx:[0,hue*exp(-3.5*d),0,0]};
  };
  track(2,'mesh',start,1.36,18,pose,{mesh});
  track(2,'mesh',start+1.36,4-start-1.36,1,()=>pose(1.36),{mesh});
  const footprint=add(pos,n,side*w*0.28);
  footprint[1]=0.012;
  track(2,'plane',start,4-start,9,(d,u)=>({
    p:footprint,r:flat,s:2.26*size,c:[0.005,0.004,0.004],frame:6,a:0.76*smooth(0,0.2,d),
  }));
}

function eject({x,z,time,w,n},side,solid) {
  const start=time+range(0.012,0.149);
  const p=add([x,0.044,z],n,w*side*range(0.48,0.97));
  const speed=range(0.72,2.42), rise=range(1.09,3.01)+w*2.21;
  const drift=add([range(-0.83,0.83),0,range(-0.83,0.83)],n,speed*side);
  const flight=2*rise/9.81;
  const spin=[range(-11,11),range(-9,9),range(-12,12)];
  const tint=by(stone,range(0.43,1.21));
  const size=solid?range(0.032,0.127)+w*0.128:range(0.26,0.57);
  function flightPath(d) {
    const v=Math.min(0.22*flight, Math.max(0,d-flight));
    const h=(d<=flight?d*(flight-d):v*(0.22*flight-v))*4.905;
    const run=Math.min(d,flight)+0.27*v;
    const pos=add(p,drift,run);
    pos[1]=0.22*size+h;
    return {p:pos,r:by(spin,run),s:[size,0.87*size,1.11*size],c:tint,
      fx:[0,0.17*exp(-6*d),0,0]};
  }
  if (solid) {
    const mesh=plates[5+pick(5)];
    track(3,'mesh',start,flight,10,flightPath,{mesh});
    track(3,'mesh',start+flight,0.22*flight,4,d=>flightPath(flight+d),{mesh});
    const landed=start+1.22*flight;
    track(3,'mesh',landed,4-landed,1,()=>flightPath(1.22*flight),{mesh});
  } else {
    track(3,'sprite',start,flight,10,(d,u)=>({
      ...flightPath(d),frame:3,a:smooth(0,0.09,u)*smooth(1,0.64,u),
    }));
  }
}

function vent({x,z,time,w,n},side) {
  const start=time+range(0.01,0.13);
  const p=add([x,range(0.086,0.19),z],n,w*side*range(0.35,1.82));
  const spin=range(-1.1,1.1),phase=range(-1.4,1.4),frame=pick(3);
  const drift=add([range(0.24,0.98),range(0.44,2.87),range(-0.52,0.52)],n,range(0.7,2.9)*side);
  const c=by(dust,range(0.36,0.85));
  const size=range(0.71,1.38)+w*1.89, opacity=range(0.31,0.54);
  const drag=range(1.43,3.24);
  track(4,'sprite',start,range(1.11,2.39),12,(d,u)=>{
    const s=size*(0.12+Math.sqrt(u));
    const pos=add(p,drift,(1-exp(-drag*d))/drag);
    pos[0]+=0.32*d;
    return {p:pos,r:[0,0,phase+spin*u],s:[1.19*s,s,1],
      c:add(c,gold,0.077*exp(-5.12*d)),frame,
      a:opacity*smooth(0,0.14,u)*smooth(1,0.22,u)};
  });
  if (w>0.22) {
    track(4,'sprite',start,0.51,8,(d,u)=>({
      p:add(p,drift,d*0.45),s:[size*0.44,size*(0.52+u),1],frame:7,c,
      r:[0,0,-0.34*drift[0]],a:0.73*smooth(0,0.13,u)*smooth(1,0.19,u),
    }));
  }
}

function sparks({x,z,time,w,n}) {
  const start=time+range(0.008,0.095);
  const p=add([x,w*0.48+0.045,z],n,w*range(-0.63,0.63));
  const speed=range(1.17,4.17);
  const velocity=[range(-1.09,1.19),speed,range(-1.3,1.3)];
  const size=range(0.076,0.15),c=by(gold,range(0.63,1.64));
  track(5,'sprite',start,range(0.33,0.89),8,(d,u)=>{
    const pos=add(p,velocity,d);
    pos[1]-=2.78*d*d;
    return {p:pos,s:[size,size*1.59,1],r:[0,0,-velocity[0]*0.48],frame:4,c,
      a:smooth(0,0.13,u)*smooth(1,0.26,u)};
  },{add:true});
}

for (const [index,route] of routes.entries()) {
  const main=index===0;
  for (const [i,station] of route.entries()) {
    const {x,z,time,w}=station;
    if (w<0.047) continue;
    const side=random()<0.5?-1:1;
    if (main||random()<0.34) {
      if (main?i%2===0:w>0.105) raise(station,side);
      if (main&&i%3===0) raise(station,-side);
      eject(station,side,true);
      if (main) eject(station,-side,true);
      eject(station,-side,false);
      if (main||random()<0.52) vent(station,side);
      if (main&&i%3===1) vent(station,-side);
      sparks(station);
      if (main) sparks(station);
    }
    if (i%2===0) {
      const size=range(0.57,1.16)+w*2.81;
      track(5,'sprite',time,range(0.39,1.16),8,(d,u)=>({
        p:[x,0.125+w*0.37,z],s:size*(1+0.27*u),c:gold,frame:5,
        a:(main?0.107:0.055)*smooth(0,0.12,u)*smooth(1,0.13,u)**2,
      }),{add:true});
    }
  }
}

// Follow the individual advances. Branch lights cool independently when the
// tear stops. Only the strongest fractures project onto the surrounding soil.
for (const index of [0,2,3,4,5,6,7]) {
  const route=routes[index],main=index===0;
  const start=route[0].time, stop=route.at(-1).time;
  const duration=stop-start+0.41;
  track(6,'light',start,duration,Math.ceil(duration*30),(d,u)=>{
    const t=start+d;
    const i=route.findIndex(({time})=>time>=t);
    const b=route[i<0?route.length-1:i],a=i<=0?b:route[i-1];
    const k=i<=0?1:clamp((t-a.time)/(b.time-a.time));
    return {p:[mix(a.x,b.x,k),0.26,mix(a.z,b.z,k)],s:main?2.36:1.53,
      c:by(gold,main?0.63:0.32),a:smooth(0,0.11,d)*smooth(duration,duration-0.49,d)};
  });
}
world.save();
