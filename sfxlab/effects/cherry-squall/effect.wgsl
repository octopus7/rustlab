// One branch, five twigs and their blossoms sway at different amplitudes.
// Cast petals rotate around their own axes as a gust carries them away.
fn twigs(f:f32, t:f32) -> vec3f {
    let side=cos(f*2.5);
    return vec3f(-0.278+0.094*f,0.429+0.103*side+0.022*sin(3.61*t+f),0.173*sin(f*2.43));
}

fn limb(p:vec3f,t:f32)->f32{
    let a=vec3f(-0.235,0.012,-0.056);
    let b=vec3f(-0.253,0.282,-0.058);
    let c=vec3f(-0.108,0.321,0.032);
    let d=vec3f(0.148,0.433,0.012);
    let root=vec3f(-0.312,0.144,-0.051);
    var wood=fxRod(p,a,root)-0.050;
    wood=min(wood,fxRod(p,root,b)-0.041);
    wood=min(wood,fxRod(p,b,c)-0.029);
    let base=fxFold(p.xz-a.xz,5.0);
    let roots=fxRod(vec3f(base.x,p.y,base.y),vec3f(0,0.068,0),vec3f(0.137,0.007,0))
             -max(0.007,0.038-0.21*base.x);
    wood=min(wood,max(-p.y,roots));
    wood=min(wood,fxRod(p,c,d)-0.016);
    for (var i=0;i<6;i++){
        let f=f32(i);
        let origin=select(mix(b,c,f*0.50),mix(c,d,(f-2.0)*0.33),i>2);
        let knot=twigs(f,t);
        let mid=mix(origin,knot,0.47)+vec3f(0.020,-0.021,0);
        wood=min(wood,fxRod(p,origin,mid)-0.013);
        wood=min(wood,fxRod(p,mid,knot)-0.008);
    }
    return wood;
}

// Local basis and an analytic ray-plane intersection for the petal blade.
// A raised ridge along the midrib catches the light as the blade rolls.
fn blossomHit(ro:vec3f,rd:vec3f,pos:vec3f,n:vec3f,a:f32,scale:f32,cluster:bool)->vec4f{
    let u=normalize(cross(n,vec3f(0.35,0.86,0.18)));
    let v=cross(n,u);
    let distance=fxPlane(ro-pos,rd,n,0);
    if distance<0 {return vec4f(0,0,0,8);}
    let p=ro+rd*distance-pos;
    var q=fxRotate(a)*vec2f(dot(p,u),dot(p,v))/scale;
    let center=length(q);
    if cluster {
        q=fxFold(q,5.0).xy;
        q.x-=0.48;
    }
    let base=q;
    q.x+=max(0.0,0.111-abs(q.y)*0.86)*smoothstep(0.23,0.49,q.x);
    let border=length(vec2f(q.x*1.81,q.y*(3.3-1.4*q.x)));
    if border>1.0 {return vec4f(0,0,0,8);}
    let vein=pow(0.5+0.5*cos(42.0*base.y/(0.91+0.76*base.x)),6.0);
    let uv=0.32+0.57*base.x+0.33*border+0.12*sin(pos.y*71.0+a);
    var color=mix(vec3f(1.0,0.089,0.34),vec3f(1.0,0.90,0.86),uv);
    color+=vec3f(0.061,0.075,0.082)*vein;
    color*=0.63+0.34*abs(dot(n,normalize(vec3f(-0.67,0.71,0.41))))+0.19*base.y*n.x;
    if cluster && center<0.159 {
        color=vec3f(1.0,0.58,0.083)+0.49*vein;
    }
    return vec4f(color,distance);
}

