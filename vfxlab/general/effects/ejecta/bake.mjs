// An oblique strike throws the most material downrange. Distances in metres.
import { World } from '../../tools/world.mjs';
import { filteredPng as png, rng, smooth, fbm, noise, clamp } from '../../tools/texture.mjs';

const w = new World(import.meta.url, {
  title: 'Impact Ejecta',
  description: 'A glancing impact throws a fan of earth and tumbling boulders downrange. Fine dust hangs above the scar as the stones bounce and settle.',
  channels: 'R ironstone / G directional relief / B mineral grains / A fractured seams',
  accent: [0.89, 0.64, 0.41],
  atlas: [4, 4],
  layers: ['Impact', 'Crater lip', 'Boulders', 'Soil jets', 'Flying grit', 'Dust cloud', 'Aftershocks'],
  curve: [[0, 1], [4, 1]],
});
const out = name => new URL(name, import.meta.url);
const tau = 2 * Math.PI, cos = Math.cos, sin = Math.sin;
const mix = (a,b,k) => a + (b-a)*k;
const times = (v,k) => v.map(x => x*k);
const offset = (p,d,k=1) => p.map((x,i) => x+k*d[i]);
const random = rng(617052);
const range = (a,b) => mix(a,b,random());
const pick = n => Math.floor(random()*n);

// Tileable conglomerate with two scales of chipped edges. Lift the sunward
// edge of each inclusion and darken the opposite edge, even on tiny chips.
function breccia(u,v,n,seed) {
  const x=u*n, y=v*n;
  let d=9, second=9, tint=0, slope=0;
  for (let i=Math.floor(x)-1; i<=Math.floor(x)+1; ++i) {
    for (let j=Math.floor(y)-1; j<=Math.floor(y)+1; ++j) {
      const h = rng(((i+n)%n)*197+(j+n)%n+seed);
      const a=x-i-0.08-0.84*h(), b=y-j-0.08-0.84*h();
      const m=a*a+b*b;
      if (m<d) {
        second=d;
        d=m;
        tint=h();
        slope=0.73*a+0.66*b;
      } else second=Math.min(second,m);
    }
  }
  return { tint, slope, edge:Math.sqrt(second)-Math.sqrt(d) };
}

png(out('surface.png'),512,512,(u,v)=>{
  const grit=noise(u,v,367,143);
  const grain=fbm(u,v,46,4,117);
  const warp=fbm(u,v,8,6,371)-0.5;
  const xy=fbm(u,v,8,6,381)-0.5;
  const main=breccia(u+0.124*warp,v+0.085*xy,6,190);
  const chip=breccia(u+0.029*xy,v+0.027*warp,30,217);
  const strata=fbm(u+warp*0.12, 3*v-u+0.32*xy,9,5,22);
  const crack=smooth(0.105,0.012,main.edge) * smooth(0.22,0.55,grain);
  const vein=smooth(0.065,0.009,chip.edge)*smooth(0.44,0.69,strata);
  const ridge=smooth(0,0.08,main.edge)*smooth(0.22,0.09,main.edge);
  const base=0.27+0.25*main.tint+0.19*chip.tint+0.47*(grain-0.5)+0.25*(strata-0.5);
  return [base-0.21*crack-0.1*vein,
    0.5+0.47*chip.slope+ridge*0.54*main.slope+0.33*(grit-0.5),
    0.25*grain+0.34*strata+0.41*grit,clamp(crack+vein*0.8)];
});

// Dense lobes at the centre and torn curls at the edge of each billow.
// Sample the same displaced profile toward the light to bake self-shadowing.
function billow(x,y,i) {
  const j=185+i*23, a=x*0.41, b=y*0.41;
  const u=a+0.12*(fbm(a,b,5,4,j)-0.5);
  const v=b+0.14*(fbm(a,b,5,4,j+3)-0.5);
  const n=fbm(u,v,6,6,j+7), fine=fbm(u,v,19,4,j+16);
  const shape=0.69-Math.hypot(x,y)+0.93*(n-0.5)+0.32*(fine-0.5);
  const lit=fbm(u-0.034,v-0.042,6,5,j+7);
  const rim=0.51+0.78*(n-lit)+0.32*fine-0.19*x-0.2*y-0.4*shape;
  const d=smooth(-0.16,0.47,shape)*(0.66+0.45*fine);
  return [rim,rim*0.94+0.022,rim*0.84+0.055,d];
}

