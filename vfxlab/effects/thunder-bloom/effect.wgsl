const ember=vec3f(1.0,0.37,0.047);
const plum=vec3f(0.74,0.097,0.81);
const gold=vec3f(1,0.84,0.27);

fn blossom(k:f32,u:f32,v:f32,t:f32,inner:bool)->vec3f {
    let size=select(1.0,0.628,inner);
    let swing=0.5+0.5*cos(t*2.73+0.72*cos(k*2.5));
    let opening=0.71+0.31*swing;
    let angle=k*fxTau/select(11.0,7.0,inner)+t*select(0.27,-0.43,inner);
    let curve=pow(max(0.0,sin(3.14159*u)),0.68);
    let x=(0.04+0.303*u*opening)*size;
    let y=0.084*curve*size+u*u*(0.066+0.218*(1.0-opening))+select(0.0,0.069*u,inner);
    let q=fxRotate(angle+0.33*u)*vec2f(x,0.066*v*curve*size);
    return vec3f(q.x,y-0.036*curve*abs(v),q.y);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let rot=fxRotate(1.18+0.31*sin(time*1.08));
    let base=ro-vec3f(0,0.303,0);
    let o=vec3f(base.x,rot*base.yz);
    let d=vec3f(rd.x,rot*rd.yz);
    var col=fxFloor(ro,rd,vec3f(0.18,0.071,0.088),0.33);
    var outer=vec3f(0);
    for(var j=0;j<18;j++){
        let inner=j>=11;
        let k=select(f32(j),f32(j-11),inner);
        let dye=select(mix(plum,ember,0.42+0.36*cos(k*1.713)),gold,inner);
        let beat=0.52+0.46*sin(time*4.34+k*0.96);
        let tip=blossom(k,1.0,0.0,time,inner);
        col+=dye*fxStar(tip-o,d,0.0047)*beat;
        var near=1.0;
        var vein=1.0;
        var branch=1.0;
        for(var s=0;s<2;s++){
            let side=2.0*f32(s)-1.0;
            var prior=blossom(k,0.0,0.0,time,inner);
            var last=prior;
            for(var n=1;n<=17;n++){
                let u=f32(n)/17.0;
                let r=vec3f(f32(j),time*7.28,f32(n));
                let curl=sin(3.14159*u)*(noise3(r)-0.5);
                let p=blossom(k,u,side,time,inner);
                near=min(near,fxTrail(o,d,prior,p).x);
                if s==0 {
                    let q=blossom(k,u,curl*0.83,time,inner);
                    vein=min(vein,fxTrail(o,d,last,q).x);
                    last=q;
                }
                if n>3 && n<17 && n%3==0 {
                    let q=blossom(k,u-0.096,0.0,time,inner);
                    let f=mix(q,p,0.51)+0.019*vec3f(curl,-curl,curl);
                    branch=min(branch,min(fxTrail(o,d,q,f).x,fxTrail(o,d,f,p).x));
                }
                prior=p;
            }
        }
        let light=dye*(0.57+0.38*beat)*select(1.0,0.71,inner);
        outer+=light*(fxGlow(near,0.0022)+0.18*fxGlow(near,0.009));
        outer+=gold*(0.12+0.27*beat)*fxGlow(vein,0.0019);
        outer+=light*fxGlow(branch,0.00138)*0.57;
    }
    col+=outer/(vec3f(1)+0.58*outer);
    for(var j=0;j<12;j++){
        let k=f32(j);
        let r=0.013+0.058*hash21(vec2f(k,0.79));
        let q=fxPolar(k*2.4+time*1.36)*r;
        let p=vec3f(q.x,0.149+0.047*sin(k*1.72+time*2.4),q.y);
        let s=fxTrail(o,d,vec3f(0),p);
        col+=gold*fxGlow(s.x,0.0017)*s.y*0.37;
        col+=mix(gold,plum,r*6.1)*fxStar(p-o,d,0.0047);
    }
    for(var j=0;j<81;j++){
        let k=f32(j);
        let h=fract(0.74*time+hash21(vec2f(k,4.21)));
        let q=fxPolar(k*2.41+h*0.77)*(0.047+0.285*hash21(vec2f(8,k)));
        let p=vec3f(q.x,-0.054+0.373*h,q.y);
        let hue=mix(plum,gold,hash21(vec2f(k,0.19)));
        col+=hue*fxStar(p-o,d,0.0019)*sin(h*3.14159);
    }
    let charge=fxRay(-o,d);
    let seed=fxBall(o,d,0.045);
    if seed.x<seed.y {
        let n=normalize(o+d*seed.x);
        let stone=fxBrass(n,d,vec3f(0.12,0.19,0.39));
        col=stone+plum*0.46+gold*fxGlow(charge-0.032,0.0029);
    }
    col+=plum*fxStar(-o,d,0.0073);
    return col;
}
