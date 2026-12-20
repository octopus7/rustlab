fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}

fn smoothMin(a: f32, b: f32, k: f32) -> f32 {
    let u=max(k-abs(a-b),0.0)/k;
    return min(a,b)-0.25*u*u*k;
}

fn eyepiece(p: vec3f) -> vec3f {
    let q=vec3f(abs(p.x)-0.071,p.y-0.05,p.z-0.116);
    let a=fxRotate(0.36)*q.xz;
    return vec3f(a.x,q.y,a.y);
}

fn respirator(p: vec3f, time: f32) -> vec2f {
    let x=abs(p.x);
    let y=p.y;
    let z=p.z;
    let r=length(p.xz);
    let hood=length(p*vec3f(0.94,0.82,0.97))-0.144;
    let a=atan2(p.x,p.z);
    let fold=sin(a*11.0-9.7*p.y+0.61*sin(time*3.76));
    let w=0.141+0.53*max(0.0,-0.069-y)+0.009*fold;
    let hem=-0.222+0.039*sin(7.0*a+time*2.79)+0.022*cos(3.0*a);
    let cloak=max(max(r-w,y+0.047),hem-y);
    let back=max(hood,z-0.074);
    var hit=vec2f(smoothMin(back,cloak,0.028)*0.49,1);
    let face=length((p-vec3f(0,0.013,0.044))*vec3f(0.814,0.776,1.0))-0.112;
    let u=clamp((z-0.078)/0.276,0,1);
    let ridge=0.006-0.062*u-0.174*u*u;
    let beak=length(vec2f(p.x,y-ridge))-0.088*(1.0-u)-0.005;
    let mask=smoothMin(face,max(beak,abs(z-0.216)-0.138),0.029);
    hit=unite(hit,vec2f(mask*0.44,2));
    let lens=eyepiece(p);
    let d=length(lens.xy);
    let rim=length(vec2f(d-0.058,lens.z-0.037))-0.011;
    let socket=max(abs(d-0.058)-0.009,abs(lens.z-0.014)-0.026);
    let glass=max(d-0.054,abs(lens.z-0.027)-0.01);
    hit=unite(hit,vec2f(min(rim,socket),3));
    hit=unite(hit,vec2f(glass,4));
    let glassPin=fxFold(lens.xy,10.0);
    let rivet=length(vec3f(glassPin.x-0.059,glassPin.y,lens.z-0.047))-0.0045;
    hit=unite(hit,vec2f(rivet,5));
    // Tapered crown with turned-up brim and two narrow brass braids.
    let brim=max(r-0.252,abs(y-0.144-1.53*p.x*p.x*0.41)-0.009);
    let crown=max(r-0.139+0.14*(y-0.14),abs(y-0.223)-0.086)-0.005;
    hit=unite(hit,vec2f(min(brim,crown)*0.76,6));
    let band=length(vec2f(r-0.139,abs(y-0.202)-0.016))-0.0065;
    let lip=length(vec2f(r-0.25,y-0.144-0.6273*p.x*p.x))-0.0061;
    hit=unite(hit,vec2f(min(lip,band)*0.81,3));
    let jewel=length(vec3f(p.x,(y-0.202)*1.15,z-0.143))-0.021;
    hit=unite(hit,vec2f(jewel,5));
    let collar=length(vec2f(r-w-0.002,y+0.112+0.018*cos(a*2.0)))-0.008;
    return unite(hit,vec2f(collar*0.73,3));
}