const groups=[29,11,2].map((count,i)=>Array.from({length:count},(_,j)=>{
  const theta=random()*tau, radius=j===0?0:range(0.12,0.82);
  const a=random()*tau;
  const size=j===0?[0.077,0.19,0.71][i]:range(0.013,[0.061,0.114,0.07][i]);
  return [radius*cos(theta),radius*sin(theta),cos(a),sin(a),size,range(0.48,0.96)];
}));

function brush(i,x,y) {
  const r=Math.hypot(x,y);
  if (i<4) return billow(x,y,i);
  if (i<8) {
    // All jets run along +U. The coarse tendrils split at the trailing end.
    const s=78*i, u=(x+1)*0.5;
    const curl=fbm(u*0.33,y*0.3,5,4,s)-0.5;
    const v=y+curl*0.27+0.055*sin(5*u+i);
    const filaments=fbm(u*0.09,v*0.74,18,4,s+12);
    const volume=fbm(u*0.4,v*0.71,10,5,s+13);
    const dust=noise(u*0.9,y,99,s+55);
    const profile=0.55-Math.abs(v)+0.44*(filaments-0.55)+0.34*(volume-0.5);
    const a=smooth(-0.13,0.49,profile)*smooth(0,0.135,u)*smooth(1,0.78,u);
    const pigment=0.21+0.49*volume+0.19*filaments+0.24*dust-0.27*v;
    return [pigment,pigment,pigment,a*(0.29+0.54*filaments+0.24*dust)];
  }
  if (i<11) {
    let density=0, value=0;
    for (const [dx,dy,c,s,size,shade] of groups[i-8]) {
      const a=((x-dx)*c+(y-dy)*s)/size;
      const b=((y-dy)*c-(x-dx)*s)/size;
      const d=Math.max(1.02*a-0.38*b, -0.91*a-0.29*b, 1.7*b-0.35*a,-1.38*b+0.01*a,1.21*(a+b));
      if (d>1.4) continue;
      density=Math.max(density,smooth(1.17,0.81,d));
      value=shade*(0.45+0.48*smooth(0.16,0.27,-0.38*a-b)+0.22*d);
    }
    return [value,value,value,density];
  }
  if (i===11) {
    const d=Math.hypot(0.63*x,1.79*y);
    return [1,0.87+0.13*smooth(0.17,0,d),0.61,Math.exp(-9*d*d)+0.13*Math.exp(-6*r*r)];
  }
  if (i===12) return [1,1,1,smooth(1,0,r)**1.35];
  if (i===13) {
    const soil=fbm(x,y,21,4,414);
    const curl=fbm(x*0.37,y*0.43,10,5,950);
    const azimuth=Math.atan2(y,x)/tau;
    const rays=fbm(azimuth,r*0.031,60,3,303);
    const p=Math.hypot(1.08*x,(y-0.073*x)/(0.89+0.28*x))
      +(curl-0.5)*0.21+(soil-0.5)*0.24+(rays-0.5)*r*0.71;
    const rip=smooth(0.06,0,Math.abs(p-0.47))*smooth(0.39,0.68,curl);
    const m=0.09+0.56*soil+0.23*curl+0.39*rip;
    const scoured=0.89-0.41*smooth(0.26,0.81,p)+0.74*(soil-0.5)+0.29*(rays-0.5);
    return [m,m,m,smooth(0.99,0.45,p)*scoured];
  }
  if (i===14) return [1,1,1,Math.exp(-7*r*r)];
  const n=fbm(x*0.43,y*0.43,7,4,382);
  const rim=r+0.16*(n-0.5)-0.76;
  return [1,1,1,smooth(-0.29,0,rim)*smooth(0.056,0.0,rim)*smooth(0.14,0.68,n)];
}

