import { flight, mix, lerp, add } from './flight.mjs';

const { PI, cos, sin, abs, sign } = Math;
const polar = (t, power) => sign(t) * abs(t) ** power;
const round = v => Math.round(v * 1e5) / 1e5;
const difference = (a, b) => a.map((v, i) => v - b[i]);
const cross = ([x,y,z], [u,v,w]) => [y*w-z*v, z*u-x*w, x*v-y*u];
const dot = (a,b) => a.reduce((sum,x,i) => sum + x*b[i], 0);
const mirror = [-1, 1];
export const podX = 1.49, podY = .117;
export const tip = [5.12, .962, 2.894];

// Station, elevation, leading edge, trailing edge, half thickness.
export const stations = [
  [.39,.068,-2.97,1.81,.204], [.88,.054,-2.48,1.64,.209],
  [1.54,.033,-2.05,1.63,.207], [1.94,.018,-1.63,1.26,.181],
  [2.27,-.016,-1.31,1.38,.151], [2.83,-.042,-.71,1.57,.122],
  [3.46,.019,.037,1.86,.097], [4.09,.106,.783,2.14,.078],
  [4.41,.171,1.153,2.308,.065], [4.64,.254,1.435,2.424,.058],
  [4.82,.417,1.763,2.555,.047], [4.965,.639,2.129,2.702,.039],
  [5.12,.964,2.59,2.9,.024], [5.15,1.041,2.758,2.937,.013],
];

// Each finish is a single draw with a common object frame, so thin inlaid
// panels, the cockpit coaming and the exhaust rings stay locked to the hull.
class Part {
  constructor(c, mode = 0, polish = .5) {
    Object.assign(this, {c, mode, polish, vertices:[], uv:[], faces:[], ids:new Map()});
  }
  vertex(p, uv = [p[0]*.7+p[1]*.27, p[2]*.47+p[1]*.61]) {
    p = p.map(round);
    uv = uv.map(round);
    const key = [...p, ...uv].join('/');
    if (!this.ids.has(key)) {
      this.ids.set(key, this.vertices.length);
      this.vertices.push(p);
      this.uv.push(uv);
    }
    return this.ids.get(key);
  }
  face(points, out, uv) {
    const ids = points.map((p,i) => this.vertex(p, uv?.[i]));
    for (let i = 2; i < ids.length; ++i) {
      const a = ids[0], b = ids[i-1], c = ids[i];
      const n = cross(difference(this.vertices[b],this.vertices[a]),
        difference(this.vertices[c],this.vertices[a]));
      if (dot(n,n) < 1e-16) continue;
      this.faces.push(dot(n,out) >= 0 ? [a,b,c] : [a,c,b]);
    }
  }
  // The unpainted canopy has only upward-facing glass. Store smooth local XZ
  // normals in its UVs and reconstruct the upper hemisphere in the shader.
  canopyNormals() {
    const normals=this.vertices.map(()=>[0,0,0]);
    for (const face of this.faces) {
      const [a,b,c]=face.map(i=>this.vertices[i]);
      const n=cross(difference(b,a),difference(c,a));
      for (const i of face) normals[i]=add(normals[i],n);
    }
    this.uv=normals.map(n=>{
      const scale=Math.hypot(...n);
      if (scale<1e-8 || n[1]<0) throw Error('Invalid canopy winding');
      return [round(n[0]/scale),round(n[2]/scale)];
    });
  }
}

