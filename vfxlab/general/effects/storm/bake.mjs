// A tilted shelf spirals in over the valley. The expensive part happens here,
// once: march through a volume of nested, eroded cumulus lobes, propagating
// two optical-depth fields along different paths through each new slice.
import { World } from '../../tools/world.mjs';
import { filteredPng as png, rng, smooth, fbm } from '../../tools/texture.mjs';

const file = name => new URL(name, import.meta.url);
const { sin, cos, PI, exp, sqrt, abs, floor } = Math;
const N = 512, pixels = N * N, slices = 86, dz = 3 / N;
const plane = () => new Float32Array(pixels);

// Periodic 3D value noise. Wrap at each octave, including at the Z boundary.
const random = rng(30129);
const lattice = Float32Array.from({ length: 64 ** 3 }, () => random() - 0.5);
function vapor(x, y, z) {
  const i = floor(x), j = floor(y), k = floor(z);
  const x0 = i & 63, y0 = (j & 63) << 6, z0 = (k & 63) << 12;
  const x1 = (i+1) & 63, y1 = ((j+1) & 63) << 6, z1 = ((k+1) & 63) << 12;
  x -= i; y -= j; z -= k;
  x *= x * (3 - 2*x); y *= y * (3 - 2*y); z *= z * (3 - 2*z);
  const a = lattice[x0+y0+z0]*(1-x) + lattice[x1+y0+z0]*x;
  const b = lattice[x0+y1+z0]*(1-x) + lattice[x1+y1+z0]*x;
  const c = lattice[x0+y0+z1]*(1-x) + lattice[x1+y0+z1]*x;
  const d = lattice[x0+y1+z1]*(1-x) + lattice[x1+y1+z1]*x;
  return (a*(1-y) + b*y)*(1-z) + (c*(1-y) + d*y)*z;
}