png(out('sprite.png'),1024,1024,(u,v,a,b)=>{
  const x=((a%256)+0.5)/128-1, y=((b%256)+0.5)/128-1;
  const i=Math.floor(u*4)+Math.floor(v*4)*4;
  const rgba=brush(i,x,y);
  rgba[3]*=smooth(0.98,0.865,(i>=4&&i<8)?Math.max(Math.abs(x),Math.abs(y)):Math.hypot(x,y));
  return rgba;
});

// Irregular convex shells. Retain triangles whose supporting plane has no
// sample on its outside. Independent jitter prevents coplanar duplicate faces.
const hulls=[];
function stone(sides) {
  const v=[], faces=[];
  for (const level of [-1,0,1]) {
    const angle=range(0,1);
    for (let i=0;i<sides;++i) {
      const a=(i+angle+range(-0.17,0.17))*tau/sides;
      const d=level===0?range(0.44,0.62):range(0.23,0.46);
      v.push([d*cos(a),0.39*level+range(-0.102,0.102),d*sin(a)]);
    }
  }
  for (let i=0;i<v.length-2;++i) for (let j=i+1;j<v.length-1;++j)
    for (let k=j+1;k<v.length;++k) {
      const [a,b,c]=offset(v[j],v[i],-1),[d,e,f]=offset(v[k],v[i],-1);
      const x=b*f-c*e,y=c*d-a*f,z=a*e-b*d;
      const dist=p=>x*(p[0]-v[i][0])+y*(p[1]-v[i][1])+z*(p[2]-v[i][2]);
      if (v.every(p=>dist(p)<=1e-9)) faces.push([i,j,k]);
      if (v.every(p=>dist(p)>=-1e-9)) faces.push([i,k,j]);
    }
  hulls.push({v,faces});
  return w.mesh(v,faces);
}
const stones=Array.from({length:12},(_,i)=>stone(i<6?7:4));

// Find a resting face that can support the centre of mass. The short final
// hop rotates onto it. Retain the nearest Euler branch for linear playback.
const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2];
const cross=([x,y,z],[a,b,c])=>[y*c-z*b,z*a-x*c,x*b-y*a];
const unit=v=>times(v,1/Math.hypot(...v));
function rotate([x,y,z],[a,b,c]) {
  const h=y*cos(a)-z*sin(a),l=y*sin(a)+z*cos(a);
  const k=x*cos(b)+l*sin(b);
  return [k*cos(c)-h*sin(c),k*sin(c)+h*cos(c),l*cos(b)-x*sin(b)];
}
function settling(mesh,axes,initial) {
  const hull=hulls[mesh];
  const points=hull.v.map(p=>p.map((x,i)=>x*axes[i]));
  const down=[0,-1,0];
  let normal=down,best=-1;
  for (const tri of hull.faces) {
    const [a,b,c]=tri.map(i=>points[i]);
    const n=unit(cross(offset(b,a,-1),offset(c,a,-1)));
    if (dot(cross(a,b),n)<0||dot(cross(b,c),n)<0||dot(cross(c,a),n)<0) continue;
    const world=rotate(n,initial),score=dot(world,down);
    if (score>best) { best=score;normal=world; }
  }
  const axis=cross(normal,down);
  const orient=vector=>{
    const p=rotate(vector,initial);
    const q=cross(axis,p);
    return offset(offset(p,q),cross(axis,q),1/(1+dot(normal,down)));
  };
  const x=orient([1,0,0]),y=orient([0,1,0]),z=orient([0,0,1]);
  const a=Math.atan2(y[2],z[2]),b=Math.asin(Math.min(1,Math.max(-1,-x[2]))),c=Math.atan2(x[1],x[0]);
  const near=angles=>angles.map((angle,i)=>angle+tau*Math.round((initial[i]-angle)/tau));
  const options=[near([a,b,c]),near([a+Math.PI,Math.PI-b,c+Math.PI])];
  const cost=r=>Math.hypot(...offset(r,initial,-1));
  return {
    rotation:cost(options[0])<cost(options[1])?options[0]:options[1],
    height:r=>Math.max(...points.map(p=>-rotate(p,r)[1])),
  };
}

