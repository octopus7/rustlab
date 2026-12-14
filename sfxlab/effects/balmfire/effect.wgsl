fn sq(x: f32) -> f32 {
    return x*x;
}

fn radial(a: f32, radius: f32, y: f32) -> vec3f {
    let v = fxPolar(a)*radius;
    return vec3f(v.x,y,v.y);
}


const green = vec3f(0.074,0.93,0.42);
const cyan = vec3f(0.033,0.49,0.72);
const amber = vec3f(1.0,0.69,0.18);
const cream = vec3f(0.98,1.0,0.63);

fn mark(p: vec3f) -> f32 {
    let q=abs(p);
    return fxBox(vec3f(min(q.x,q.y),max(q.x,q.y),q.z),vec3f(0.23,1.087,0.17))-0.073;
}

fn fire(p: vec3f,t: f32) -> vec4f {
    let h=clamp((p.y+2.57)/6.03,0.0,1.0);
    let wind=vec2f(0.36*sin(p.y*1.47-t*2.91),0.28*cos(p.y*2.76-t*3.13))*h;
    let q=p.xz+wind;
    let angle=atan2(q.y,q.x);
    let r=length(q);
    let curl=fxRotate(0.91*h-0.59*t)*q;
    let plume=fbm3(vec3f(curl*1.79,p.y*0.97-t*2.37));
    let wisps=noise3(vec3f(q*8.67,p.y*2.39-5.12*t));
    let wave=0.5+0.5*cos(7.0*angle-4.36*h+t*3.69);
    let foot=1.86*sq(1.0-h)+0.81*(1.0-h);
    let shape=(foot-r)*0.51+(plume-0.47)*1.58+0.37*(wisps-0.5);
    let base=1.71+0.87*sin(4.1*h)-1.21*h;
    let jets=smoothstep(0.39,0.69,wave)*exp(-sq((r-base+plume*0.46)/0.43));
    let falloff=smoothstep(0.0,0.037,h)*(1.0-smoothstep(0.57,0.97,h));
    let heat=(smoothstep(0.111,0.27,shape)+jets*smoothstep(0.47,0.63,plume))*falloff;
    let edge=exp(-sq((shape-0.19)/0.079));
    let shell=mix(cyan,green,0.21+0.73*plume);
    let color=mix(shell,cream,smoothstep(0.36,0.81,shape))*(0.59+0.78*edge);
    let warm=mix(color,amber,jets*0.46);
    return vec4f(warm,heat);
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let eye=(ro-fxCenter)*10.0;
    let turn=fxRotate(-0.77*sin(1.37*time));
    let o=vec3f(turn*eye.xz,eye.y).xzy;
    let d=vec3f(turn*rd.xz,rd.y).xzy;
    var rgb=fxFloor(ro,rd,green*0.31,0.29);
    let z=fxPlane(o,d,vec3f(0,1,0),-2.54);
    if (z>0.0) {
        let p=(o+z*d).xz;
        let r=length(p);
        let angle=atan2(p.y,p.x);
        let shade=noise2(3.91*p+vec2f(time));
        let corona=abs(r-2.76-0.16*sin(angle*7.0+time*3.69));
        rgb+=green*fxGlow(corona,0.054)*(0.39+0.72*shade);
        rgb+=amber*fxGlow(r-2.97,0.023)*pow(0.5+0.5*cos(angle*28.0-time*4.11),3.0);
    }
    let span=boxRange(o,d,vec3f(-3.41,-2.54,-3.41),vec3f(3.41,3.67,3.41));
    let pulse=0.5+0.5*cos(time*2.61);
    let center=vec3f(0,0.046+0.31*sin(1.97*time),0);
    if (span.y>span.x) {
        let stepLen=(span.y-span.x)/114.0;
        var trans=1.0;
        var light=vec3f(0);
        for (var i=0;i<114;i++) {
            let p=o+d*(span.x+(f32(i)+0.5)*stepLen);
            let symbol=mark((p-center)/(0.97+0.13*pulse));
            let gap=smoothstep(0.31,0.79,symbol);
            let coal=fire(p,time);
            let density=coal.w*gap*1.46;
            let energy=1.0-exp(-density*stepLen);
            let edge=exp(-sq(symbol/0.043));
            let sigil=exp(-sq(max(symbol,0.0)/0.054));
            light+=trans*(coal.rgb*energy*1.39+stepLen*amber*(edge*5.77+sigil*0.91));
            trans*=exp(-stepLen*(0.87*density+sigil*0.67));
        }
        rgb=rgb*trans+light;
    }
    for (var i=0;i<116;i++) {
        let j=f32(i);
        let u=fract(time*0.52+0.75487*j);
        let r=1.97+0.94*hash21(vec2f(j,17.12))-0.98*u;
        let theta=j*2.39+1.31*u;
        let p=radial(theta,r,u*5.71-2.42);
        let b=p+radial(theta+1.57,0.057,0.073+0.143*sq(sin(j)));
        let line=fxTrail(o,d,p,b);
        if (line.z>dot(center-o,d) && mark(o+d*dot(center-o,d)-center)<0.11) {continue;}
        let size=0.014+0.017*sq(sin(4.63*j));
        rgb+=mix(amber,green,u)*fxGlow(line.x,size)*sin(3.14159*u);
    }
    return 1.16*(vec3f(1.0)-exp(-rgb*1.29));
}