function thunderhead(tile, shape) {
  const r = rng(8753 + 51*tile), lobes = [];
  function lobe(x,y,z,radius,aspect,depth,children) {
    const h = radius*aspect, d = radius*depth;
    lobes.push({ x: x*N + N/2, y: y*N + N/2, z, radius, h, d });
    for (let i=0; i<children; i++) {
      const theta = (i + 0.8*r()) * 2*PI/children, phi = (r()-0.61)*PI;
      const size = 0.29 + 0.39*r();
      lobe(x + 0.89*radius*cos(theta)*cos(phi), y + 0.88*h*sin(theta)*cos(phi),
        z - 0.87*d*sin(phi), radius*size, 0.7 + 0.58*r(), 0.77+0.27*r(), children > 5 ? 3 : 0);
    }
  }
  for (const [x,y,a,h] of shape) lobe(x,y,(r()-0.5)*0.087,a,h,0.82,10);

  // Signed distances are accumulated only inside the bounding box of each
  // sphere. Two oblique back lights give the tops their silver lining and
  // softly scatter skylight into pockets in the underside of the shelf.
  const sdf = plane(), red = plane(), green = plane(), blue = plane(), alpha = plane();
  let sun = plane(), sky = plane(), sunNext = plane(), skyNext = plane();
  const dx = tile % 3 === 2 ? 2 : -2;
  for (let step = 0; step < slices; step++) {
    const z = (step - (slices-1)/2)*dz;
    sdf.fill(-1);
    for (const {x,y,z:cz,radius,h,d} of lobes) {
      const side = 1 - ((z-cz)/d)**2;
      const limit = side + 0.086/radius;
      if (limit <= 0) continue;
      const top = Math.max(0, floor(y - h*N*sqrt(limit)));
      const bottom = Math.min(N, y + h*N*sqrt(limit));
      const k = 0.5/(N*N*radius);
      for (let iy=top; iy<bottom; iy++) {
        const v = ((iy-y)/(h*N))**2;
        if (v>limit) continue;
        const span = radius*N*sqrt(limit-v);
        const start = Math.max(0, floor(x-span)), end = Math.min(N, x+span);
        const c = (side-v)*radius*0.5;
        for (let ix=start, i=iy*N+start; ix<end; ix++,i++) {
          const a = c - k*(ix-x)**2;
          sdf[i] = Math.max(a, sdf[i]);
        }
      }
    }
    for (let y=6; y<N-6; y++) {
      for (let x=6, i=y*N+6; x<N-6; x++,i++) {
        const tau = sun[i - N*3 + dx], haze = sky[i - 5*N - dx];
        let mass = 0;
        if (sdf[i] > -0.043) {
          const u = (x/N)*12.7+1.8*tile, v = (y/N)*12.7-4.2*tile, w = z*12.7+3.7*tile;
          const curl = 0.062*vapor(u,v,w) + 0.031*vapor(v*2.1,w*2.1,u*2.1)
            + 0.016*vapor(4.53*w,4.53*u,4.53*v) + 0.008*vapor(9.26*u,9.26*v,9.26*w)
            + 0.0045*vapor(19.3*v,19.3*w,19.3*u);
          const density = smooth(-0.014,0.03,sdf[i]+curl);
          mass = 0.47 * density * smooth(6,40,Math.min(x,y,N-x-1,N-y-1));
          if (mass > 0) {
            const shade = exp(-tau*0.79 - mass*0.31);
            const diffuse = exp(-haze*0.23 - mass*0.09);
            const bounce = 0.58+0.42*exp(-tau*0.14);
            const a = 1-exp(-mass), t = 1-a;
            red[i] = red[i]*t + a*(0.038*bounce + 0.137*diffuse + 0.81*shade);
            green[i] = green[i]*t + a*(0.064*bounce + 0.202*diffuse + 0.56*shade);
            blue[i] = blue[i]*t + a*(0.112*bounce + 0.273*diffuse + 0.322*shade);
            alpha[i] = alpha[i]*t + a;
          }
        }
        sunNext[i] = tau + mass;
        skyNext[i] = haze + mass;
      }
    }
    [sun, sunNext] = [sunNext, sun];
    [sky, skyNext] = [skyNext, sky];
  }
  return (u,v,i) => {
    const k = 1/Math.max(0.001,alpha[i]);
    return [red[i]*k,green[i]*k,blue[i]*k,alpha[i]];
  };
}

// Thread out the wisps in the direction of the tangential wind. The same
// displacement field can be tiled on a sky surface outside this shot.
function shear(u,v) {
  const a = fbm(u,v,3,6,304), b = fbm(u,v*2,5,5,43);
  const x = u + 0.16*a, y = v + 0.14*b + 0.22*a;
  const c = fbm(x,y*3,6,6,62);
  const d = fbm(x+0.065*c,y*4,11,4,14);
  return [a, b, c*0.8+d*0.2, smooth(0.31,0.75,0.58*c+0.24*a+0.18*d)];
}
function cirrus(u,v,offset) {
  const x = u-0.5, y = v-0.5+offset*0.72*x*x;
  const border = smooth(0,0.16,Math.min(u,v,1-u,1-v));
  const [a,b,c,d] = shear(u+offset*0.24, y*0.46);
  const w = smooth(0.51,0.22,abs(x)) * smooth(0.44,0.04,abs(y));
  return [0.25+0.58*a,0.31+0.53*b,0.36+0.52*c,d*w*border];
}