const impact=0.76, centre=[-2.05,0,-0.25], g=9.81;
const up=[0,1,0], flat=[-Math.PI/2,0,0];
const basalt=[0.176,0.137,0.113], ochre=[0.465,0.268,0.143], umber=[0.105,0.068,0.047];
const orbit=t=>{
  const shake=smooth(impact-0.03,impact+0.05,t)*Math.exp(-6.8*Math.max(0,t-impact));
  const lift=smooth(impact-0.12,1.62,t)-0.76*smooth(2.14,3.48,t);
  const follow=smooth(0.22,2.45,t),settle=smooth(2.46,3.95,t);
  return {
    eye:[2.5-1.42*t,2.31-0.55*lift+0.19*t+1.42*settle,12.1+1.27*lift-0.36*t],
    aim:[-2.47+3.38*follow-0.64*settle,1.23+1.12*lift+0.19*shake*sin(t*53)-0.82*settle,-0.11],
    fov:35+3.9*lift+1.5*shake,roll:-0.035*lift+0.027*shake*cos(t*36),
  };
};
w.camera(orbit);
function motion(layer,type,start,duration,steps,sample,options) {
  if (start<4) w.track(layer,type,start,Math.min(4,start+duration),steps,
    t=>sample(t-start,(t-start)/duration,t),options);
}
function shadow(layer,start,life,pos,size,opacity) {
  motion(layer,'plane',start,life,15,(d,u)=>{
    const [x,y,z]=pos(d);
    return {p:[x+0.25*y,0.016,z+0.15*y],r:flat,frame:12,s:size*(2.4+y),
      c:[0.003,0.003,0.006],a:opacity/(1+2.6*y)};
  });
}
function smoke(layer,start,life,pos,velocity,size,aspect,color,opacity,drag=1.65) {
  const frame=pick(4), phase=range(-1,1), spin=range(-1.2,1.2);
  const rise=range(0.1,0.52), wind=range(0.15,0.55);
  motion(layer,'sprite',start,life,13,(d,u)=>{
    const p=offset(pos,velocity,(1-Math.exp(-drag*d))/drag);
    p[0]+=wind*d;
    p[1]+=rise*d;
    const s=size*(0.15+0.85*Math.sqrt(u));
    return {p,s:[aspect*s,s,1],r:[0,0,phase+spin*u],frame,c:color,
      a:opacity*smooth(0,0.09,u)*smooth(1,0.28,u)};
  });
}
function glow(layer,start,life,p,size,c,alpha) {
  motion(layer,'sprite',start,life,8,(_,u)=>({
    p,s:size*(0.35+0.82*u),frame:14,c,a:alpha*smooth(0,0.1,u)*smooth(1,0.14,u),
  }),{add:true});
}

// A dark incoming mass and a short turbulent wake establish the direction of
// travel. Continue it a little below the surface at the moment of contact.
const incoming=d=>offset(centre,[11.2,-5.26,1.57],d-impact);
const body=d=>offset(incoming(d),up,0.38-1.53*(d-impact)**2);
motion(0,'mesh',0,impact+0.11,18,d=>({
  p:body(d),s:[1.56,0.99,1.02],r:[1.4*d,3.8*d,-3*d],c:[0.146,0.12,0.113],
  fx:[0.13+0.8*smooth(impact-0.04,impact+0.035,d),0,0,0],
}),{mesh:stones[0]});
shadow(0,0,impact,body,1.46,0.91);
for (let i=0;i<37;i++) {
  const t=i*impact/37;
  const p=offset(body(t),[range(-0.45,0.1),range(-0.34,0.36),range(-0.42,0.24)]);
  smoke(0,t,range(0.32,0.62),p,[1.8,-0.82,0],range(0.68,1.39),1.25,
    times(ochre,range(0.46,1.3)),range(0.3,0.68));
}
motion(0,'flash',impact-0.03,0.29,9,(_,u)=>({
  c:[0.37,0.16,0.05],a:smooth(0,0.15,u)*smooth(0.98,0.12,u)**2,
}));
motion(0,'light',impact-0.05,1.65,18,(_,u)=>({
  p:offset(centre,up,0.34),s:6.2-3.2*u,c:[2.95,0.9,0.18],
  a:smooth(0,0.046,u)*smooth(1,0,u)**4,
}));
glow(0,impact-0.022,0.48,offset(centre,up,0.65),7.8,[2.7,0.82,0.12],0.92);
motion(0,'plane',impact,0.83,12,(d,u)=>({
  p:offset(centre,up,0.027),r:flat,frame:15,s:1+14*(1-Math.exp(-2.7*d)),
  c:[0.65,0.435,0.286],a:0.67*smooth(1,0,u),
}));
motion(1,'plane',impact,4-impact,14,(d,u)=>({
  p:offset(centre,[0.34,0.013,0]),r:flat,frame:13,c:[0.051,0.034,0.023],
  a:1,s:[6.5*smooth(0,0.28,d),4.65*smooth(0,0.26,d),1],
}));

