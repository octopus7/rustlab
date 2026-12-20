// Shared offline sculpting and texture tools for the two atmospheric entries.
import { clamp, fbm, noise, filteredPng as png, rng, smooth } from './texture.mjs';

const { abs, cos, exp, floor, hypot, max, min, sin, sqrt } = Math;
const tau = 2 * Math.PI;
const sq = x => x * x;
const mix = (a, b, t) => a + (b - a) * t;
const fade = x => x * x * (3 - 2 * x);
const unit = p => p.map(v => v / hypot(...p));
const dot = (p, q) => p[0]*q[0] + p[1]*q[1] + p[2]*q[2];
const cross = ([a,b,c],[x,y,z]) => [b*z-c*y,c*x-a*z,a*y-b*x];
const delta = (p,q) => p.map((v,i) => v-q[i]);
const mean = list => [0,1,2].map(k => list.reduce((sum,p) => sum+p[k],0)/list.length);

// Tileable 3D noise sampled by both the rock sculpt and the volume bake.
function field(seed) {
  const rand = rng(seed);
  const table = Float32Array.from({length: 64**3}, () => rand() * 2 - 1);
  return (x, y, z) => {
    const i = floor(x), j = floor(y), k = floor(z);
    const f = fade(x-i), g = fade(y-j), h = fade(z-k);
    const a = i&63, b = (i+1)&63;
    const c = (j&63)<<6, d = ((j+1)&63)<<6;
    const e = (k&63)<<12, l = ((k+1)&63)<<12;
    return mix(
      mix(mix(table[a+c+e], table[b+c+e], f), mix(table[a+d+e], table[b+d+e], f), g),
      mix(mix(table[a+c+l], table[b+c+l], f), mix(table[a+d+l], table[b+d+l], f), g), h);
  };
}

// Subdivide a closed icosahedron, sharing edge midpoints across faces.
// Clip the radial field against fracture planes, then carve shallow pits.
function sculptRock(seed, divisions, axes) {
  const rand = rng(seed);
  const noise3 = field(seed);
  const phi = (1 + sqrt(5)) / 2;
  const vertices = [
    [-1,phi,0],[1,phi,0],[-1,-phi,0],[1,-phi,0],
    [0,-1,phi],[0,1,phi],[0,-1,-phi],[0,1,-phi],
    [phi,0,-1],[phi,0,1],[-phi,0,-1],[-phi,0,1],
  ].map(unit);
  let faces = [
    [0,11,5],[0,5,1],[0,1,7],[0,7,10],[0,10,11],
    [1,5,9],[5,11,4],[11,10,2],[10,7,6],[7,1,8],
    [3,9,4],[3,4,2],[3,2,6],[3,6,8],[3,8,9],
    [4,9,5],[2,4,11],[6,2,10],[8,6,7],[9,8,1],
  ];
  for (let step=0; step<divisions; step++) {
    const edges = new Map();
    function midpoint(i,j) {
      const key = min(i,j)*65536+max(i,j);
      if (!edges.has(key)) {
        edges.set(key,vertices.length);
        vertices.push(unit(vertices[i].map((x,k) => x+vertices[j][k])));
      }
      return edges.get(key);
    }
    faces = faces.flatMap(([a,b,c]) => {
      const d = midpoint(a,b), e = midpoint(b,c), f = midpoint(c,a);
      return [[a,d,f],[d,b,e],[e,c,f],[d,e,f]];
    });
  }
  const dir = () => unit([rand()-.5,rand()-.5,rand()-.5]);
  const cuts = Array.from({length: 11}, () => [dir(),.79+.22*rand()]);
  const pits = Array.from({length: 45}, () => [dir(),.052+.255*rand()**2]);
  function surface(point) {
    const [x,y,z] = point;
    let radius = 1.07 + .238*noise3(1.8*x,1.8*y,1.8*z) + .118*noise3(4*x,4*y,4*z);
    for (const [plane,distance] of cuts) radius = min(radius,distance/max(.01,dot(point,plane)));
    for (const [centre,size] of pits) {
      const r = sqrt(max(0,2-2*dot(point,centre)))/size;
      if (r<1.35) radius += size*(.10*exp(-sq((r-.96)*6))-.47*smooth(1,.34,r));
    }
    radius += .078*noise3(8*x,8*y,8*z) - .054*abs(noise3(15*x,15*y,15*z))
      + .026*noise3(27*x,27*y,27*z);
    return point.map((a,k) => +(a*axes[k]*radius).toFixed(6));
  }
  return {vertices,faces,surface};
}

