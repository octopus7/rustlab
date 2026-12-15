import { filteredPng as png, smooth, noise, fbm, clamp } from '../../tools/texture.mjs';
import { stations } from './airframe.mjs';
import { mix } from './flight.mjs';

const { abs, max, min, hypot, exp, sin, cos, floor, PI } = Math;
const file = name => new URL(name, import.meta.url);
const ivory=[.902,.867,.78], red=[.985,.079,.013], gold=[1,.47,.038];
const ink=[.014,.034,.072], black=[.005,.012,.022], metal=[.216,.286,.332];
const white=[.99,.97,.92];
const frac=x=>x-floor(x);
const box=(x,y,w,h,r=0)=>max(abs(x)-w,abs(y)-h,(abs(x)-w+abs(y)-h+r)*.707);

// Hand-drawn stencil and split-chevron pennant. Use physical z to compensate
// for the changing chord so the graphics do not shear across panel breaks.
function marking(x,z,starboard) {
  const y=(z-.08-.79*(x-2.82))/.78;
  if (y<0 || y>1) return false;
  const u=x-2.826+.22*(y-.5);
  if (starboard) {
    const zero=box(u+.348,y-.5,.297,.5,.124)<0
      && box(u+.348,y-.5,.106,.323,.042)>0 && (y<.41||y>.49||u>-.335);
    const seven=u>.021 && u<.584 && (y<.184||abs(u-.554+.4*y)<.108);
    return zero||seven;
  }
  const a=abs(u);
  return (a<.749 && abs(y-.17-.47*a)<.141)
    || (a<.482 && abs(y-.569-.47*a)<.091)
    || (a<.152 && y>.83+a*.4);
}
function wing(u,v) {
  const x=abs(u-.5)*10.6;
  const chord=(v-.012)/.976;
  let k=1;
  while (k<stations.length-1 && x>stations[k][0]) ++k;
  const a=stations[k-1], b=stations[k], d=(x-a[0])/(b[0]-a[0]);
  const front=mix(a[2],b[2],d), back=mix(a[3],b[3],d);
  const z=mix(front,back,chord);
  let col=ivory;
  const stripe=x+.59*chord;
  if (stripe>4.01) col=red;
  if (stripe>4.967) col=ink;
  if (stripe>5.284) col=ivory;
  if (stripe>5.442) col=red;
  if (abs(stripe-3.94)<.038) col=red;
  if (x<1.9 || chord>.804) col=ink;
  if (chord>.824 && chord<.95 && x>2.26 && x<4.55)
    col=stripe>4.01?red:metal;
  if (chord<.203) col=red;
  if (chord<.116) col=gold;
  if (chord<.094) col=ink;
  if (chord<.022 || chord>.964) col=metal;
  if (abs(stripe-4.683)<.041 || abs(stripe-4.81)<.041) col=white;
  if (x>2.02&&x<3.66&&marking(x,z,u>.5)) col=ink;
  // Inspection hatches, access seams, fasteners, flush vents and safety bars.
  const cover=box(x-2.228,z+.691,.155,.221,.054);
  if (cover<0) col=metal;
  if (cover<-.032) col=ink;
  if (cover<-.048 && frac(z*12.5)>.53) col=black;
  if (abs(x-3.809)<.072 && chord>.239 && chord<.48)
    col=frac(chord*20)>.32?gold:ink;
  if (abs(x-2.527)<.25 && abs(z-1.189)<.022) col=red;
  if (abs(x-2.876)<.046 && abs(z-1.189)<.022) col=gold;
  const joint=min(abs(x-2.008),abs(x-3.614),abs(x-4.426),abs(x-4.96),
    abs(chord-.806)*(back-front),abs(chord-.087)*(back-front));
  const score=min(abs(chord-.692)*(back-front),abs(x-3.34));
  const bolt=hypot(joint-.028,(frac(z*6)-.5)/6)<.007;
  let shade=(1-.787*smooth(.012,.003,joint))*(1-.26*smooth(.009,0,score));
  if (bolt) shade*=.36;
  if (u<.004 || u>.996 || v<.004 || v>.996) col=ink;
  const grain=.59*noise(u,v,432,64)+.41*noise(u,v,68,73);
  shade*=.923+.154*grain;
  return [col[0]*shade,col[1]*shade,col[2]*shade,grain];
}

