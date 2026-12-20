// A seamless cylindrical matte. March from the caldera rim to the far peaks.
// Each column stores the visible strata with light, scree and aerial perspective.
import {filteredPng as png, fbm, noise, clamp, smooth} from './texture.mjs';
import {mkdirSync} from 'node:fs';
const stage=new URL('../stage/',import.meta.url);
mkdirSync(stage,{recursive:true});
const width=4096, height=384, PI=Math.PI;
const sky=new Float32Array(width*height*4), horizon=new Float32Array(width);
const peaks=(k,v,x)=>fbm(x,v,k,7,191);
const ridge=(u,v,p,n)=>1-Math.abs(fbm(u,v,p,6,n)-0.5)*2;
const ring=new Float32Array(width), prev=ring.slice();
const sun=-1.012;
for(let y=0;y<420;y++){
  const v=y/420;
  const slope=(0.1+v*0.9)*0.26;
  for(let x=0;x<width;x++){
    const u=x/width, t=v*0.045;
    const warp=(fbm(u,t,44,5,317)-0.5)*0.006;
    const m=(peaks(18,t*1.48,u+warp)*0.70+peaks(65,t,u)*0.30);
    const cliffs=smooth(0.24,0.69,m)*0.56+0.04;
    const strata=ridge(u*1.,t+warp,35,229)*0.23 + ridge(u+warp,t,181,7)*0.18;
    const level=slope*(cliffs+(strata-0.17)*smooth(0.0,0.7,m)) - 0.026 - 0.036*(1-smooth(0,0.105,v));
    ring[x]=level*height/0.225;
  }
  if(y===0)prev.set(ring);
  for(let x=0;x<width;x++){
    const peak=ring[x], old=horizon[x];
    if(peak<=old)continue;
    const da=2*PI*(x/width-0.5)-sun;
    const side=Math.sin(da), back=Math.cos(da);
    const dx=(ring[(x+1)%width]-ring[(x+width-1)%width])*0.29;
    const dz=(peak-prev[x])*2.6;
    const diffuse=clamp((0.42 + dx*side-dz*back)/Math.hypot(1,dx,dz));
    const air=smooth(0.,1.,v)*0.73 + 0.12;
    for(let i=Math.floor(old);i<Math.ceil(peak)&&i<height;i++){
      const depth=(height-1-i)*width*4+x*4;
      const shade=diffuse*(0.4+0.6*noise(x/width,i/width,1113,87));
      const dust=Math.pow(clamp(1-i/height*3.8),2)*0.38;
      const cover=Math.min(peak,i+1)-Math.max(old,i);
      sky[depth]+=shade*cover;
      sky[depth+1]+=clamp(air+dust)*cover;
      sky[depth+2]+=clamp(0.1+v*0.9)*cover;
      sky[depth+3]+=cover;
    }
    horizon[x]=peak;
  }
  prev.set(ring);
}
png(new URL('range.png',stage),width,height,(u,v,x,y)=>{
  const i=(y*width+x)*4;
  return [sky[i],sky[i+1],sky[i+2],sky[i+3]];
});
// Wisps, optical depth and sun-facing gradients on an independent repeatable sheet.
const w=1024;
const clouds=new Float32Array(w*w);
for(let y=0;y<w;y++)for(let x=0;x<w;x++){
  let u=x/w,v=y/w;
  const b=fbm(u,v,6,7,49);
  const d=fbm(u,v,4,6,3)-0.5;
  const m=fbm(u+b*0.07,v+d*0.112,6,8,22);
  const detail=fbm(u*2,v*3+d*0.28,12,6,2);
  clouds[y*w+x]=m*0.7+b*0.13+detail*0.17;
}
const at=(x,y)=>clouds[((y+w)%w)*w+((x+w)%w)];
png(new URL('cirrus.png',stage),w,w,(u,v,x,y)=>{
  const val=at(x,y);
  return [val,clamp(0.5+6*(at(x-4,y-2)-val)),clamp(0.5+2.1*(at(x-15,y-8)-val)),fbm(u,v,12,5,8)];
});