export function rock(world, seed, divisions, axes) {
  const {vertices,faces,surface} = sculptRock(seed,divisions,axes);
  return world.mesh(vertices.map(surface),faces);
}

// Clip the convex reference sphere against each site's Voronoi bisectors.
// Cap the new faces in outward winding, then displace the completed solid.
function bisect(polygons,normal,distance) {
  const kept = [], border = new Map();
  for (const {points,cut} of polygons) {
    const poly = [];
    let a = points.at(-1), da = dot(normal,a)-distance;
    for (const b of points) {
      const db = dot(normal,b)-distance;
      if ((da<=0)!==(db<=0)) {
        const p = a.map((v,i) => mix(v,b[i],da/(da-db)));
        border.set(p.map(x => x.toFixed(9)).join(','),p);
        poly.push(p);
      }
      if (db<=0) poly.push(b);
      a=b;
      da=db;
    }
    if (poly.length>=3) kept.push({points:poly,cut});
  }
  if (border.size>=3) {
    const points = [...border.values()];
    const centre = mean(points);
    const x = unit(cross(normal,abs(normal[0])>.7?[0,1,0]:[1,0,0]));
    const y = cross(normal,x);
    const angle = p => Math.atan2(dot(delta(p,centre),y),dot(delta(p,centre),x));
    points.sort((a,b) => angle(a)-angle(b));
    kept.push({points,cut:1});
  }
  return kept;
}

// Each wall uses the same deformation in both adjoining cells. UV.x marks
// the fresh rock, UV.y records how deep the material was inside the parent.
export function splitRock(world, seed, divisions, axes, sites) {
  const {vertices,faces,surface} = sculptRock(seed,divisions,axes);
  const reference = faces.map(face => ({points:face.map(i => vertices[i]),cut:0}));
  const grain = field(seed+893);
  function displace(p) {
    const r = hypot(...p), extent = surface(unit(p));
    const [x,y,z] = p.map(v => v*4.1);
    return p.map((v,i) => mix(
      v*axes[i] + .079*grain(x+9*i,y,z),extent[i]*r,smooth(.65,1,r)));
  }
  return sites.map(site => {
    let polygons = reference;
    for (const other of sites) {
      if (site===other) continue;
      const n = delta(other,site);
      polygons = bisect(polygons,unit(n),.5*(dot(other,other)-dot(site,site))/hypot(...n));
    }
    const shell = new Map(), data = [], uv = [], triangles = [];
    function vertex(p,cut) {
      const key = cut+':'+p.map(x => x.toFixed(8)).join(',');
      if (!shell.has(key)) {
        shell.set(key,data.length);
        data.push(displace(p));
        uv.push([cut,+clamp(1-hypot(...p)).toFixed(5)]);
      }
      return shell.get(key);
    }
    for (const {points,cut} of polygons) {
      let outer = points.map(p => vertex(p,cut));
      if (!cut) {
        for (let i=2;i<outer.length;i++) triangles.push([outer[0],outer[i-1],outer[i]]);
        continue;
      }
      const centre = mean(points);
      for (const amount of [.26,.56]) {
        const inner = points.map(p => vertex(p.map((v,k) => mix(v,centre[k],amount)),1));
        for (let i=0;i<points.length;i++) {
          const j = (i+1)%points.length;
          triangles.push([outer[i],outer[j],inner[i]],[outer[j],inner[j],inner[i]]);
        }
        outer=inner;
      }
      const hub = vertex(centre,1);
      outer.forEach((v,i) => triangles.push([v,outer[(i+1)%outer.length],hub]));
    }
    // Signed tetrahedra give the mass centroid, including the internal faces.
    let volume = 0;
    const moment = [0,0,0];
    for (const [i,j,k] of triangles) {
      const a=data[i], b=data[j], c=data[k];
      const weight = dot(a,cross(b,c));
      volume += weight;
      for (let m=0;m<3;m++) moment[m] += weight*(a[m]+b[m]+c[m]);
    }
    const pivot = moment.map(x => x/(volume*4));
    const shifted = data.map(p => p.map((v,j) => +(v-pivot[j]).toFixed(6)));
    return {pivot,mesh:world.mesh(shifted,triangles,uv)};
  });
}