function textures() {
  const tiles = [
    [[-0.22,0.03,0.127,1.15],[0,-0.06,0.192,1.08],[0.22,0.07,0.126,0.82]],
    [[-0.25,-0.05,0.136,0.94],[-0.08,0.03,0.168,0.95],[0.18,-0.05,0.162,1.12]],
    [[-0.21,0.02,0.134,0.83],[0,-0.04,0.175,1.42],[0.21,0.08,0.135,0.86]],
    [[-0.18,0.025,0.182,1.21],[0.04,0.07,0.135,1.02],[0.24,0,0.134,0.85]],
    [[-0.18,0.05,0.148,0.9],[-0.08,-0.1,0.16,1.16],[0.14,0,0.179,1.32]],
    [[-0.245,-0.07,0.136,1.18],[-0.08,0.04,0.164,1.37],[0.17,0.02,0.173,1.23]],
  ].map((shape,i) => thunderhead(i,shape));
  tiles.push((u,v) => cirrus(u,v,1), (u,v) => cirrus(u,v,-1), (u,v) => {
    const t = 4*((u-0.5)**2+(v-0.5)**2);
    return [1,1,1,smooth(0.98,0.37,t)*(0.48*exp(-4*t) + 0.52*exp(-17*t))];
  });
  png(file('sprite.png'),3*N,3*N,(u,v,x,y) => {
    const ix = x%N, iy = y%N;
    return tiles[floor(x/N)+3*floor(y/N)]((ix+0.5)/N,(iy+0.5)/N,iy*N+ix);
  });
  png(file('surface.png'),N,N,shear);
}

const world = new World(import.meta.url, {
  title:'Storm Formation',
  description:'A sunlit opening narrows as thunderheads roll inward, dragging long ribbons of scud around the eye.',
  channels:'R curl / G billows / B wind streaks / A cirrus coverage',
  accent:[0.6,0.76,0.92], atlas:[3,3],
  layers:['High cirrus','Horizon banks','Sunbreak','Eye wall','Rolling shelf','Low scud'],
  curve:[[0,1],[4,1]],
});

// Block the storm on an inclined plane 100 metres away, then stagger the
// layers between 48 and 200 metres. The lateral camera move separates them.
const tilt = 0.265, ct = cos(tilt), st = sin(tilt);
world.camera(t => {
  const s = t-1.7, eye = [2.65*s,2-0.17*s,101-1.45*s];
  // Truck parallel to the shelf. A level optical axis maintains back-to-front
  // sorting of neighbouring cells even as their projected centres cross.
  return {eye, aim:[eye[0],eye[1]+100*st,eye[2]-100*ct],fov:46-0.65*s};
});
function cell(layer,frame,depth,pose,add = false) {
  const k = depth/100;
  world.track(layer,'sprite',0,4,36,t => {
    const [x,y,w,h,spin,c,a] = pose(t);
    return { p:[x*k,2+depth*st+y*k*ct,101-depth*ct+y*k*st],
      s:[w*k,h*k,1],r:[0,0,spin],c,a,frame };
  }, {add});
}
const wind = rng(869314);
const between = (a,b) => a+(b-a)*wind();
for (let i=0;i<12;i++) {
  const x = (i%6-2.5)*28+between(-5,5), y = i<6 ? between(-17,-12) : between(17,29);
  const w = between(47,94), h = between(11,22), phi = between(-0.21,0.08);
  cell(0,6+i%2,197-i,t => [x+4*t,y+0.9*t,w,h,phi,[0.91,0.65,0.39],0.63]);
}
for (let i=0;i<10;i++) {
  const x = (i-4.5)*17+between(-4,4), y = between(-11,-8), w = between(32,55), h = between(7,16);
  cell(1,i%6,178-i,t => [x+6-2.3*t,y-t*0.21,w,h+0.46*t,0.024*t-0.05,[0.63,0.53,0.53],0.53]);
}
for (let i=0;i<7;i++) {
  const x = (i-3)*28, y = 33+6*sin(i*2.83);
  cell(1,(i+2)%6,168-i,t => [x-t*3.2,y+3*cos(t*0.94+i),76,35+t*5,3.18-0.08*t,
    [0.145,0.226,0.325],0.66+0.25*smooth(0.43,2.26,t)]);
}