export function airframe(world) {
  const parts = [];
  function finish(...args) {
    const part = new Part(...args);
    parts.push(part);
    return part;
  }
  const paint = finish([1,1,1], 1, .57);
  const shell = finish([.885,.857,.777], 0, .61);
  const orange = finish([.96,.091,.018], 0, .63);
  const yellow = finish([1,.48,.028], 0, .58);
  const navy = finish([.026,.055,.103], 0, .53);
  const alloy = finish([.218,.301,.39], 0, .93);
  const carbon = finish([.008,.015,.029], 0, .29);
  const glass = finish([.009,.025,.063], 2, 1);
  const neon = finish([.046,1.63,3.1], 3);
  const white = finish([1.34,3.6,4.1], 3);
  const marker = finish([3.8,.39,.04], 3);

  // Loft oval and rounded-square sections. The first and last profiles can
  // collapse to a single point, making clean closed end caps.
  function loft(x, sections, material, power = .8, count = 24) {
    const coord = ([z,y,rx,ry], a) => [x+rx*polar(sin(a),power), y+ry*polar(cos(a),power), z];
    for (let i=0; i<sections.length-1; ++i) {
      const A = sections[i], B = sections[i+1];
      for (let j=0; j<count; ++j) {
        const a = 2*PI*j/count, b = 2*PI*(j+1)/count, mid = (a+b)*.5;
        const mat = typeof material === 'function'
          ? material(i, cos(mid), sin(mid), j) : material;
        if (!mat) continue;
        const n = [sin(mid)*(B[0]-A[0]), cos(mid)*(B[0]-A[0]), A[2]-B[2]];
        mat.face([coord(A,a), coord(B,a), coord(B,b), coord(A,b)], n);
      }
    }
  }

  // Continuous tapered keel, with a contrasting underside and a painted chine.
  const body = [
    [-4.56,.043,0,0],[-4.41,.046,.1,.05],[-4.04,.052,.246,.123],
    [-3.46,.038,.404,.207],[-2.87,.016,.538,.292],[-2.1,-.008,.661,.352],
    [-1.43,-.018,.718,.384],[-.68,-.018,.76,.409],[.07,-.013,.766,.416],
    [.61,-.027,.712,.393],[1.21,-.023,.601,.357],[1.78,-.007,.423,.288],
    [2.07,.004,.29,.214],[2.48,.048,.113,.105],[2.65,.072,0,0],
  ];
  loft(0, body, (i,h,w) => {
    if (i<2) return orange;
    if (h < -.58) return carbon;
    if (h < -.27) return navy;
    if (h < .06) return i > 10 ? marker : orange;
    if (h < .24) return i<8 ? yellow : alloy;
    if (i>=11) return i===12 ? orange : navy;
    if (i>=8 && abs(w)<.66) return navy;
    return shell;
  }, .76, 32);

  // The gold gasket and black frame wrap the full teardrop canopy.
  const canopy = [
    [-3.69,.191,0,0],[-3.48,.223,.138,.068],[-3.08,.263,.308,.195],
    [-2.56,.292,.434,.352],[-2.14,.313,.487,.449],[-1.71,.33,.513,.509],
    [-1.29,.343,.515,.514],[-.89,.35,.482,.469],[-.561,.349,.426,.378],
    [-.527,.349,.419,.367],[-.19,.352,.337,.268],[.12,.365,.225,.168],
    [.41,.374,0,0],
  ];
  loft(0, canopy, (i,h) => {
    if (h < -.24) return carbon;
    if (h < .03) return yellow;
    if (h < .23 || i===8 || i===11) return navy;
    return glass;
  }, .9, 40);
  glass.canopyNormals();
  // Cooling louvres sit proud of the narrowing spine.
  for (let i=0; i<9; ++i) {
    const z=.5+i*.132, h=.398-.049*i/8-.044*(i/8)**2, w=.31-i*.012;
    for (const s of mirror) {
      const a=[0,h,z], b=[w*s,h-.041,z+.072], c=[w*s,h-.041,z+.16], d=[0,h,z+.086];
      alloy.face([a,b,c,d],[0,1,0]);
      (i%3===1 ? neon : carbon).face([d,c,add(c,[0,-.069,.032]),add(d,[0,-.056,.035])],[0,0,1]);
    }
  }

  const chord = [0,.018,.046,.089,.155,.26,.385,.525,.687,.782,.811,.897,.971,1];
  function wingPoint(s, row, v, side) {
    const [x,y,front,back,r] = row;
    const foil = Math.sqrt(Math.max(0,1-(2*v-1)**2)) * (1.136-.64*v);
    const camber = r*.23*sin(v*PI);
    return [x*s, y + camber + side*(.009+r*foil), mix(front,back,v)];
  }
  const wingUV = (s, row, v) => [.5 + s*row[0]/10.6, .012 + .976*v];
  for (const s of mirror) {
    for (let i=1; i<stations.length; ++i) {
      const a=stations[i-1], b=stations[i];
      for (let j=1; j<chord.length; ++j) {
        const v=chord[j-1], u=chord[j];
        for (const side of mirror) {
          const corners = [[a,v],[a,u],[b,u],[b,v]];
          paint.face(corners.map(([row,f]) => wingPoint(s,row,f,side)),
            [-s*(b[1]-a[1])*side, (b[0]-a[0])*side, 0],
            corners.map(([row,f]) => wingUV(s,row,f)));
        }
        if (i===stations.length-1)
          orange.face([wingPoint(s,b,v,1),wingPoint(s,b,u,1),wingPoint(s,b,u,-1),wingPoint(s,b,v,-1)],[s,1,0]);
      }
      for (const v of [0,1]) {
        const edge = v===1 && i>3 && i<11 ? neon : alloy;
        edge.face([wingPoint(s,a,v,1),wingPoint(s,b,v,1),wingPoint(s,b,v,-1),wingPoint(s,a,v,-1)],[0,0,v===1?1:-1]);
      }
    }
    // Separate trim tabs and lamps pick up edge light in a tail-on chase.
    for (let i=4; i<=8; ++i) {
      const a=stations[i-1], b=stations[i], span=[lerp(a,b,.026),lerp(a,b,.968)];
      const front=span.map(row => wingPoint(s,row,.99,1));
      const back=front.map(p => add(p,[s*.057,-.036,.115]));
      (i===8 ? orange : navy).face([front[0],front[1],back[1],back[0]],[0,1,0]);
      (i%2===0 ? neon : alloy).face([back[0],back[1],add(back[1],[0,-.033,0]),add(back[0],[0,-.033,0])],[0,0,1]);
    }
    loft(s*tip[0], [[2.75,.951,0,0],[2.81,.957,.044,.041],[tip[2],tip[1],.036,.038],
      [2.938,.969,0,0]], (i)=>i===0?alloy:s===1?neon:marker, 1, 12);

    // Sunken intake, ceramic nacelle, segmented exhaust petals and concentric
    // hot rings. The recessed centres maintain a silhouette even against bloom.
    const x=podX*s;
    const pod = [
      [-2.276,.025,0,0],[-2.285,.031,.258,.151],[-2.311,.036,.28,.17],
      [-2.328,.04,.302,.193],[-2.318,.04,.345,.223],[-2.131,.059,.394,.285],
      [-1.392,.081,.429,.33],[-.57,.111,.464,.398],[.25,.13,.477,.43],
      [1.07,.14,.48,.456],[1.46,.137,.478,.448],[1.53,.137,.475,.443],
      [1.76,.131,.47,.436],[1.786,.13,.456,.423],[1.915,.122,.432,.4],
      [2.01,podY,.434,.406],[2.259,podY,.401,.365],[2.316,podY,.414,.375],
      [2.36,podY,.395,.357],[2.371,podY,.348,.311],[2.348,podY,.297,.267],
      [2.259,podY,.279,.249],[2.244,podY,.237,.21],[2.235,podY,.227,.2],
      [2.214,podY,.156,.127],[2.197,podY,.105,.091],[2.213,podY,0,0],
    ];
    loft(x, pod, (i,h,w,j) => {
      if (i<5) return [carbon,neon,carbon,alloy,orange][i];
      if (i>=12) return [alloy,carbon,alloy,j%3===0?carbon:navy,alloy,
        navy,alloy,neon,carbon,white,neon,j%2===0?alloy:navy,neon,carbon][i-12];
      if (i===10) return yellow;
      if (i===11) return orange;
      if (h<-.42 || (h>.65 && h<.83 && w*s<0)) return navy;
      if (h<-.16) return alloy;
      if (h<.15) return neon;
      if (h<.46 || i===5 || (w*s>.16 && h>.88)) return orange;
      return shell;
    }, .82, 32);

    // Raised dorsal strakes with inclined tips and a striped trailing rudder.
    const fin = [
      [1.724,.257,.12,2.227,.062],[1.777,.397,.32,2.254,.063],
      [1.889,.62,.83,2.412,.052],[2.066,.986,1.56,2.648,.038],
      [2.117,1.082,1.763,2.697,.031],[2.138,1.124,1.846,2.712,.027],
      [2.238,1.322,2.275,2.781,.016],[2.251,1.348,2.351,2.774,.011],
    ];
    function finPoint([x,y,z1,z2,h],u,k) {
      return [s*(x+k*(.007+h*sin(PI*u)**.56)), y, mix(z1,z2,u)];
    }
    const spans=[0,.052,.18,.69,.735,.879,1];
    for (let i=1; i<fin.length; ++i) {
      const a=fin[i-1], b=fin[i];
      for (let j=1; j<spans.length; ++j) {
        const u=spans[j-1], v=spans[j];
        const panel = i>=6 ? orange : i===5 ? yellow : j===1||j===4||j===6 ? navy
          : i===1 ? alloy : j===5 ? orange : shell;
        for (const k of mirror) panel.face([finPoint(a,u,k),finPoint(b,u,k),
          finPoint(b,v,k),finPoint(a,v,k)], [k*s,-k*.48,0]);
        if (i===fin.length-1) marker.face([finPoint(b,u,1),finPoint(b,v,1),
          finPoint(b,v,-1),finPoint(b,u,-1)],[0,1,0]);
      }
      for (const v of [0,1]) (v && i>2 ? marker : navy).face([finPoint(a,v,1),
        finPoint(b,v,1),finPoint(b,v,-1),finPoint(a,v,-1)],[0,0,v*2-1]);
    }
  }
  for (const part of parts) {
    const mesh = world.mesh(part.vertices, part.faces, part.uv);
    world.track(0,'mesh',0,4,120,t=>{
      const { p, r } = flight(t);
      const fx=part===glass?[part.mode,...r]:[part.mode,part.polish,0,0];
      return { p, r, c:part.c, fx };
    }, {mesh});
  }
}