fn branch(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let bounds=boxRange(ro,rd,vec3f(-0.427,0,-0.214),vec3f(0.214,0.601,0.22));
    var dist=bounds.x;
    var depth=9.0;
    var color=fxFloor(ro,rd,vec3f(0.15,0.044,0.084),0.34);
    for(var i=0;i<57 && dist<bounds.y;i++){
        let p=ro+rd*dist;
        let h=limb(p,t);
        if h<0.00053 {
            let e=vec2f(0.001,-0.001);
            let n=normalize(e.xyy*limb(p+e.xyy,t)+e.yyx*limb(p+e.yyx,t)
                  +e.yxy*limb(p+e.yxy,t)+e.xxx*limb(p+e.xxx,t));
            let key=0.23+max(0.0,dot(n,normalize(vec3f(-0.33,0.92,0.41))));
            let bark=fbm3(p*vec3f(197,58,103));
            color=mix(vec3f(0.14,0.047,0.075),vec3f(0.53,0.29,0.23),bark)*key;
            if p.y<0.075 {
                let moss=fbm3(p*49.0);
                color=mix(color,vec3f(0.31,0.43,0.16)*moss,smoothstep(0.18,0.35,moss-4.8*p.y));
            }
            color+=vec3f(0.72,0.31,0.39)*pow(clamp(1.0+dot(n,rd),0.0,1.0),2.0);
            depth=dist;
            break;
        }
        dist+=h*0.87;
    }
    var flare=0.0;
    for(var i=0;i<36;i++){
        let f=f32(i);
        let base=twigs(f32(i%6),t);
        let radial=fxPolar(f*2.37);
        let n=normalize(vec3f(radial.x,0.35+0.51*cos(f*0.83),radial.y));
        let pos=base+n*0.047;
        if fxRay(base-ro,rd)>0.140 {continue;}
        let stamen=fxTrail(ro,rd,base,pos);
        if stamen.x<0.0034 && stamen.z<depth {
            color=vec3f(0.31,0.32,0.071)*(0.55+0.44*stamen.y);
            depth=stamen.z;
        }
        let shot=blossomHit(ro,rd,pos,n,f+0.13*sin(2.7*t+f),0.046,true);
        if shot.w<depth && shot.w<7.0 {
            color=shot.rgb;
            depth=shot.w;
        }
        flare+=exp(-1000.0*pow(fxRay(pos-ro,rd),2.0));
    }
    for(var j=0;j<97;j++){
        let f=f32(j);
        let seed=hash21(vec2f(f,8.2));
        let age=fract(f*0.618034+t*(0.242+0.119*seed));
        let pole=twigs(f32(j%6),t);
        let end=vec3f(0.364,0.059+0.121*seed,0.24*sin(f*2.44));
        let arc=sin(3.14159*age);
        let spin=fxPolar(9.0*age+f*2.5);
        let p=mix(pole,end,age)+vec3f(0.042*spin.y,0.160*spin.x,0.139*spin.y)*arc;
        if fxRay(p-ro,rd)>0.079 {continue;}
        let n=normalize(vec3f(spin.y,0.78*sin(22.0*age+f),spin.x));
        let scale=(0.024+0.037*seed)*smoothstep(0.0,0.16,arc);
        if scale<0.0004 {continue;}
        let shot=blossomHit(ro,rd,p,n,age*7.41+f,scale,false);
        if shot.w<depth && shot.w<7.0 {color=shot.rgb;depth=shot.w;}
        if dot(p-ro,rd)<depth+0.054 {
            flare+=0.52*arc*fxStar(p-ro,rd,0.0024);
        }
    }
    for (var i=0;i<18;i++){
        let k=f32(i);
        let f=fract(k*0.066+0.41*t);
        let point=vec3f(-0.276+0.66*f,0.31+0.14*sin(6.28*f+0.19*t),0.17*cos(6.28*f+0.19*t));
        if dot(point-ro,rd)<depth {
            let paint=vec3f(0.94,0.56,0.12)*fxStar(point-ro,rd,0.0024);
            color+=paint*sin(3.14159*f)*0.71;
        }
    }
    return color+flare*vec3f(0.21,0.069,0.076);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let delta=(dpdx(rd)+dpdy(rd))*0.238;
    return 0.5*(branch(ro,normalize(rd+delta),time)+branch(ro,normalize(rd-delta),time));
}
