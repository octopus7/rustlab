// Two leaping charge carriers. Each antenna ends in a physical bead,
// which also acts as an endpoint for the arc joining the pair.
fn center(k:f32,t:f32)->vec3f {
    let s=2.0*k-1.0;
    let phase=t*1.46+s*1.7;
    let radius=0.162+0.037*sin(2.0*t);
    return vec3f(s*radius,0.046+0.088*sin(2.15*t+s*0.76),0.106*cos(phase));
}

fn antenna(k:f32,t:f32)->vec3f {
    let s=2.0*k-1.0;
    return vec3f(-s*0.047,0.133+0.012*cos(4.7*t+k*5),0.012);
}

fn spirit(p:vec3f,k:f32,t:f32)->vec2f {
    let radius=0.086-0.023*k;
    let q=p*vec3f(1.0,0.94+0.079*sin(4.3*t),1.12);
    let r=length(q)-radius;
    let base=vec3f(0,radius-0.007,0);
    let top=antenna(k,t);
    let elbow=(base+top)*0.5+vec3f(0.017,0,0);
    let stalk=min(fxRod(p,base,elbow),fxRod(p,elbow,top))-0.003;
    let bead=length(p-top)-0.014;
    let h=clamp(-p.y/(radius*1.84),0.0,1.0);
    let tail=vec2f(0.032*cos(4*t+5*k+h*3.7),-0.079)*h*h;
    let taper=length(p.xz-tail)-radius*0.71*(1.0-h);
    let flame=max(taper,abs(p.y+radius*1.21)-radius*0.63)*0.67;
    let sm=clamp(0.5+0.5*(flame-r)/0.025,0.0,1.0);
    let shape=mix(flame,r,sm)-0.025*sm*(1.0-sm);
    let xz=fxRotate(-0.31*(k*2-1))*p.xz;
    let face=vec3f(abs(xz.x),p.y,xz.y);
    let finR=fxRotate(0.79+0.5*sin(12.0*t+3*k))*vec2f(face.x-radius+0.008,face.y-0.008);
    let fin=length(vec3f((finR.x-0.041)*0.31,finR.y,face.z+0.005))-0.017;
    let eye=length((face-vec3f(radius*0.34,radius*0.07,radius*0.79))*vec3f(1,0.57,0.62))-0.012;
    let pupil=length(face-vec3f(radius*0.34-0.003,radius*0.07+0.008,radius*0.79+0.013))-0.005;
    let blush=length((face-vec3f(radius*0.59,-radius*0.14,radius*0.71))*vec3f(0.56,1.0,1.0))-0.006;
    var result=vec2f(shape,1);
    if min(stalk,bead)<result.x {result=vec2f(min(stalk,bead),2);}
    if fin<result.x {result=vec2f(fin,3);}
    if eye<result.x {result=vec2f(eye,4);}
    if pupil<result.x {result=vec2f(pupil,5);}
    if blush<result.x {result=vec2f(blush,6);}
    return result;
}

fn spirits(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let eye=ro-fxCenter;
    var col=fxFloor(ro,rd,vec3f(0.061,0.072,0.11),0.31);
    var cutoff=20.0;
    var aura=vec3f(0);
    for(var j=0;j<2;j++){
        let k=f32(j);
        let o=eye-center(k,time);
        let tint=select(vec3f(0.21,0.51,1),vec3f(1,0.32,0.08),j==1);
        let box=fxBall(o,rd,0.315);
        var t=box.x;

        for(var i=0;i<80 && t<min(cutoff,box.y);i++) {
            let p=o+t*rd;
            let shape=spirit(p,k,time);
            if shape.x<0.00037 {
                let e=vec2f(0.00045,-0.00045);
                let n=normalize(e.xyy*spirit(p+e.xyy,k,time).x+e.yyx*spirit(p+e.yyx,k,time).x
                       +e.yxy*spirit(p+e.yxy,k,time).x+e.xxx*spirit(p+e.xxx,k,time).x);
                cutoff=t;
                let light=max(dot(n,normalize(vec3f(-0.61,0.87,0.54))),0.0);
                let rim=pow(1.0-clamp(-dot(rd,n),0.0,1.0),2.3);
                let glint=pow(max(dot(reflect(rd,n),normalize(vec3f(-0.74,0.81,0.21))),0.0),24.0);
                col=tint*(0.54+light*0.57)+vec3f(0.87,0.89,1)*(glint+rim*0.88+saturate(-p.y*14.0-0.8)*0.42);
                if shape.y==2.0 {col=vec3f(1.0,0.76,0.39);}
                if shape.y==3.0 {col=vec3f(0.72,0.87,1)*0.68+tint*(rim+light*0.34);}
                if shape.y==4.0 {col=vec3f(0.039,0.029,0.093)+vec3f(0.18,0.28,0.42)*(0.32+rim);}
                if shape.y==5.0 {col=vec3f(1.0);}
                if shape.y==6.0 {col=vec3f(1.0,0.55,0.5);}
                break;
            }
            t+=0.79*shape.x;
        }
        aura+=tint*(0.074*exp(-fxRay(o,rd)*9.0)+fxStar(antenna(k,time)-o,rd,0.0058));
        for(var n=0;n<19;n++){
            let f=f32(n);
            let age=fract(0.73*time+hash21(vec2f(f,4.17)));
            let angle=f*2.4+age*3.4;
            let particle=vec3f(0.105*age*cos(angle),-0.11-0.17*age,age*0.088*sin(angle));
            aura+=tint*fxStar(particle-o,rd,0.0022)*sin(age*3.14159);
        }
    }
    let a=center(0,time)+antenna(0,time);
    let b=center(1,time)+antenna(1,time);
    var last=a;
    var dMin=1.0;
    for(var j=1;j<=23;j++){
        let h=f32(j)/23.0;
        let seed=vec3f(f32(j),time*7.0,0);
        let twist=vec3f(0,noise3(seed)-0.5,noise3(seed.zxy+3.4)-0.5);
        let q=mix(a,b,h)+sin(h*3.14159)*(0.073*twist+vec3f(0,0.083,0));
        let v=fxTrail(eye,rd,last,q);
        if v.z<cutoff {dMin=min(dMin,v.x);}
        last=q;
    }
    return col+aura+vec3f(0.58,0.33,1)*fxGlow(dMin,0.007)+vec3f(0.89,0.94,1)*fxGlow(dMin,0.0021);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let delta=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(spirits(ro,normalize(rd+delta),time)+spirits(ro,normalize(rd-delta),time));
}