fn doctor(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let yaw=0.508+0.42*sin(time*1.22-2.08);
    let gaze=0.14*sin(time*2.49);
    let front=vec3f(sin(yaw),0,cos(yaw));
    let up=vec3f(0,1,0);
    let basis=mat3x3f(cross(up,front),up*cos(gaze)-front*sin(gaze),front*cos(gaze)+up*sin(gaze));
    let center=vec3f(0,0.332+0.026*cos(time*1.96),0);
    let o=(ro-center)*basis;
    let d=rd*basis;
    let poison=vec3f(0.38,1.09,0.111);
    let moss=vec3f(0.048,0.368,0.207);
    let brass=vec3f(0.912,0.49,0.161);
    let span=fxBall(o,d,0.465);
    var depth=9.0;
    var color=fxFloor(ro,rd,moss*0.32,0.314);
    var t=span.x;
    for(var i=0;i<141 && t<span.y;i++){
        let p=o+t*d;
        let h=respirator(p,time);
        if h.x<0.00041 {
            depth=t;
            let e=vec2f(0.00065,-0.00065);
            let n=normalize(e.xyy*respirator(p+e.xyy,time).x+e.yyx*respirator(p+e.yyx,time).x
                +e.yxy*respirator(p+e.yxy,time).x+e.xxx*respirator(p+e.xxx,time).x);
            let lit=max(0.0,dot(n,normalize(vec3f(0.49,0.78,0.51))));
            let rim=pow(clamp(1.0+dot(n,d),0,1),2.17);
            let fleck=noise3(p*169.0);
            let worn=fbm3(p*34.0);
            let hide=vec3f(0.058,0.042,0.087)+vec3f(0.09,0.096,0.15)*lit;
            color=hide*(0.71+0.46*worn+0.23*fleck)+moss*rim*0.49;
            if h.y==1 {
                let a=atan2(p.x,p.z);
                let hem=p.y+0.222-0.039*sin(7.0*a+time*2.79)-0.022*cos(3.0*a);
                color+=moss*fxGlow(hem-0.018,0.0041);
            }
            if h.y==2 {
                color=vec3f(0.934,0.794,0.556)*(0.31+0.69*lit)*(0.58+0.53*worn+0.18*fleck);
                let u=clamp((p.z-0.078)/0.276,0,1);
                let seam=p.y-0.006+0.062*u+0.174*u*u;
                let stitches=abs(fract(57.0*p.z)-0.5);
                let vents=length(vec2f((fract(33.0*p.z)-0.5)/33.0,seam-0.026));
                if p.z>0.147 {
                    let stitch=min(abs(seam)-0.0013,max(abs(seam)-0.008,(stitches-0.139)*0.016));
                    color*=0.18+0.82*smoothstep(-0.001,0.001,stitch);
                    if u<0.634 {color=mix(color,hide,1.0-smoothstep(0.006,0.008,vents));}
                }
            }
            if h.y==3 {color=fxBrass(n,d,brass)*(0.71+0.39*worn);}
            if h.y==4 {
                let uv=eyepiece(p);
                let r=length(uv.xy);
                let eye=length(uv.xy*vec2f(2.33,1.0));
                color=vec3f(0.007,0.029,0.036)+moss*(0.52*worn+rim);
                color+=poison*fxGlow(eye-0.021,0.0063)*(0.69+0.29*cos(3.78*time));
                color+=vec3f(0.58,0.91,0.79)*fxGlow(uv.x+0.72*uv.y+0.024,0.0024);
                color+=moss*fxGlow(r-0.045,0.003);
            }
            if h.y==5 {color=poison*(0.53+0.56*lit+rim);}
            if h.y==6 && abs(p.y-0.201)<0.015 && length(p.xz)<0.15 {color=vec3f(0.26,0.029,0.073);}
            break;
        }
        t+=h.x*0.83;
    }
    // Toxic vapour curls out of the stitched beak and disperses.
    let width=min(span.y,depth)-span.x;
    if width>0 {
        let ds=width/64.0;
        for(var k=0;k<64;k++){
            let p=o+d*(span.x+(f32(k)+0.5)*ds);
            let r=length(p);
            if p.y>0.15 || r>0.451 {continue;}
            let q=fxRotate(1.49*time+3.1*p.y)*p.xz;
            let cloud=fbm3(vec3f(q*9.51,p.y*5.4+1.31*time));
            let density=smoothstep(0.37,0.791,cloud)*(1.0-smoothstep(0.283,0.45,r));
            let field=smoothstep(0.08,0.26,-p.y)*smoothstep(0.059,0.181,p.z);
            let plume=1.0-smoothstep(-0.099,0.109,p.y);
            color+=ds*density*(moss+field*poison)*5.31*plume;
        }
    }
    // Condensation beads lift off the hem before they pop.
    for(var k=0;k<43;k++){
        let id=f32(k);
        let u=fract(time*0.36+0.618*id);
        let a=1.699*id+u*1.68;
        let radius=0.225+0.139*hash21(vec2f(5.74,id));
        let ring=fxPolar(a)*radius;
        let delta=vec3f(ring.x,-0.266+0.51*u,ring.y)-o;
        if dot(delta,d)<depth {
            let size=0.0025+0.014*pow(hash21(vec2f(id,0.81)),3.0);
            let r=fxRay(delta,d);
            let glow=fxGlow(r-size,0.0017)+0.37*fxGlow(r,0.0042);
            color+=mix(moss,poison,u)*glow*sin(3.14159*u);
        }
    }
    let gem=vec3f(0,0.202,0.143)-o;
    if dot(gem,d)<depth+0.026 {color+=poison*fxStar(gem,d,0.0075);}
    return color;
}
fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)+dpdy(rd));
    return 0.5*(doctor(ro,normalize(rd+e),time)+doctor(ro,normalize(rd-e),time));
}
