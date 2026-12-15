// Rebuild from the repository root with node sfxlab/general/effects/flyer/bake.mjs
import { World } from '../../tools/world.mjs';
import { rng, smooth, clamp } from '../../tools/texture.mjs';
import { airframe, podX, podY, tip } from './airframe.mjs';
import { textures } from './paint.mjs';
import { camera, flight, add, mix, mul, lerp } from './flight.mjs';

const world = new World(import.meta.url, {
  title:'Diving Flyer',
  description:'A racing glider banks into a dive, skims the rock in a twin wake of dust and climbs out on blue exhaust.',
  channels:'RGB wing livery / A clearcoat grain',
  accent:[1,.39,.16],
  atlas:[4,4],
  layers:['Airframe','Engine glow','Wingtip trails','Wake mist','Ground contact','Dust plumes','Loose stone'],
  curve:[[0,1],[4,1]],
});
world.camera(camera);
airframe(world);

const { sin, cos, abs, min, max, exp, PI } = Math;
const random = rng(724119);
const between = (a,b) => mix(a,b,random());
const full = (layer,kind,sample,intervals=120) =>
  world.track(layer,kind,0,4,intervals,sample,{add:true});
const boost = t => .51 + .24*smooth(.28,1.49,t) + .25*smooth(2.33,2.83,t) - .19*smooth(3.22,4,t);
const pass = h => smooth(3.93,1.06,h);

// Additive quads and two swept plumes per nacelle. The bright region stays
// inside the ceramic lip, the diffuse breath spreads much farther downstream.
for (const s of [-1,1]) {
  const nozzle = (t,z) => flight(t).at(s*podX,podY,z);
  const lamp = t => flight(t).at(s*tip[0],tip[1],tip[2]);
  const pulse = t => .92 + .055*sin(41*t+s) + .025*sin(74*t-3*s);
  const power = t => boost(t)*pulse(t);
  full(1,'sprite',t=>({
    p:nozzle(t,2.49), s:1.91, frame:0,
    c:[.042,.86,1.81], a:.62*power(t),
  }));
  full(1,'sprite',t=>({
    p:nozzle(t,2.42), s:.83, frame:1, c:[1.32,3.41,4.36], a:.78*power(t),
  }));
  full(1,'sprite',t=>({
    p:nozzle(t,2.58), s:[3.63,.43,1], frame:6, c:[.177,1.07,2.49],
    a:.51*power(t), r:[0,0,.4*flight(t).roll],
  }));
  for (let i=0; i<2; ++i) {
    full(1,'beam',t=>{
      const hot=power(t), length=(i?7.64:4.26)*hot;
      return {p:nozzle(t,2.338), q:nozzle(t,2.338+length),
        s:i?[1.59,1.11,1]:[1.17,.147,1], frame:i?5:4,
        c:i?[.039,.43,1.63]:[.33,2.26,3.75], a:hot*(i?.48:.91)};
    });
  }
  full(1,'light',t=>({
    p:nozzle(t,3.12), s:3.89, c:[.061,.556,1.688],
    a:power(t)*pass(nozzle(t,2.8)[1]),
  }),80);
  full(2,'sprite',t=>({
    p:lamp(t), s:.683, frame:0, c:s<0?[2.91,.341,.061]:[.147,1.65,2.87],
    a:.75+.236*sin(t*8+s),
  }));

  // Each ribbon section follows the exact older tip position. The broader
  // condensation layer peels away in a counter-rotating vortex on either side.
  const ribbon = (t,u,mist) => {
    const life=.58, birth=t-u*life, old=flight(birth);
    const phase=13.8*u+2.4*birth, radius=u*(mist?.341:.103);
    const offset=old.offset(s*(sin(phase)*radius+.82*u*u), radius*cos(phase)+u*.097, .09*u);
    return add(lamp(birth),offset);
  };
  const count=15;
  for (let i=0;i<count;++i) {
    const a=i/count, b=(i+1)/count;
    for (let mist=0;mist<2;++mist) {
      const width=u=>mist?.36+1.18*u:.128+.19*u;
      full(2,'beam',t=>{
        const p=ribbon(t,a,mist), q=ribbon(t,b,mist);
        const turn=abs(flight(t).roll);
        return {
          p:lerp(p,q,-.023), q:lerp(p,q,1.023),
          s:[width(a),width(b),1], frame:mist?3:2,
          c:mist?[.315,.59,.82]:[.726,1.14,1.44],
          a:(mist?.21:.67)*(.76+.24*turn)*(1-a)**1.74,
        };
      },mist?60:100);
    }
  }

  // Wisps are shed into world space. Sampling before t=0 keeps the opening
  // bank fully developed. The last ones remain alive as the camera drops away.
  for (let i=0;i<178;++i) {
    const birth=-.49+(i+random())*4.49/178;
    const life=between(.23,.61), from=max(0,birth), to=min(4,birth+life);
    if (from>=to) continue;
    const old=flight(birth);
    const start=old.at(s*between(4.76,5.115),between(.595,.99),between(2.67,3.12));
    const glow=between(.058,.148)*(.41+.59*abs(old.roll));
    const speed=between(.55,1.3), radius=between(.51,1.31);
    const angle=between(-PI,PI), frame=8+Math.floor(4*random());
    world.track(3,'sprite',from,to,7,t=>{
      const dt=t-birth, u=clamp(dt/life), d=dt*speed;
      const p=add(start,old.offset(s*d*(2.05+sin(u*4)),d*(.64+cos(5*u)),d*2.96));
      const size=radius*(.37+1.52*u);
      return {p,s:[size*1.41,size,1],r:[0,0,angle+s*u*1.47],frame,
        c:[.61,.793,.94],a:glow*smooth(0,.13,u)*(1-u)**1.3};
    },{add:true});
  }
}