// The blunt compression front rolls away into fluted columns. Local +X is aft.
export function shock(world, segments = 80, rings = 27) {
  const vertices = [], faces = [], uv = [];
  for (let i=0; i<=rings; i++) {
    const u = i/rings;
    const x = -1.34 + u*u*5.5;
    const radius = sqrt((x+1.342)*2.09) / (1+.43*u+.094*u*u);
    for (let j=0; j<=segments; j++) {
      const angle = tau * j/segments;
      const r = radius*(1+.033*sin(9*angle+4*u)*u+.054*sin(4*angle-3*u)*u);
      vertices.push([x,r*cos(angle),r*sin(angle)].map(v => +v.toFixed(6)));
      uv.push([u,j/segments]);
      const a = j+i*(segments+1);
      if (i<rings && j<segments) faces.push([a,a+1,a+segments+1],[a+1,a+segments+2,a+segments+1]);
    }
  }
  return world.mesh(vertices,faces,uv);
}

// Two scales of warped, incomplete cellular fissures with branching hairlines.
function cells(count, seed) {
  const rand = rng(seed);
  const jitter = Array.from({length: count*count},() => [.12+.76*rand(),.12+.76*rand()]);
  return (u,v) => {
    const x = (u-floor(u))*count, y = (v-floor(v))*count;
    const i = floor(x), j = floor(y);
    let first = 3, second = 3;
    for (let b=j-1;b<=j+1;b++) for (let a=i-1;a<=i+1;a++) {
      const [dx,dy] = jitter[(a+count)%count+count*((b+count)%count)];
      const r = sq(a+dx-x)+sq(b+dy-y);
      if (r<first) { second=first; first=r; } else second=min(second,r);
    }
    return sqrt(second)-sqrt(first);
  };
}

export function crust(source, seed, size = 768) {
  const primary = cells(8,seed), small = cells(22,seed+1);
  png(new URL('surface.png',source),size,size,(u,v) => {
    const x = u + .088*(fbm(u,v,4,6,seed+3)-.5);
    const y = v + .088*(fbm(u,v,4,6,seed+11)-.5);
    const thickness = fbm(x,y,17,5,seed+17);
    const mineral = fbm(x,y,5,7,seed+19);
    const d = primary(x,y), d2 = small(x,y);
    const branch = smooth(.078,0,d2)*smooth(.62,.10,d)*smooth(.26,.55,thickness);
    const seam = max(smooth(.085,.003,d/(.35+thickness*1.45)),branch*.84);
    const stone = .14+.65*min(1,d*4)+.48*(thickness-.5)-.12*smooth(.12,.01,d2);
    const sand = noise(u,v,275,seed+23);
    const grit = fbm(u,v,65,3,seed+27);
    return [seam,stone+.22*(sand-.5),mineral+.42*(grit-.5),.5*grit+.5*sand];
  });
}

