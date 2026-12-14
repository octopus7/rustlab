fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const red = vec3f(0.98,0.054,0.165);
const amber = vec3f(1.0,0.57,0.095);
const pink = vec3f(1.0,0.43,0.61);
const white = vec3f(1.0,0.91,0.81);

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let cycle=fract(0.269*time+0.253);
    let amount=smoothstep(0.0,0.63,cycle)-smoothstep(0.78,1.0,cycle);
    let phase=fract(1.14*time);
    let beat=exp(-sq((phase-0.23)/0.059))+0.6*exp(-sq((phase-0.39)/0.044));
    let up=vec3f(0,1,0);
    let orientation=mat3x3f(radial(0.39*time-0.55,1.0,0.0),up,radial(0.39*time+1.0208,1.0,0.0));
    let o=transpose(orientation)*((ro-fxCenter)*10.0-0.19*up*sin(time*3.0))/(1.0+0.072*beat);
    let d=transpose(orientation)*rd;
    var rgb=fxFloor(ro,rd,red*0.28,0.22);
    let line=amount*5.64-2.82;
    var closest=1e4;
    var shine=vec3f(0);
    for(var i=0;i<11;i++){
        let w=array<i32,11>(0,1,2,3,4,5,5,5,5,4,3);
        let y=f32(i-5)*0.411;
        for(var j=-w[i];j<=w[i];j++){
            if((i==10 && abs(j)<2) || (i==9 && j==0)){continue;}
            let x=f32(j)*0.411;
            let key=vec2f(f32(i),f32(j));
            let h=hash21(key);
            let s=hash21(key+vec2f(19.37,3.81));
            let separation=smoothstep(-0.451,0.62,y-line+0.68*h-0.34);
            let pos=vec3f(x,y,0)+separation*radial(6.28*h+2.81*time,0.66+0.79*s,0.79*h-0.28);
            let r=vec3f(0.185,0.185,0.255+0.45*sqrt(max(0.0,1.0-sq(x/2.21)-sq(y/2.31))))*(1.0-0.55*separation);
            let delta=pos-o;
            let dist=fxRay(delta,d);
            if(dist>0.86){continue;}
            let spin=fxRotate(separation*(time+4.86*h));
            let a=vec3f(spin*(-delta.xy),-delta.z);
            let v=vec3f(spin*d.xy,d.z);
            let span=boxRange(a,v,-r,r);
            let flare=exp(-sq((y-line)/0.354));
            if(span.x<span.y && span.x<closest){
                closest=span.x;
                let q=a+v*span.x;
                let outside=abs(q)-r;
                let edge=abs(min(max(outside.x,outside.y),min(max(outside.x,outside.z),max(outside.y,outside.z))));
                let n=normalize(q-clamp(q,-r+0.037,r-0.037));
                let tint=mix(red,pink,0.11+0.51*h+0.22*separation);
                let keyLight=max(dot(n,normalize(vec3f(-0.36,0.74,0.61))),0.0);
                rgb=tint*(0.26+0.52*keyLight+0.061*beat)*(1.0-0.58*separation);
                rgb+=white*(0.41*exp(-edge*89.0)+0.69*pow(keyLight,21.0));
                rgb+=amber*flare*0.94;
            }
            shine+=amber*flare*fxGlow(dist,0.23)*0.18*(1.0-smoothstep(0.49,0.85,dist));
            if(separation>0.0){shine+=pink*fxStar(delta,d,0.017)*separation*(1.0-smoothstep(0.50,0.85,dist));}
        }
    }
    for(var i=0;i<63;i++){
        let j=f32(i);
        let u=fract(0.26*time+0.61803*j);
        let pos=radial(j*2.39+time*0.97,2.23+sq(sin(j*3.59)),5.64*u-2.68);
        if(dot(pos-o,d)<closest){
            shine+=mix(pink,white,sq(sin(j)))*fxStar(pos-o,d,0.026+0.012*sin(j))*sin(u*3.14);
        }
    }
    return rgb+shine+red*(0.17+beat*0.31)*exp(-sq(fxRay(o,d)/2.36));
}