// Low, broken berm on the exit side. The shallow approach cuts a notch
// through the opposite lip. All four bands continue into the ground.
function berm() {
  const vertices=[],faces=[],jitter=rng(9271);
  const count=63;
  for (let i=0;i<count;i++) {
    const a=tau*(i+0.49*jitter())/count;
    const x=cos(a),z=sin(a);
    const radius=0.88+0.22*jitter()+0.073*cos(a*7.0);
    const rise=(0.056+0.23*smooth(-0.9,0.82,x))*(0.42+1.24*jitter());
    for (const [r,h] of [[0.34,-0.031],[0.64,0.19*rise],[0.97,rise],[1.28,rise*0.24],[1.58,-0.05]]) {
      const k=radius*(r+0.21*(jitter()-0.5));
      vertices.push([1.71*x*k+0.22,h,0.093*x+1.22*z*k*(0.93+0.23*x)]);
    }
    for (let j=0;j<4;j++) {
      const b=i*5+j,c=(i+1)%count*5+j;
      faces.push([b,c,b+1],[b+1,c,c+1]);
    }
  }
  const mesh=w.mesh(vertices,faces);
  motion(1,'mesh',impact,4-impact,32,d=>({
    p:offset(centre,up,-0.65*Math.exp(-19*d)),s:[1,1+1.24*Math.exp(-4.8*d)*sin(12*d),1],
    c:[0.092,0.066,0.044],fx:[0.31*Math.exp(-2.76*d),0,0,0],
  }),{mesh});
}
berm();
for (let i=0;i<32;i++) {
  const angle=(i+random())*tau/32;
  const size=range(0.154,0.74)*(0.31+0.73*smooth(-0.95,0.58,cos(angle)))*(i%3===1?0.68:1);
  const p=offset(centre,[0.26+cos(angle)*range(1.38,1.81),-size*0.12,sin(angle)*range(0.98,1.35)]);
  const axes=[size*0.9,size*range(0.76,1.33),size*1.18], tilt=range(-0.55,0.64);
  const start=impact+range(0.012,0.124), tint=times(basalt,range(0.66,1.22));
  motion(1,'mesh',start,4-start,23,(d,u)=>({
    p:offset(p,up,size*(0.33*Math.exp(-5*d)*sin(d*9)-1.1*Math.exp(-12*d))),
    s:axes,r:[tilt*0.5,-angle,tilt+0.64*Math.exp(-7*d)],c:tint,fx:[0.8*Math.exp(-3*d),0,0,0],
  }),{mesh:stones[pick(12)]});
}

