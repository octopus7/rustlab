// Floating pavises orbit a shared centre. Each plate is drawn in its
// own local frame, including its bevelled edges and chasing.
fn shieldTile(v:vec3f)->vec3f {
    let p=vec3f(abs(v.x),v.y,v.z);
    let cut=max(abs(p.y)-0.223,max(0.79*p.x-0.64*p.y-0.173,p.x-0.107));
    let front=p.z-0.024+0.22*p.x;
    let shape=max(cut,max(front,-p.z-0.022));
    let bevel=max(0.0,0.010+cut)+max(0.0,0.010+front)-0.016;
    return vec3f(max(shape,bevel*0.70),cut,front);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let tide=0.5+0.5*sin(2.5*time);
    let cold=vec3f(0.22,0.84,1.12);
    let warm=vec3f(0.94,0.55,0.18);
    var limit=select(10.0,-ro.y/min(rd.y,-0.0001),rd.y<0.0);
    let floorPos=ro+limit*rd;
    let r=length(floorPos.xz);
    let theta=atan2(floorPos.x,floorPos.z);
    let seal=exp(-280.0*abs(r-0.32))+exp(-210.0*abs(r-0.405))*0.47;
    var col=studio(rd)+cold*(seal*(0.28+0.19*sin(42.0*theta+time*3.6))
        +0.23*exp(-31.0*r*r)+0.2*exp(-100.0*(r-0.34)*(r-0.34))*fbm3(floorPos*38.0));
    for(var i=0;i<8;i++) {
        let id=f32(i);
        let angle=id*0.78539816+time*0.48-0.83;
        let outward=vec3f(sin(angle),0,cos(angle));
        let right=vec3f(cos(angle),0,-sin(angle));
        let space=mat3x3f(right,vec3f(0,1,0),outward);
        let beat=0.5+0.5*cos(time*2.72+id*1.570796);
        let radius=0.319+0.028*beat;
        let base=vec3f(0,0.305+0.049*beat,0)+outward*radius;
        let a=(ro-base)*space;
        let d=rd*space;
        let span=boxRange(a,d,vec3f(-0.11,-0.225,-0.026),vec3f(0.11,0.225,0.027));
        var t=span.x;
        for(var k=0;k<29&&t<min(limit,span.y);k++) {
            let v=a+d*t;
            let sdf=shieldTile(v);
            if(sdf.x>0.00034){t+=sdf.x*0.86;continue;}
            let e=vec2f(0.001,-0.001);
            let n=normalize(e.xyy*shieldTile(v+e.xyy).x+e.yyx*shieldTile(v+e.yyx).x
                +e.yxy*shieldTile(v+e.yxy).x+e.xxx*shieldTile(v+e.xxx).x);
            let normal=space*n;
            let glint=pow(max(0.0,dot(reflect(rd,normal),normalize(vec3f(-0.8,0.2,0.45)))),8.0);
            let lambert=max(0.0,dot(normal,normalize(vec3f(-0.57,0.9,0.3))));
            let grain=fbm3(v*40.0+vec3f(id));
            let stone=vec3f(0.036,0.052,0.092)+vec3f(0.11,0.155,0.194)*(lambert+grain*0.41+1.4*glint);
            let copper=warm*(0.42+0.53*lambert+1.07*glint+0.13*grain);
            let bevel=abs(sdf.y+0.014);
            let diamond=abs(v.x)+0.51*abs(v.y-0.047);
            let line=min(min(abs(diamond-0.055),bevel),abs(abs(v.y-0.042)+0.73*abs(v.x)-0.136));
            let gold=1.0-smoothstep(0.00155,0.0044,line);
            let strip=abs(abs(v.x)-0.048)+0.38*abs(v.y+0.039);
            let rune=min(abs(diamond-0.033), max(abs(v.x)-0.001,abs(v.y+0.079)-0.099));
            let inlay=min(min(rune,abs(strip-0.014)),abs(sdf.y+0.004));
            let rivet=length(vec2f(abs(v.x)-0.073,abs(v.y-0.011)-0.176));
            let light=clamp(1.0-smoothstep(0.001,0.003,inlay)+0.25*exp(-105.0*max(inlay,0.0)),0.0,1.5);
            col=mix(stone,copper,gold)+cold*(light*(0.46+beat)+0.085*exp(-155.0*diamond*diamond));
            col+=mix(warm,cold,beat)*exp(-16100.0*rivet*rivet)*0.94;
            if(abs(n.z)<0.4){col=copper*(0.38+0.36*grain)+cold*0.21*exp(-138.0*abs(v.z+0.014));}
            limit=t;
            break;
        }
    }
    // Draw the dome behind the front plates. Both roots contribute.
    let c=ro-vec3f(0,0.343,0);
    let b=dot(c,rd);
    let delta=c-b*rd;
    let dist=length(delta);
    let radius=0.319+0.017*tide;
    if(dist<radius){
        let gap=sqrt(max(0.0,radius*radius-dot(delta,delta)));
        for(var j=0;j<2;j++){
            let t= -b+select(gap,-gap,j==1);
            if(t>limit||t<0.0){continue;}
            let p=(c+t*rd)/radius;
            let edge=pow(clamp(1.0-abs(dot(rd,p)),0.0,1.0),2.1);
            let arc=exp(-60.0*abs(p.y-sin(time*2.57)*0.9));
            let bands=sin(29.0*p.y+time*2.6)*0.5+0.5;
            let field=noise3(p*6.7+vec3f(0,time*0.72,0));
            col+=cold*(0.039+edge*0.71+0.46*arc+0.16*field*bands)+vec3f(0.056,0.019,0.08);
        }
    }
    if(-b<limit){col+=cold*exp(-dist*dist*39.0)*(0.33+0.50*tide);}
    return col;
}