// Bake a 3D extinction field into a single straight-alpha flipbook tile.
// Axes run from the top left of the texture into the screen. Two sweeps
// transport sunlight from above and firelight from below before projection.
function cloud(index, size, seed) {
  const n = 128;
  const noise3 = field(seed+index*821);
  const density = new Float32Array(n**3);
  const sunlight = new Float32Array(n**3);
  const firelight = new Float32Array(n**3);
  const step = 2/n;
  for (let k=0;k<n;k++) for (let j=0;j<n;j++) for (let i=0;i<n;i++) {
    const x = (i+.5)*step-1, y = (j+.5)*step-1, z = (k+.5)*step-1;
    const rr = x*x+y*y+z*z;
    if (rr>.96) continue;
    const X = x*2.1+.35*noise3(x*3+6,y*3,z*3);
    const Y = y*2.1+.35*noise3(x*3,y*3+6,z*3);
    const Z = z*2.1+.35*noise3(x*3,y*3,z*3+6);
    const curl = .31*noise3(X,Y,Z)
      +.175*abs(noise3(2*X,2*Y,2*Z))
      +.112*noise3(4*X,4*Y,4*Z)+.07*noise3(8*X,8*Y,8*Z)
      +.044*noise3(16*X,16*Y,16*Z)+.028*noise3(32*X,32*Y,32*Z);
    const d = .53-sqrt(rr)+curl;
    density[i+j*n+k*n*n] = smooth(-.09,.17,d) * .186 * smooth(.96,.68,rr);
  }
  for (let k=n-1;k>=0;k--) for (let j=0;j<n;j++) for (let i=0;i<n;i++) {
    const a = i+j*n+k*n*n;
    const sun = i>0 && j>0 && k<n-1 ? mix(sunlight[a-n+n*n], sunlight[a-n+n*n-1], .56) : 1;
    sunlight[a] = sun*exp(-1.6*density[a]);
    const b = i+(n-1-j)*n+k*n*n;
    const fire = i<n-1 && j>0 && k<n-1 ? mix(firelight[b+n+n*n],firelight[b+n+n*n+1],.46) : 1;
    firelight[b] = fire*exp(-1.17*density[b]);
  }
  const img = new Float32Array(size*size*4);
  for (let j=0;j<size;j++) for (let i=0;i<size;i++) {
    const px = (i+.5)*(n-2)/size, py = (j+.5)*(n-2)/size;
    const x = floor(px), y = floor(py), dx = px-x, dy = py-y;
    let r = 0, g = 0, b = 0, trans = 1;
    for (let a=x+y*n; a<n**3 && trans>.004; a+=n*n) {
      const alpha = mix(mix(density[a],density[a+1],dx),mix(density[a+n],density[a+n+1],dx),dy);
      if (alpha<.0001) continue;
      const sample = buf => mix(mix(buf[a],buf[a+1],dx),mix(buf[a+n],buf[a+n+1],dx),dy);
      const sky = sample(sunlight), fire = sample(firelight);
      const w = trans*alpha;
      r += (.049+.67*sky+.57*fire)*w;
      g += (.061+.65*sky+.29*fire)*w;
      b += (.086+.68*sky+.135*fire)*w;
      trans *= 1-alpha;
    }
    const offset = (i+j*size)*4;
    const fine = fbm(i/size,j/size,51,3,seed+index)-.5;
    const grain = (1+.32*fine)/max(.001,1-trans);
    img[offset] = r*grain;
    img[offset+1] = g*grain;
    img[offset+2] = b*grain;
    img[offset+3] = (1-trans)*(1+fine*trans);
  }
  return (x,y,i,j) => {
    const offset = (i+j*size)*4;
    return [img[offset],img[offset+1],img[offset+2],img[offset+3]];
  };
}

function ignition(seed) {
  return (x,y) => {
    const w = fbm(x,y,3,6,seed)-.5;
    const u = x+.26*w, v = y+.17*sin(5*x+6*w)+.08*w;
    const billow = fbm(u,v,6,6,seed+7);
    const edge = fbm(u+.16*billow,v-.17*billow,13,5,seed+13);
    const heat = 1-2.85*hypot(x,y) + 1.35*(billow-.5)+.71*(edge-.5);
    const flame = smooth(.08,.99,heat);
    return [1,.034+.72*flame,.008+.19*flame**3,
      .81*smooth(-.16,.28,heat)+.16*smooth(-.35,.49,heat)];
  };
}