const eye = t => [-10+1.85*(t-1.7),11.3+0.6*t];
const hidden = t => smooth(1.95,3.93,t);
for (const [depth,w,h,c,a] of [[160,110,70,[0.83,0.31,0.085],1], [158,46,28,[1.5,0.69,0.17],1],
  [119,101,42,[0.83,0.32,0.086],0.54], [91,75,46,[0.42,0.15,0.044],0.36]]) {
  cell(2,8,depth,t => [...eye(t),w,h,0.106,c,a*(1-0.9*hidden(t))],true);
}

// Tangents to a foreshortened orbit, unwrapped before interpolation. Front
// and back parts of the arc travel at different projected speeds. Thin
// cirrus shears past denser cloud tops and breaks the silhouette at the lip.
function orbit(theta,radius,t,turn,skew) {
  const [cx,cy] = eye(t), u = cos(theta), v = sin(theta);
  const dx = -v - turn*u, dy = 0.4*(u-turn*v) + dx*skew;
  const spin = theta+PI/2+Math.atan2(-v*dy-u*dx,-v*dx+u*dy);
  return [cx+radius*u,cy+radius*(0.4*v+skew*u),spin,Math.hypot(dx,dy)];
}
function roll(layer,count,depth,radius,width,height,rate,exposure,skew) {
  for (let i=0;i<count;i++) {
    const phase = (i+between(-0.3,0.3))*2*PI/count + 0.43*layer + 0.013*depth;
    const eccentricity = 1 + 0.19*sin(phase*2.0) + between(-0.08,0.08);
    const speed = rate*between(0.89,1.1), tilt = between(-0.13,0.13);
    const w = width*between(0.8,1.22), h = height*between(0.82,1.26);
    const shade = between(0.76,1.13)*exposure;
    const scud = layer===5, opacity = scud ? between(0.33,0.68) : between(0.91,1);
    const frame = scud ? 6+i%2 : (i*5+floor(depth))%6;
    const offset = between(-0.33,0.3);
    cell(layer,frame,depth-0.49*i,t => {
      const swell = smooth(0.07,2.58,t+offset), progress = t-1.7;
      const contraction = (1.22 - 0.33*swell - 0.195*hidden(t));
      const r = radius*eccentricity*contraction;
      const theta = phase + speed*progress + 0.055*progress*progress;
      const [x,y,spin,stretch] = orbit(theta,r,t,0.145,skew);
      const lining = (1.25 - 0.25*cos(theta-0.83)) * (1-0.4*hidden(t));
      const key = shade*lining, grow = 0.85+0.18*swell+0.125*hidden(t);
      const c = scud ? [0.086*key,0.125*key,0.165*key] : [key*0.91,key*0.93,key];
      // Low inflow is stretched into a thin band as it meets the inversion.
      // Fade below that band, keeping the rotating shelf clear of the valley.
      const lift = smooth(-9,9,y), coverage = smooth(-26,-5,y);
      const angle = spin+tilt+sin(phase+t*1.4)*0.115;
      const flatten = Math.atan2(0.76*(lift-1)*sin(angle)*cos(angle),1+0.76*(lift-1)*sin(angle)**2);
      const w1 = w*grow*(0.36+stretch*0.68), h1=h*grow*(0.34+0.66*lift);
      const projected = 0.37*(abs(w1*sin(angle+flatten))+abs(h1*cos(angle+flatten)));
      const low = -17+projected;
      return [x,low+4*Math.log1p(exp((y-low)/4)),w1,h1,
        angle+flatten,c,opacity*(0.79+0.21*swell)*coverage];
    });
  }
}
roll(3,12,147,24,25,17,0.69,0.95,0.104);
roll(3,13,134,37,37,19,0.53,0.65,0.104);
roll(4,12,114,51,56,36,0.45,0.29,0.123);
roll(4,12,97,76,73,49,0.32,0.14,0.097);
roll(5,15,82,46,66,19,0.72,1.43,0.073);
roll(5,12,65,83,84,27,0.53,0.67,0.085);
world.save();
if (!process.argv.includes('--motion-only')) textures();
