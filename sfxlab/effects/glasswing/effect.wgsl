// The body sits along local Y. Each pair of wings pivots about the same
// brass pin but sweeps with a different phase; backfaces use the same ribs.
fn insect(p:vec3f) -> vec2f {
    let y=p.y;
    let q=vec3f(abs(p.x),p.y,p.z);
    let body=length(p*vec3f(1.0,0.62,1.0))-0.055;
    let head=length(p-vec3f(0,0.119,0))-0.049;
    let pin=length(vec3f(q.x-0.048,abs(y)-0.033,q.z))-0.024;
    let gem=length(q-vec3f(0.031,0.13,0.028))-0.032;
    let antenna=fxRod(q,vec3f(0.025,0.145,0.001),vec3f(0.072,0.221,0.029))-0.003;
    let bead=length(q-vec3f(0.072,0.221,0.029))-0.007;
    let radius=length(p.xz);
    let tail=max(abs(y+0.219)-0.157,radius-0.031-0.042*y);
    var hit=vec2f(min(min(body*0.86,head),tail),1);
    let joint=clamp(round((-y-0.087)/0.039),0.0,7.0);
    let spine=length(vec2f(radius-0.026+joint*0.0016,y+0.088+0.039*joint))-0.007;
    let thorax=length(vec2f(radius-0.047,abs(y)-0.046))-0.008;
    let metal=min(min(spine,thorax),min(pin,antenna));
    if metal<hit.x { hit=vec2f(metal,2); }
    let tip=length(vec3f(p.x,(p.y+0.374)*0.65,p.z))-0.019;
    let eyes=min(min(gem,bead),tip);
    if eyes<hit.x {hit=vec2f(eyes,3);}
    return hit;
}

fn shade(ro:vec3f,rd:vec3f,t:f32) -> vec3f {
    let yaw=fxRotate(0.42*sin(1.6*t));
    let tilt=fxRotate(-0.44+0.18*cos(1.7*t));
    let roll=fxRotate(0.18+0.25*sin(1.11*t));
    let point=(ro-fxCenter-vec3f(0.018*cos(t*2.9),0.042+0.035*sin(2.4*t),0))*1.087;
    let ax=yaw*point.xz;
    let bx=yaw*rd.xz;
    let A=tilt*vec2f(point.y,ax.y);
    let B=tilt*vec2f(rd.y,bx.y);
    let o=vec3f(roll*vec2f(ax.x,A.x),A.y);
    let d=vec3f(roll*vec2f(bx.x,B.x),B.y);
    let bound=boxRange(o,d,vec3f(-0.09,-0.41,-0.09),vec3f(0.09,0.24,0.092));
    var dist=bound.x;
    var limit=50.0;
    let jade=vec3f(0.08,0.96,0.73);
    let copper=vec3f(1.0,0.53,0.19);
    var col=fxFloor(ro,rd,vec3f(0.03,0.12,0.15),0.31);
    for(var i=0;i<79 && dist<bound.y;i++) {
        let p=o+d*dist;
        let hit=insect(p);
        if hit.x<0.00042 {
            let e=vec2f(0.00059,-0.00059);
            let n=normalize(e.xyy*insect(p+e.xyy).x+e.yxy*insect(p+e.yxy).x
                     +e.yyx*insect(p+e.yyx).x+e.xxx*insect(p+e.xxx).x);
            let enamel=vec3f(0.027,0.24,0.31);
            col=fxBrass(n,d,select(enamel,copper,hit.y==2.0));
            let cell=abs(sin(16.0*n.x)*cos(n.y*13));
            if hit.y>2.5 {col=jade*(0.54+0.35*cell)+vec3f(0.18,0.21,0.19)*pow(max(0.0,-dot(n,d)),4);}
            if hit.y<1.5 && abs(p.y)<0.041 {
                let crest=abs(abs(p.y)+0.79*abs(p.x)-0.029);
                col+=copper*fxGlow(crest,0.0014)+jade*fxGlow(length(p.xy),0.007);
            }
            if hit.y<1.5 && p.y< -0.058 {
                let trace=abs(abs(p.x)-0.003);
                col+=jade*fxGlow(trace,0.0017)*(0.47+0.43*sin(54*p.y+11*t));
            }
            limit=dist;
            break;
        }
        dist+=hit.x*0.79;
    }
    for(var k=0;k<4;k++) {
        let signX=select(-1.0,1.0,k%2==0);
        let pair=f32(k/2);
        let twist=0.16+0.62*sin(12.7*t+pair*1.01);
        let normal=vec3f(-signX*sin(twist),0,cos(twist));
        let origin=vec3f(signX*0.046,0.033-pair*0.066,0);
        let plane=fxPlane(o-origin,d,normal,0);
        if plane<=0.0 || plane>limit {continue;}
        let pos=o+d*plane-origin;
        let span=mix(0.375,0.309,pair);
        let x=signX*pos.x/cos(twist)/span;
        if x<0 || x>1 {continue;}
        let bow=0.046*sin(x*3.14159);
        let axis=x*mix(0.132,-0.092,pair)+bow*(1.0-1.21*pair);
        let halfWidth=(0.012+0.086*x)*sqrt(max(0.0,1.0-(2.0*x-1.0)*(2.0*x-1.0)));
        let y=pos.y-axis;
        let edge=halfWidth-abs(y);
        if edge<0.0 {continue;}
        let wave=sin(11*x-3*t+pair*1.93);
        let radial=abs(y-0.002);
        let vein=abs(fract(12.0*x-13.0*abs(y)+0.5)-0.5)*0.031;
        let mesh=min(min(edge,radial),vein);
        let iridescent=mix(vec3f(0.19,0.23,0.8),jade,0.58+0.40*wave);
        let gleam=pow(1.0-clamp(abs(dot(d,normal)),0.0,1.0),3.0);
        col=col*0.40+iridescent*(0.52+0.32*gleam+0.14*wave);
        col=mix(col,copper*(0.94+0.23*wave),1.0-smoothstep(0.00045,0.0018,mesh));
        col+=vec3f(0.69,0.83,0.96)*fxGlow(edge,0.0016)*0.43;
        limit=plane;
    }
    let tip=vec3f(0,-0.368,0)-o;
    if dot(tip,d)<limit+0.026 {col+=jade*fxStar(tip,d,0.012)*0.72;}
    for(var i=0;i<40;i++) {
        let j=f32(i);
        let age=fract(0.54*t+j*0.618);
        let phase=age*5.74+fxTau*hash21(vec2f(j,8.5));
        let xy=fxPolar(phase)*(0.083+0.28*age);
        let delta=vec3f(xy.x,0.155-0.53*age,xy.y)-o;
        if dot(delta,d)<limit {
            col+=mix(copper,jade,age)*sin(3.14159*age)*fxStar(delta,d,0.0018+0.0017*hash21(vec2f(j,1)));
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
