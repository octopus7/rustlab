fn oval(p: vec3f, r: vec3f) -> f32 {
    let q=p/r;
    let l=length(q);
    return l*(l-1.0)/max(0.001,length(q/r));
}

fn nearer(hit: vec2f, d: f32, material: f32) -> vec2f {
    return select(hit,vec2f(d,material),d<hit.x);
}

// Both fish inhabit one annular stream. Arc length is the anatomical X
// coordinate from nose to tail, radial displacement is the lateral bend.
fn swim(q: vec3f,t: f32) -> vec4f {
    let p=vec2f(abs(q.x),q.y*select(-1.0,1.0,q.x>=0.0));
    let arc=0.245*atan2(p.y,p.x);
    let stroke=4.5*t-12.0*arc+select(1.3,0.0,q.x>0);
    let r=length(q.xy)-0.246;
    let sway=(0.008+0.046*smoothstep(-0.08,0.29,arc))*sin(stroke);
    return vec4f(arc,r-sway,q.z-0.036*sin(t*1.98+arc*7.0+sign(q.x)),sign(q.x));
}

fn shape(p: vec3f,t: f32) -> vec2f {
    let c=swim(p,t);
    let v=vec3f(c.x,abs(c.y),c.z);
    let base=length(vec3f(min(v.x+0.116,0.0)*0.55,v.y,0.87*v.z));
    let taper=smoothstep(-0.12,0.17,v.x);
    let skin=max(base-0.075+0.058*taper,v.x-0.184);
    var h=vec2f(skin,1.0);
    let eye=length(v-vec3f(-0.168,0.060,0.031))-0.014;
    h=nearer(h,eye,2);
    let barbel=fxRod(v,vec3f(-0.218,0.040,-0.01),vec3f(-0.159,0.086,-0.024))-0.003;
    h=nearer(h,barbel,3);
    let flex=0.34+0.17*cos(5.1*t+1.8*c.w);
    let upper=vec3f(v.x,fxRotate(flex)*(v.yz-vec2f(0.072,0.0)));
    let fin=oval(vec3f(fxRotate(0.83)*(upper.xy-vec2f(-0.046,0.02)),upper.z),vec3f(0.032,0.087,0.009));
    h=nearer(h,fin,3);
    let tail=v-vec3f(0.165,0.0,0.0);
    let split=abs(tail.z)-tail.x*0.46;
    let fluke=max(-tail.x-0.016,length(vec2f(tail.y,0.34*split))-0.013+0.013*pow(clamp(tail.x/0.124,0.0,2.0),2.0));
    h=nearer(h,fluke,3);
    let sail=vec3f(v.x+0.016,v.y,v.z-0.048+v.x*0.21);
    h=nearer(h,oval(sail,vec3f(0.114,0.009,0.049)),3);
    return h;
}

fn surfaceNormal(p: vec3f, t: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    return normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
        e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
}

fn scene(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let tilt=fxRotate(0.53+0.17*sin(0.65*time));
    let turn=fxRotate(time*0.84-1.23);
    let e=ro-fxCenter-vec3f(0,0.037,0);
    let a=tilt*e.yz;
    let b=tilt*rd.yz;
    let o=vec3f(turn*vec2f(e.x,a.x),a.y);
    let d=vec3f(turn*vec2f(rd.x,b.x),b.y);
    let span=boxRange(o,d,vec3f(-0.43,-0.43,-0.18),vec3f(0.43,0.43,0.18));
    var col=fxFloor(ro,rd,vec3f(0.017,0.082,0.12),0.33);
    var t=span.x;
    var last=6.0;
    for(var i=0;i<155 && t<span.y;i++){
        let p=o+t*d;
        if abs(length(p.xy)-0.245)>0.19 {
            t+=max(0.003,abs(length(p.xy)-0.245)-0.17);
            continue;
        }
        let hit=shape(p,time);
        if hit.x<0.00045 {
            last=t;
            let q=swim(p,time);
            let n=surfaceNormal(p,time);
            let k=select(vec3f(0.043,0.36,0.72),vec3f(0.98,0.205,0.048),q.w>0.0);
            let lit=0.53+0.47*max(0.0,dot(n,normalize(vec3f(0.45,-0.2,0.86))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            if hit.y==1.0 {
                let dye=fbm3(q.xyz*16.0+vec3f(q.w,0,3.2));
                let marking=smoothstep(0.46,0.52,dye+0.027);
                let layers=vec2f(q.x*56.0,atan2(q.y,q.z)*4.77465);
                let tiles=fract(layers+vec2f(0.5*floor(layers.y),0))-0.5;
                let scale=fxGlow(tiles.x+0.98*tiles.y*tiles.y,0.058);
                col=mix(vec3f(0.96,0.91,0.81),k,marking)*lit;
                col+=vec3f(0.89,0.79,0.50)*scale*0.24*smoothstep(-0.135,-0.095,q.x);
                col+=0.14*fxBrass(n,d,vec3f(0.39,0.68,0.83));
            } else if hit.y==2.0 {
                let iris=length(vec2f(q.x+0.169,q.z-0.030));
                col=vec3f(0.02,0.024,0.046)+vec3f(1,0.69,0.20)*fxGlow(iris-0.010,0.002);
                col+=vec3f(0.90)*fxGlow(length(q.xz-vec2f(-0.172,0.034)),0.002);
            } else {
                let ray=sin(43.0*atan2(abs(q.z)+0.022,q.x-0.143)+2.3*time);
                col=mix(k,vec3f(1.0,0.88,0.67),0.46+0.31*ray)*lit;
            }
            col+=vec3f(0.43,0.83,0.96)*rim*0.68;
            break;
        }
        t+=max(0.0003,hit.x*0.43);
    }
    let depth=fxPlane(o,d,vec3f(0,0,1),-0.058);
    if depth>0.0 && depth<last {
        let q=(o+d*depth).xy;
        let r=length(q);
        let a0=atan2(q.y,q.x);
        let water=0.007*sin(14.0*a0+time*2.0);
        let wake=fxGlow(r-0.354+water,0.0026)+0.66*fxGlow(r-0.372-water,0.002);
        let petal=fxFold(fxRotate(-1.41*time)*q,8.0).xy;
        let u=vec2f(0.56*(petal.x-0.061),petal.y);
        let lotus=fxGlow(length(u)-0.022,0.0025)+fxGlow(r-0.12,0.0019);
        col+=vec3f(0.14,0.67,0.79)*(wake*0.42+exp(-22.0*r*r)*0.20);
        col+=vec3f(1.0,0.65,0.27)*lotus*0.76;
    }
    for(var j=0;j<42;j++){
        let f=f32(j);
        let life=fract(f*0.619+0.57*time);
        let a0=life*0.86+1.16+select(0.0,3.141593,j%2==0);
        let q=fxPolar(a0)*(0.247+0.064*sin(f*3.24));
        let offset=vec3f(q,0.13*life*cos(f))-o;
        if dot(offset,d)<last {
            col+=vec3f(0.4,0.85,0.98)*sin(life*3.141593)*fxGlow(fxRay(offset,d),0.0034);
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