// The launch vectors define connected streams of soil. Split each stream
// longitudinally so its textured spine bends under gravity with its fragments.
const jets=[
  [5.7,9.65,-0.5],[3.1,10.55,1.45],[7.95,7.35,0.73],[1.45,9.67,-1.76],
  [5.18,7.52,2.33],[-2.14,7.6,0.48],[8.4,5.43,-1.46],[0.18,6.64,2.38],
  [4.27,8.3,-2.9],[-4.62,5.37,-1.29],[6.52,5.27,3.04],[3.29,6.92,-0.73],
  [1.34,8.44,-0.16],[8.88,3.77,1.41],[-1.44,8.4,-3.17],
];
const arc=(p,[x,y,z],d,drag=0.37)=>{
  const run=(1-Math.exp(-drag*d))/drag;
  return offset(p,[run*x,y*d-g*d*d*0.5,run*z]);
};
for (const [i,v] of jets.entries()) {
  const start=impact+range(0.013,0.157), life=range(1.02,1.53);
  const p=offset(centre,[range(-0.28,0.28),0.114,range(-0.242,0.16)]);
  const width=range(0.63,1.18)*(i<5?1.28:0.85);
  const color=times(i%3===0?ochre:umber,range(0.88,1.43));
  for (let j=0;j<3;++j) {
    const frame=4+pick(4);
    motion(3,'beam',start,life,17,(d,u)=>{
      const at=k=>{
        const dt=d*(0.024+0.976*k), velocity=times(v,0.89+0.11*k);
        const pos=arc(p,velocity,dt,0.42);
        pos[1]=Math.max(0.08,pos[1]);
        return pos;
      };
      const size=width*(0.3+1.29*u);
      return {p:at(j*0.298),q:at(0.389+j*0.305),
        s:[size*(1.5-0.25*j),size*(1.17-0.35*j),1],frame,c:color,
        a:0.99*smooth(0,0.05,u)*smooth(1,0.46,u)};
    });
  }
  for (let j=0;j<8;j++) {
    const k=(j+random())/8;
    const a=offset(arc(p,v,k*0.61),[range(-0.1,0.14),0,range(-0.15,0.14)]);
    const velocity=[v[0]*0.49,v[1]*0.35*(1-0.73*k),v[2]*0.53];
    smoke(5,start+0.61*k,range(1.04,2.39),a,velocity,range(1.04,2.31)*(1.18-0.41*k),
      range(0.74,1.45),times(i%4===0?umber:ochre,range(0.68,1.53)),range(0.42,0.83));
  }
}

// The largest blocks lag behind the leading front. At contact the horizontal
// motion changes to a skid and two progressively shorter hops.
for (let i=0;i<132;i++) {
  const hero=i<jets.length;
  const start=impact+(hero?range(0.05,0.17):range(0.035,0.36));
  const size=hero?range(0.32,0.72):0.054+0.26*random()**2;
  const v=hero?jets[i]:offset(times(jets[pick(jets.length)],range(0.48,1.01)),
    [range(-1.75,1.86),range(-1.27,0.95),range(-1.39,1.64)]);
  const p=offset(centre,[range(-0.34,0.37),0.33*size,range(-0.35,0.44)]);
  const axes=[size*range(0.67,1.42),size*range(0.72,1.25),size*range(0.62,1.35)];
  const spin=times([range(-5,5),range(-6,6),range(-6.5,6.5)],hero?1.14:2.84);
  const rot=[range(-2,2),range(-2,2),range(-2,2)];
  const tint=times(i%4===0?ochre:basalt,range(0.44,1.22));
  const warm=i%3===0?range(0.23,0.85):0;
  const mesh=stones[hero?pick(6):6+pick(6)];
  const flight=2*v[1]/g;
  const rebound=range(0.166,0.312), bounce=flight*rebound, drift=range(0.23,0.46);
  const contact=arc(p,v,flight,0.29);
  const pos=d=>{
    if (d<=flight) return arc(p,v,d,0.29);
    const dt=d-flight, h=Math.max(0,dt-bounce);
    const run=drift*(1-Math.exp(-3.6*dt))/3.6;
    const y=0.5*g*Math.max(0,dt*(bounce-dt),h*(bounce*0.32-h));
    return offset(contact,[v[0]*run,y,v[2]*run]);
  };
  const tumble=d=>offset(rot,spin,Math.min(d,flight)+0.122*(1-Math.exp(-5*Math.max(0,d-flight))));
  const settled=settling(mesh,axes,tumble(flight+bounce));
  const sample=d=>{
    const k=smooth(flight+bounce*0.48,flight+bounce*1.32,d);
    const r=tumble(d).map((angle,j)=>mix(angle,settled.rotation[j],k));
    const p0=pos(d), height=p0[1]-p[1];
    p0[1]+=smooth(0.54*size,0,height)*(settled.height(r)-p[1]-0.034*size);
    return {p:p0,s:axes,r,c:tint,fx:[warm*Math.exp(-1.9*d),0,0,0]};
  };
  // Give every landing its own key for both long and short arcs.
  const phases=[0,flight,flight+bounce,flight+1.32*bounce,4-start];
  for (let j=0;j<4;j++) {
    motion(2,'mesh',start+phases[j],phases[j+1]-phases[j],[hero?22:12,6,3,4][j],
      d=>sample(d+phases[j]),{mesh});
  }
  if (hero||size>0.202) {
    shadow(2,start,4-start,pos,size,0.96);
    for (let j=0;j<(hero?3:1);j++) {
      smoke(6,start+flight+0.033*j,range(0.52,1.27),contact,
        [v[0]*0.45+range(-1.6,1.6),range(0.42,1.21),range(-1.24,1.24)],
        range(0.62,1.76)+size*0.61,1.51,times(ochre,range(0.62,1.25)),0.68,2.7);
    }
  }
  if (hero) {
    const frame=4+pick(4);
    motion(3,'beam',start,flight*0.72,19,(d,u)=>{
      const tail=pos(Math.max(0,d-0.38));
      tail[1]-=0.47*u;
      return {p:tail,q:pos(d),s:[size*1.84,size*0.57,1],frame,c:ochre,
        a:0.86*smooth(0,0.27,u)*smooth(1,0.53,u)};
    });
  }
}

