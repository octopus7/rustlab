// Wet, moving upper layer with pressure waves travelling toward the pit.
fn drift(p:vec2f,t:f32)->f32{
    let r=length(p);
    let a=atan2(p.y,p.x);
    let depression=0.127*exp(-49.0*r*r);
    let lip=0.027*exp(-157.0*(r-0.273)*(r-0.273));
    let spiral=sin(a*5.0+74.0*r+4.0*t)*0.011;
    let dune=(noise3(vec3f(p*15.0,0.89*t))-0.5)*0.028;
    return 0.136-depression+lip+spiral*smoothstep(0.02,0.10,r)+dune;
}

fn obelisk(p:vec3f,k:f32,t:f32)->vec3f{
    let phase=0.62*t+0.24+2.094395*k;
    let turn=fxRotate(-0.31*t+2.094395*k+0.44);
    let u=turn*p.xz;
    let center=0.186+0.028*cos(phase);
    let peak=0.382+0.252*sin(phase);
    let tilt=0.145+0.17*cos(phase+0.3);
    return vec3f(fxRotate(-tilt)*vec2f(u.x-center,p.y-0.166)-vec2f(0,peak-0.166),u.y);
}

fn shrine(p:vec3f,t:f32)->vec2f {
    let r=length(p.xz);
    let hill=drift(p.xz,t)*(1.0-smoothstep(0.258,0.415,r));
    let sand=max(p.y-hill,r-0.414);
    var result=vec2f(sand,0.0);
    for(var i=0;i<3;i++){
        let k=f32(i);
        let local=obelisk(p,k,t);
        let edge=max(abs(local.x),abs(local.z));
        let block=edge-0.042+0.075*local.y;
        let tip=local.y+1.46*edge;
        let steps=abs(abs(local.y+0.12)-0.021)-0.008;
        let bevel=(abs(local.x)+abs(local.z)-0.077+0.14*local.y)*0.72;
        let stone=max(max(block,0.54*tip),bevel);
        let band=max(edge-0.058,steps);
        let d=min(stone,band);
        if d<result.x {result=vec2f(d,k+1.0);}
    }
    return result;
}

fn sinkhole(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let zone=boxRange(ro,rd,vec3f(-0.43,0,-0.43),vec3f(0.43,0.67,0.43));
    let gold=vec3f(1.0,0.71,0.31);
    let ochre=vec3f(1.0,0.59,0.24);
    let blue=vec3f(0.07,0.85,1.0);
    var c=fxFloor(ro,rd,ochre*0.10,0.46);
    var l=zone.x;
    var limit=12.0;
    for(var i=0;i<140 && l<zone.y;i++){
        let p=ro+rd*l;
        let hit=shrine(p,t);
        if hit.x<0.00037 {
            limit=l;
            let e=vec2f(0.00092,-0.00092);
            let n=normalize(e.xyy*shrine(p+e.xyy,t).x+e.yyx*shrine(p+e.yyx,t).x
                +e.yxy*shrine(p+e.yxy,t).x+e.xxx*shrine(p+e.xxx,t).x);
            let mood=0.29+0.74*max(0.0,dot(n,normalize(vec3f(0.63,0.71,0.44))));
            let grain=noise3(p*284.0);
            let r=length(p.xz);
            if hit.y==0.0 {
                let uv=fxRotate(t*0.39+r*6.4)*p.xz;
                let pock=fbm3(vec3f(uv*36.0,3.15));
                let rings=0.5+0.5*sin(161.0*r+2.0*t+6.0*pock);
                let sand=ochre*mood*(0.49+0.38*grain+0.28*pock+0.12*rings);
                c=sand*(0.1+0.90*smoothstep(0.0,0.186,p.y));
                c+=blue*0.71*exp(-212.0*r*r);
                let tracery=abs(sin(2.0*atan2(p.z,p.x)+20.0*r+1.77*t));
                c+=gold*0.36*fxGlow(tracery,0.071)*smoothstep(0.003,0.11,p.y);
            } else {
                let q=obelisk(p,hit.y-1.0,t);
                let wave=sin(8.0*q.y+t*2.1);
                let patina=0.64+0.31*fbm3(q*83.0)+grain*0.21;
                c=vec3f(0.85,0.48,0.22)*patina*mood;
                if abs(abs(q.y+0.12)-0.021)<0.0083 || q.y> -0.068 {
                    c=fxBrass(n,rd,gold)*(0.8+grain*0.2);
                }
                if q.y< -0.15 {
                    let u=min(abs(q.x),abs(q.z));
                    let lane=abs(fract(q.y*13.0+0.33)-0.5)*0.07692;
                    let signet=select(abs(lane+u-0.021),abs(length(vec2f(lane,u))-0.018),sin(floor(q.y*13.0+0.33)*2.3)>0.03);
                    let mark=min(signet,abs(u-0.036));
                    c=mix(c,vec3f(0.062,0.099,0.17),1.0-smoothstep(0.001,0.005,mark));
                    c+=blue*fxGlow(mark,0.0019)*(0.68+0.32*wave);
                }
                c*=0.61+0.39*smoothstep(0.0,0.06,p.y-drift(p.xz,t));
            }
            break;
        }
        l+=hit.x*0.46;
    }
    // Loose grains thrown off the spinning lip.
    for(var j=0;j<72;j++){
        let k=f32(j);
        let phase=fract(1.3*t+k*0.618);
        let seed=hash21(vec2f(k,7.31));
        let s=fxPolar(k*1.78+0.9*phase)*(0.24+0.13*phase);
        let point=vec3f(s.x,0.127+(0.12+0.21*seed)*phase*(1.0-phase),s.y);
        let delta=point-ro;
        if dot(delta,rd)<limit {
            c+=ochre*0.81*fxGlow(fxRay(delta,rd),0.0018+0.0018*seed)*sin(3.14159*phase);
        }
    }
    for(var i=0;i<151;i++){
        let k=f32(i);
        let seed=hash21(vec2f(k,1.29));
        let u=fract(0.36*t+0.618*k);
        let q=fxPolar(5.1*u+fxTau*seed)*(0.39-0.36*u);
        let h=0.21+0.24*sin(3.14159*u)*hash21(vec2f(k,7.4))-0.14*u*u;
        let dotp=vec3f(q.x,h,q.y)-ro;
        if dot(dotp,rd)<limit {
            c+=mix(gold,blue,0.67*u)*fxGlow(fxRay(dotp,rd),0.0013+seed*0.0024)*sin(u*3.14159);
        }
    }
    return c;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let offset=0.224*(dpdx(rd)-dpdy(rd));
    return 0.5*(sinkhole(ro,normalize(rd+offset),time)+sinkhole(ro,normalize(rd-offset),time));
}
