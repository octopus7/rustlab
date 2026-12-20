fn bannerSplit(p: vec2f, collapse: f32) -> f32 {
    let cut = p.x-0.034*sin(29.1*p.y)-0.017*sin(58.0*p.y);
    let open = (0.256-p.y)*0.169*collapse;
    return max(abs(cut)-open,p.y+0.217-0.407*collapse);
}

fn bannerSdf(p: vec3f,t: f32,collapse: f32) -> vec2f {
    let len=0.24-p.y;
    let wave=sin(17.1*p.x-4.7*t+9.0*p.y);
    let sway=0.071*len*wave+0.014*cos(32.0*p.x+2.4*t);
    let drift=0.063*collapse*len*(2.0*smoothstep(-0.031,0.031,p.x)-1.0);
    let rip=bannerSplit(p.xy,collapse);
    let bottom=max(-p.y-0.279+0.51*abs(p.x)+0.017*sin(72.0*p.x),p.y-0.227);
    let cloth=max(max(abs(p.x)-0.197,bottom),max(abs(p.z-sway-drift)-0.0037,-rip*0.39));
    let rod=fxRod(p,vec3f(-0.267,0.229,0),vec3f(0.267,0.229,0))-0.013;
    let finial=length(vec3f(abs(p.x)-0.271,p.y-0.229,p.z))-0.024;
    let fixture=min(rod,finial);
    let loop0=max(length(vec2f(p.y-0.228,p.z))-0.019,abs(abs(p.x)-0.14)-0.021);
    let bracket=min(fixture,loop0);
    return vec2f(min(cloth*0.61,bracket),select(0.0,1.0,bracket<cloth*0.61));
}

fn bannerRay(ro0: vec3f, rd0: vec3f,t: f32) -> vec3f {
    let collapse=0.5+0.5*cos(1.62*t-3.69);
    let turn=fxRotate(0.64*sin(1.46*t-2.72));
    let o=ro0-vec3f(0,0.342,0);
    let ro=vec3f(turn*o.xz,o.y).xzy;
    let rd=vec3f(turn*rd0.xz,rd0.y).xzy;
    let red=vec3f(1.31,0.095,0.131);
    var rgb=fxFloor(ro0,rd0,red*0.093,0.231);
    let range=boxRange(ro,rd,vec3f(-0.3,-0.308,-0.12),vec3f(0.3,0.271,0.12));
    var block=8.0;
    var d=range.x;
    for(var k=0;k<126;k++){
        if d>range.y {break;}
        let p=ro+rd*d;
        let info=bannerSdf(p,t,collapse);
        if info.x<0.00039 {
            let e=vec2f(0.00048,0);
            let n=normalize(vec3f(bannerSdf(p+e.xyy,t,collapse).x,bannerSdf(p+e.yxy,t,collapse).x,bannerSdf(p+e.yyx,t,collapse).x)-info.x);
            let key=0.39+0.62*max(0.0,dot(n,normalize(vec3f(-0.39,0.72,0.66))));
            let silver=fxBrass(n,rd,vec3f(0.971,0.844,0.736));
            let split=bannerSplit(p.xy,collapse);
            let weave=0.89+0.19*noise3(p*416.0);
            let radius=length(p.xy-vec2f(0,0.061));
            let moon=max(radius-0.114,0.088-length(p.xy-vec2f(0.043,0.105)));
            let fringe=abs(abs(p.x)-0.177);
            let border=abs(p.y+0.241-0.51*abs(p.x));
            rgb=vec3f(0.394,0.071,0.31)*key*weave;
            let cross=abs(abs(p.x-0.067)*1.16+abs(p.y-0.092)-0.018);
            let stitch=abs(abs(p.x)-0.16)+abs(fract(p.y*29.0)-0.5)*0.029;
            if moon<0.0 || cross<0.003 || stitch<0.0041 || min(fringe,border)<0.004 {rgb=silver*weave+vec3f(0.46,0.39,0.25)*(1.0-0.57*collapse);}
            rgb+=red*fxGlow(split,0.0033)*collapse;
            if info.y>0.0 {rgb=fxBrass(n,rd,vec3f(1.32,0.68,0.135));}
            block=d;
            break;
        }
        d+=info.x*0.81;
    }
    for(var i=0;i<29;i++){
        let f=f32(i);
        let age=fract(t*0.87+hash21(vec2f(2.0,f)));
        let side=select(-1.0,1.0,i%2==0);
        let center=vec3f(side*age*(0.19+0.14*sin(f)),0.141-0.416*age,0.05+0.12*sin(age*6.76+f));
        let normal=normalize(vec3f(fxPolar(8.2*age+f),0.54*sin(f+age*5.2)));
        let a=fxPlane(ro-center,rd,normal,0.0);
        if a>0.0 && a<block {
            let x=normalize(cross(normal,vec3f(0,0,1)));
            let y=cross(normal,x);
            let p=ro+rd*a-center;
            let size=collapse*sin(age*3.14159);
            if abs(dot(p,x))*1.34+abs(dot(p,y))<0.023*size {
                rgb=mix(red,vec3f(0.311,0.066,0.219),age);
                block=a;
            }
        }
    }
    for(var j=0;j<20;j++){
        let f=f32(j);
        let a=fract(0.901*t+hash21(vec2f(f,11.73)));
        let pos=vec3f((0.159+0.203*a)*cos(f*2.4),0.114-0.403*a,0.05+0.161*sin(f*2.4));
        if dot(pos-ro,rd)<block {rgb+=red*fxStar(pos-ro,rd,0.0026)*sin(a*3.14159)*collapse;}
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (bannerRay(ro, normalize(rd + diagonal), time)
                + bannerRay(ro, normalize(rd - diagonal), time));
}