function sheet(seed) {
  return (x,y) => {
    const t = x+.5;
    const eddy = fbm(x,1.7*y,4,5,seed)-.5;
    const cross = y + (.035+.079*t)*sin(9*t+7*eddy+seed) + .12*eddy;
    const spin = fbm(x+.26*eddy,3*cross,5,5,seed+73);
    const shred = fbm(x*1.2,4*cross+.12*spin,12,4,seed+131);
    const energy = .52-abs(cross)*(1.84+t)+1.18*(spin-.5)+.55*(shred-.5)-.34*t;
    const temp = smooth(.01,.65,energy)*(1-.75*t);
    return [1,.095+.71*temp,.009+.23*temp**2,
      smooth(-.09,.23,energy)*smooth(.01,.14,t)*smooth(.99,.63,t)];
  };
}

// Longitudinal soot for the connected centre of a narrow smoke stream.
function ashStream(seed) {
  return (x,y) => {
    const r = fbm(x,y*.47,5,6,seed)-.5;
    const curl = fbm(x+.067*r,y*.58+.35*r,12,5,seed+7)-.5;
    const detail = fbm(x+.16*curl,y*.76+.16*r,26,4,seed+9)-.5;
    const depth = .29-abs(y+.19*r+.092*curl)+.18*curl+.157*detail;
    const tone = .12+.26*smooth(.25,-.09,depth)+.21*(curl+detail*.53);
    return [tone,tone*1.07,tone*1.28,smooth(-.072,.164,depth)*smooth(.49,.24,abs(x))];
  };
}

export function atlas(source,seed,size=256,stream=false) {
  const dither = rng(seed+3451);
  const frames = [
    ...Array.from({length:6},(_,i) => cloud(i,size,seed)),
    ...Array.from({length:3},(_,i) => ignition(seed+23*i)),
    ...Array.from({length:3},(_,i) => sheet(seed+31*i)),
    (x,y) => [1,1,1,exp(-25*(x*x+y*y))*.55+.45*exp(-80*(x*x+y*y))],
    (x,y) => {
      const t = x+.5;
      const hot = exp(-sq(y*8));
      return [1,.56+.44*hot,.34+.66*hot,
        (hot+.29*exp(-sq(y*3.7)))*smooth(.01,.09,t)*(1-t**.82)];
    },
    (x,y) => {
      const streak = exp(-sq(y*21)-sq((x+.1)*2.92));
      let sparks = 0;
      for (let i=0;i<9;i++) {
        sparks += exp(-sq((y+.36*sin(i*115.3))*49)-sq((x+.25*cos(i*73.3))*8));
      }
      return [1,.76+.24*streak,.63+.37*streak,.87*streak+.64*sparks];
    },
    (x,y) => {
      const d = x*x+y*y;
      return [1,1,1,.74*exp(-186*d)+.42*exp(-48*d)+.62*exp(-12*abs(x)-121*abs(y))];
    },
  ];
  if (stream) frames[10] = ashStream(seed+517);
  png(new URL('sprite.png',source),4*size,4*size,(u,v,i,j) => {
    const frame = floor(i/size)+4*floor(j/size);
    const x = (i%size+.5)/size-.5, y = .5-(j%size+.5)/size;
    const rgba = frames[frame](x,y,i%size,j%size);
    if (stream && frame<6) {
      for (let k=0;k<3;k++) rgba[k] = .049+.62*rgba[k];
    }
    rgba[3] *= smooth(.49,.435,max(abs(x),abs(y)));
    // Stochastic rounding prevents contour bands on wide, HDR glares.
    if (frame===12 || frame===15) rgba[3] = floor(255*clamp(rgba[3])+dither())/255;
    return rgba;
  });
}