// Bake a reusable soft silhouette of the glider. Two contact radii let the
// sharp umbra recede above the ground while retaining a diffuse penumbra.
function silhouette(x,z) {
  x=abs(x);
  let k=1;
  while(k<stations.length-1 && x>stations[k][0]) ++k;
  const a=stations[k-1], b=stations[k];
  const chord=clamp((x-a[0])/(b[0]-a[0]));
  const wing=max((mix(a[2],b[2],chord)-z)*.73,z-mix(a[3],b[3],chord),x-5.15);
  const nose=max(x-.77, x-.291*(z+4.56), x+.344*(z-2.65));
  const pod=box(x-1.49,z,.493,2.34,.239);
  return min(wing,nose,pod);
}

// Single-channel optical masks are kept straight-alpha. Every tile has an
// empty border, including the long-axis beams (slightly overlapped in flight).
function atlas(u,v) {
  const frame=floor(u*4)+4*floor(v*4);
  let x=frac(u*4), y=frac(v*4);
  const dx=x*2-1, dy=y*2-1, r=hypot(dx,dy);
  // Ribbon ends overlap by 4.4% in beam space. Matching their smoothstep
  // ramps keeps the radiance constant at the joints, even on a close pass.
  const gutter=frame===2||frame===3
    ? smooth(.008,.040,min(x,1-x))*smooth(.984,.957,abs(dy))
    : smooth(.984,.957,max(abs(dx),abs(dy)));
  let alpha=0, tint=1;
  switch (frame) {
    case 0: alpha=exp(-6*r*r)*smooth(1,.64,r); break; // broad halos
    case 1: alpha=(exp(-24*r*r)+.5*exp(-6*r))*smooth(.98,.61,r); break;
    case 2: alpha=(.46*exp(-8*dy*dy)+.54*exp(-108*dy*dy))*smooth(.986,.64,abs(dy)); break;
    case 3: { // split filament
      const h=dy+.085*sin(2*PI*x)+.05*sin(6*PI*x);
      alpha=.68*exp(-39*h*h)+.29*exp(-109*(h-.358)**2);
      break;
    }
    case 4: // Exhaust core. The nozzle end of the beam is x=0.
    case 5: {
      const q=(.73+.27*cos(11*PI*x))*exp(-2.1*x);
      const ripple=fbm(x,.5+.6*dy,6,4,21);
      const centre=.137*x*(ripple-.49);
      const h=(dy-centre)/(.84+x*.156);
      alpha=smooth(.976,.46,x)*(frame===4
        ? exp(-9*h*h)*(.53+q)*(.7+.69*ripple)
        : exp(-4*h*h)*(.74+.54*ripple)*(.94-.62*x));
      break;
    }
    case 6: // lens streak, short and narrow
      alpha=exp(-3.3*abs(dx))*(.93*exp(-95*dy*dy)+.3*exp(-8*dy*dy));
      break;
    case 7:
      alpha=smooth(1,.54,r)*(.72+.28*exp(-3*r*r));
      break;
    case 8: case 9: case 10: case 11: {
      const seed=53*frame;
      const warp=fbm(x,y,3,4,seed)-.5;
      const n=fbm(x+warp*.23,y-warp*.211,5,6,seed+1);
      const g=fbm(x,y,11,4,seed+2);
      const d=r-.6*(n-.46)-.24*(g-.55)-.16*warp;
      alpha=smooth(.95,.45,r)*smooth(.94,.18,d)*(.36+1.17*n);
      tint=.6+.39*n+.25*max(0,-dy)+.13*g;
      break;
    }
    case 12: case 13: {
      const d=silhouette(dx*6.76,dy*5.68-.77);
      alpha=frame===12?smooth(.23,-.16,d):smooth(1.26,-.52,d);
      break;
    }
    case 14: {
      const k=abs(dx+.11*dy);
      alpha=smooth(.91,.73,r)*smooth(.89,.74,k+dy*.317)*smooth(.90,.72,-dy+.64*dx);
      tint=.53+.37*smooth(.1,-.11,.39*dx+dy);
      break;
    }
    case 15: alpha=exp(-5.7*dy*dy)*smooth(1,.12,abs(dx));break;
  }
  return [tint,tint,tint,gutter*alpha];
}
export function textures() {
  png(file('surface.png'),1536,1536,wing);
  png(file('sprite.png'),1024,1024,atlas);
}
