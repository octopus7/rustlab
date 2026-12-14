const dawn=vec3f(1.0,0.56,0.13);
const scarlet=vec3f(0.99,0.082,0.019);
const flash=vec3f(0.98,0.91,0.69);

fn beam(o:vec3f,d:vec3f,a:vec3f,b:vec3f,w:f32)->f32 {
    let dist=fxTrail(o,d,a,b);
    return fxGlow(dist.x,w*(0.57+0.43*sin(3.14159*dist.y)));
}

fn signet(o:vec3f,d:vec3f,time:f32,draw:f32,power:f32)->vec3f {
    var fire=vec3f(0);
    let foot=vec3f(0,-0.327,0);
    let crown=vec3f(0,0.24,0);
    let left=vec3f(-0.237,0,0);
    let right=vec3f(0.237,0,0);
    let down=smoothstep(0.0,0.54,draw);
    let across=smoothstep(0.25,0.89,draw);
    let slash=mix(crown,foot,down);
    let streak=mix(left,right,across);
    fire+=flash*beam(o,d,crown,slash,0.0037)*down;
    fire+=dawn*beam(o,d,crown,slash,0.013)*down*0.64;
    fire+=flash*beam(o,d,left,streak,0.0037)*across;
    fire+=dawn*beam(o,d,left,streak,0.012)*across*0.62;
    fire+=dawn*fxStar(slash-o,d,0.002+0.014*sin(3.14159*down));
    fire+=dawn*fxStar(streak-o,d,0.002+0.014*sin(3.14159*across));
    for(var j=0;j<4;j++){
        let a=f32(j)*1.570796;
        let v=fxPolar(a);
        let axis=vec3f(v,0);
        let side=vec3f(-v.y,v.x,0);
        let extend=select(0.238,0.327,j==3);
        let f=smoothstep(0.42,1.0,draw);
        let h=axis*extend;
        for(var m=0;m<2;m++){
            let s=select(1.0,-1.0,m==1);
            let base=0.038*axis+side*s*0.038;
            let taper=h-axis*0.087+s*side*0.017;
            let barb=h-axis*0.035+s*side*0.051;
            let shaft=h-axis*0.067+s*side*0.032;
            let inner=h-axis*0.055+s*side*0.012;
            let node=h+0.013*axis;
            fire+=f*scarlet*beam(o,d,base,taper,0.0057);
            fire+=f*dawn*beam(o,d,base,taper,0.0017);
            fire+=f*dawn*(beam(o,d,taper,barb,0.0026)+beam(o,d,barb,inner,0.0017));
            fire+=f*scarlet*(beam(o,d,shaft,node,0.003)+beam(o,d,shaft,barb,0.002));
            fire+=f*flash*beam(o,d,inner,node,0.0021);
        }
        let corner=(axis+side)*0.063;
        let tip=(axis+side)*(0.107+0.016*cos(time*3.1));
        fire+=dawn*beam(o,d,corner,tip,0.0023)*f;
        fire+=scarlet*fxStar(tip-o,d,0.004)*f;
        for(var m=0;m<8;m++){
            let u=fract(f32(m)*0.618+0.73*time);
            let lift=side*(0.061*sin(2.4*f32(m))*u)+vec3f(0,0,0.132*cos(3.3*f32(m))*u);
            let end=h+0.065*axis*u+lift;
            let b=fxTrail(o,d,end,mix(end,h,0.42));
            fire+=dawn*fxGlow(b.x,0.0024)*power*(1.0-b.y)*sin(u*3.14159);
        }
    }
    return fire;
}
fn trace(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let r=fxRotate(0.54*sin(t*1.09));
    let a=r*ro.xz;
    let b=r*rd.xz;
    let angle=fxRotate(0.12*sin(2.0*t));
    let o=vec3f(angle*vec2f(a.x,ro.y-0.36),a.y);
    let d=vec3f(angle*vec2f(b.x,rd.y),b.y);
    let phase=fract(t/3.9);
    let draw=smoothstep(0.0,0.325,phase);
    let fade=1.0-smoothstep(0.74,0.996,phase);
    let power=smoothstep(0.17,0.33,phase)*(1.0-smoothstep(0.42,0.8,phase));
    var col=fxFloor(ro,rd,scarlet*0.15*fade,0.29);
    col+=signet(o,d,t,draw,power)*fade;
    let pulse=smoothstep(0.29,0.88,phase);
    for(var j=0;j<3;j++){
        let u=f32(j)/3.0;
        let z=(pulse-u)*0.336;
        let depth=fxPlane(o,d,vec3f(0,0,1),z);
        if depth>0.0 && z>=0.0 {
            let q=(o+d*depth).xy;
            let r=length(q);
            let f=fxFold(fxRotate(t*0.46)*q,16.0);
            let arc=abs(abs(r-0.168)-0.011);
            let diamond=abs(abs(f.x-0.184)*0.67+abs(f.y)-0.015);
            let line=min(arc,diamond);
            let intensity=sin(3.14159*(pulse-u))*fade;
            col+=mix(scarlet,dawn,u)*fxGlow(line,0.0022)*intensity;
        }
    }
    let yaw=vec3f(0.42*sin(t*1.21),0.36*cos(1.3*t),1.0);
    let normal=normalize(yaw);
    let x=normalize(cross(vec3f(0,1,0),normal));
    let y=cross(normal,x);
    let back=fxPlane(o,d,normal,-0.067);
    if back>0.0 {
        let p=o+d*back;
        let uv=vec2f(dot(p,x),dot(p,y));
        let f=fxFold(fxRotate(-0.32*t)*uv,24.0);
        let dotMark=length(f.xy-vec2f(0.217,0.0))-0.005;
        let outer=abs(length(uv)-0.232);
        let bit=max(abs(f.y)-0.0013,abs(f.x-0.228)-0.012);
        let weight=0.16+0.49*(1.0-draw*fade);
        col+=scarlet*weight*fxGlow(min(abs(dotMark),min(outer,max(0.0,bit))),0.0019);
    }
    col+=dawn*fxStar(-o,d,0.016+0.009*power)*(0.17+0.67*power);
    return col;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let delta=(dpdx(rd)-dpdy(rd))*0.22;
    return 0.5*(trace(ro,normalize(rd+delta),time)+trace(ro,normalize(rd-delta),time));
}