// Runtime shadow mapping supplies the directional shadow. A broad contact
// term and small proximity pools under each wing reduce the floating look.
world.track(4,'plane',1,3.06,84,t=>{
  const pose=flight(t), h=pose.p[1];
  const p=add(pose.p,pose.offset(0,.019-h,-.77));
  return {p,s:[13.52*cos(pose.roll),11.36,1],r:[-PI/2,pose.yaw,0],
    frame:13,c:[.006,.009,.017],a:.52*pass(h)};
});
for (const s of [-1,1]) {
  world.track(4,'plane',.93,3.07,72,t=>{
    const pose=flight(t), p=pose.at(s*4.25,.1,1.44), h=p[1];
    p[1]=.023;
    return {p,s:[3.96,3.34,1],r:[-PI/2,pose.yaw,0],
      frame:0,c:[.005,.01,.022],a:.51*smooth(1.41,.24,h)};
  });
}

// Two fans of ground wash. The surface layer spreads radially, then rolls
// upward at the outer edge. Airborne particles retain a portion of the jet
// velocity and shed it under drag. A cool centre gives way to sunlit dust.
for (const s of [-1,1]) {
  for (let i=0;i<358;++i) {
    const birth=1.08+1.976*(i+random())/358, pose=flight(birth);
    const outer=i%3===0;
    const initial=pose.at(s*(outer?between(3.24,4.59):between(.95,2.03)),0,between(1.32,3.57));
    const weight=pass(initial[1]);
    if (weight<.02) continue;
    initial[1]=between(.018,.151);
    const life=between(.441,.913);
    const drag=between(2.44,4.11), wind=between(6,18), rise=between(2.45,7.29);
    const speed=between(4.1,13.7), size=between(2.56,4.41), frame=8+Math.floor(random()*4);
    const angle=between(-.48,.48), spin=between(1.03,2.61);
    const opacity=weight*between(.313,.582), phase=between(0,PI);
    const sand=mul([.423,.291,.204],between(.74,1.58));
    world.track(5,'sprite',birth,birth+life,10,(t,u)=>{
      const dt=t-birth, d=(1-exp(-drag*dt))/drag;
      const lateral=s*speed*d*(1+.26*sin(5*u));
      const height=d*rise*(.65+.56*sin(3*u))+.16*u*sin(6*u+phase);
      const p=add(initial,pose.offset(lateral,height,d*wind));
      const diameter=size*(.378+u*1.64);
      const c=lerp(outer?sand:[.159,.271,.379],sand,smooth(.014,.152,u));
      const a=opacity*smooth(0,.057,u)*(1-u)**1.86;
      return {p,s:[diameter*1.77,diameter,1],r:[0,0,angle-s*spin*u],frame,c,a};
    });
  }
  for (let i=0;i<285;++i) {
    const birth=1.036+(i+random())*1.98/285, pose=flight(birth);
    const start=pose.at(s*between(1.37,4.3),0,between(1.7,3.91));
    const weight=pass(start[1]);
    if (weight<.036) continue;
    start[1]=.038;
    const kick=between(.85,4.83), life=2*kick/9.81;
    const lateral=s*between(2.08,12.4), wind=between(3.7,15.87);
    const spin=between(-13,13), radius=between(.037,.119);
    const stone=mul([.392,.283,.176],between(.19,1.49));
    const streak=i%3===0;
    const point=dt=>add(start,pose.offset(lateral*dt,kick*dt-4.905*dt*dt,wind*dt));
    world.track(6,streak?'beam':'sprite',birth,birth+life,8,(t,u)=>{
      const dt=t-birth;
      const c=mul(stone,.86+.83*max(0,sin(spin*u))**6);
      return {p:point(dt),q:point(max(0,dt-.026)),
        s:streak?[radius*.79,radius*.23,1]:[radius,radius*.66,1],
        frame:streak?15:14,r:[0,0,u*spin],c,
        a:weight*smooth(0,.096,u)*smooth(1,.57,u)};
    });
  }
}
textures();
world.save();