// Several scales of unresolved clods. Only flecks close to the impact are
// incandescent. Dark silhouettes against the lit dust give the jets weight.
for (let i=0;i<476;i++) {
  const ember=i%6===1;
  const start=impact+range(0.006,0.265);
  const p=offset(centre,[range(-0.59,0.59),range(0.07,0.34),range(-0.4,0.49)]);
  const v=offset(times(jets[pick(jets.length)],range(0.63,1.12)),
    [range(-1.72,1.5),range(-1.45,1.73),range(-2.4,2.5)]);
  const life=2*v[1]/g;
  const frame=ember?11:8+pick(3);
  const size=ember?range(0.064,0.138):frame===10?range(0.044,0.15):range(0.21,0.63);
  const tint=ember?times([6.8,2.2,0.19],range(0.52,1.37)):times(umber,range(0.26,1.41));
  const spin=range(-8,8), drag=range(0.32,0.87);
  if (ember) {
    motion(4,'beam',start,life*0.74,14,(d,u)=>({
      p:arc(p,v,Math.max(0,d-0.044),drag),q:arc(p,v,d,drag),s:[0.45*size,size,1],
      frame,c:tint,a:smooth(0,0.06,u)*smooth(1,0.26,u),
    }),{add:true});
  } else {
    motion(4,'sprite',start,life,12,(d,u)=>({
      p:arc(p,v,d,drag),s:size,r:[0,0,spin*d],frame,c:tint,
      a:smooth(0,0.055,u)*smooth(1,0.88,u),
    }));
  }
}
for (let i=0;i<65;i++) {
  const a=range(0,tau), v=range(4.3,10.7);
  const p=offset(centre,[0.48*cos(a),range(0.05,0.36),0.48*sin(a)]);
  smoke(5,impact+range(0.016,0.33),range(1.7,3.4),p,
    [1.61+v*cos(a),range(0.05,0.82),v*sin(a)*0.62],
    range(1.35,3.51),range(1.11,2.05),times(i%4===0?umber:ochre,range(0.72,1.62)),
    range(0.36,0.79),range(1.27,2.13));
}
// Small fragments break loose before contact, travelling more slowly than
// their parent. A few catch the light against the thinning entrance plume.
for (let i=0;i<44;i++) {
  const start=range(0.012,impact-0.068),lit=i%4===0;
  const p=offset(body(start),[range(-0.57,0.28),range(-0.42,0.47),range(-0.4,0.46)]);
  const v=[range(2.1,6.32),range(-2.9,0.53),range(-0.79,1.53)];
  const scale=range(0.047,0.129),spin=range(-10,11);
  motion(0,'sprite',start,range(0.23,0.52),7,(d,u)=>({
    p:arc(p,v,d,1.2),s:scale,c:lit?[4.3,1.4,0.22]:basalt,
    a:smooth(0,0.13,u)*smooth(1,0.32,u),frame:lit?11:10,r:[0,0,spin*d],
  }),{add:lit});
}
w.save();
