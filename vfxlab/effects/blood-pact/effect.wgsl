fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}

fn smoothMin(a: f32, b: f32, k: f32) -> f32 {
    let u=max(k-abs(a-b),0.0)/k;
    return min(a,b)-0.25*u*u*k;
}

fn chalice(p: vec3f, time: f32) -> vec2f {
    let r=length(p.xz);
    let y=p.y;
    let base=max(r-0.133+1.86*max(y-0.028,0),abs(y-0.029)-0.025);
    let footwork=length(vec2f(r-0.083,y-0.053))-0.0048;
    let bead=length(vec2f(r-0.039,y-0.056))-0.008;
    let stem=length(vec2f(r,max(abs(y-0.126)-0.074,0)))-0.031;
    let knop=length(vec2f(r,(y-0.134)*1.64))-0.057;
    var h=vec2f(min(0.49*base,min(stem,0.62*knop)),1);
    let stripes=length(vec2f(r-0.031,abs(y-0.133)-0.046))-0.011;
    let foot=length(vec2f(r-0.133,y-0.014))-0.012;
    h=unite(h,vec2f(min(min(stripes,foot),min(footwork,bead)),2));
    let surface=length(vec2f(r,y-0.366))-0.181;
    let bowl=max(abs(surface)-0.009,y-0.352);
    h=unite(h,vec2f(bowl,1));
    let lip=length(vec2f(r-0.182,y-0.35))-0.011;
    let belt=length(vec2f(r-0.172,y-0.291))-0.008;
    let trim=length(vec2f(r-0.179,y-0.31))-0.004;
    let ribs=fxFold(p.xz,12);
    let rib=max(length(vec2f(surface-0.008,ribs.y))-0.006,y-0.29);
    h=unite(h,vec2f(min(min(lip,belt),min(rib,trim)),2));
    let gem=length(vec3f(ribs.x-0.18,ribs.y,y-0.304))-0.014;
    h=unite(h,vec2f(gem,3));
    // Swept handles meet the cup at the lip and below the encircling band.
    let arc=length(vec2f(abs(p.x)-0.20,(y-0.294)*1.19))-0.075;
    let ears=max(length(vec2f(arc,p.z))-0.011,0.144-abs(p.x));
    h=unite(h,vec2f(ears*0.83,2));
    let head=length(vec3f(abs(p.x)-0.242,(y-0.354)*0.76,p.z))-0.019;
    h=unite(h,vec2f(head*0.89,3));
    let ripples=0.0038*cos(97.0*r+5.6*time);
    let pool=max(y-0.344+ripples,max(r-0.173,0.309-y));
    // The drop elongates as the filaments stretch and snap below it.
    let beat=0.5+0.5*cos(3.19*time);
    let tip=0.53+0.047*beat;
    let side=length(p.xz-0.023*fxPolar(time*1.7));
    let drop=length(vec2f(side,(y-tip)*0.856))-0.077+0.31*(y-tip);
    let neck=max(side-(0.017+0.009*cos(time*5.3+49.0*y)),abs(y-0.407)-0.074+0.045*beat);
    var fluid=smoothMin(pool,smoothMin(drop,neck,0.032),0.028);
    let u=clamp((y-0.34)/0.19,0,1);
    let theta=2.07*u-1.74*time;
    let fold=fxFold(fxRotate(theta)*p.xz,3.0);
    let width=0.14-0.098*u+0.034*sin(3.14*u);
    let cord=length(vec2f(fold.x-width,fold.y))-(0.011+0.005*cos(83.0*y-7.3*time));
    let strand=max(cord,abs(y-0.431)-0.095);
    fluid=smoothMin(fluid,strand,0.036);
    return unite(h,vec2f(fluid*0.46,4));
}

fn wine(n: vec3f, d: vec3f, p: vec3f, time: f32) -> vec3f {
    let r=reflect(d,n);
    let edge=pow(clamp(1.0+dot(n,d),0,1),2.8);
    let strip=exp(-117.0*(r.y-0.44)*(r.y-0.44));
    let light=pow(max(0.0,dot(r,normalize(vec3f(-0.7,0.59,0.51)))),23.0);
    let mottled=fbm3(p*22.6-vec3f(0,2.19*time,0));
    let base=mix(vec3f(0.23,0.001,0.018),vec3f(1.21,0.026,0.066),mottled);
    return base*(0.48+0.52*abs(n.y))+vec3f(1.21,0.58,0.44)*(0.38*strip+1.66*light+0.71*edge);
}

fn pact(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let q=fxRotate(0.34*cos(time*0.89));
    let a=q*ro.xz;
    let b=q*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let red=vec3f(1.16,0.037,0.064);
    let gilt=vec3f(1.02,0.59,0.21);
    var color=fxFloor(ro,rd,red*0.16,0.334);
    let span=boxRange(o,d,vec3f(-0.383,0,-0.383),vec3f(0.383,0.794,0.383));
    var t=span.x;
    var depth=9.0;
    var aura=0.0;
    for(var i=0;i<133 && t<span.y;i++){
        let p=o+t*d;
        let h=chalice(p,time);
        if h.x<0.00042 {
            depth=t;
            let e=vec2f(0.00058,-0.00058);
            let n=normalize(e.xyy*chalice(p+e.xyy,time).x+e.yyx*chalice(p+e.yyx,time).x
                +e.yxy*chalice(p+e.yxy,time).x+e.xxx*chalice(p+e.xxx,time).x);
            let metal=select(vec3f(0.19,0.189,0.239),gilt,h.y==2);
            let polish=0.85+0.24*noise3(p*138.0);
            color=fxBrass(n,d,metal)*polish+red*0.26*max(0.0,n.y);
            if h.y==1 && p.y>0.314 {
                let part=fxFold(p.xz,24.0);
                let diamond=abs(part.y)+1.27*abs(p.y-0.327);
                color+=gilt*fxGlow(diamond-0.011,0.0016);
            }
            if h.y>=3 {color=wine(n,d,p,time);}
            if h.y==1 && p.y<0.054 {
                let q0=fxFold(p.xz,18.0);
                let scroll=abs(length(q0.xy)-0.108)+0.72*abs(q0.y);
                color+=gilt*fxGlow(scroll-0.012,0.0014);
            }
            break;
        }
        if h.y==4 {
            let fade=(1.0-smoothstep(0.64,0.78,p.y))*(1.0-smoothstep(0.204,0.332,length(p.xz)));
            aura+=h.x*exp(-68.0*h.x)*1.84*fade;
        }
        t+=h.x*0.92;
    }
    color+=aura*red;
    // Beads accelerate upward, then fold inward as the drop draws them in.
    for(var j=0;j<41;j++){
        let id=f32(j);
        let seed=hash21(vec2f(id,6.23));
        let u=fract(time*(0.41+0.26*seed)+id*0.618);
        let orbit=fxPolar(2.19*id+u*2.17)*(0.125+sin(3.14*u)*(0.119+0.081*seed)-0.063*u);
        let point=vec3f(orbit.x,0.292+0.349*u,orbit.y);
        let radius=(0.0067+0.011*seed*seed)*sin(3.14159*u);
        if radius<0.00038 {continue;}
        let ball=fxBall(o-point,d,radius);
        let delta=point-o;
        if ball.y>0.0 && ball.x<depth {
            depth=ball.x;
            color=wine(normalize(o+d*ball.x-point),d,point,time)+red*0.17;
        }
        if dot(delta,d)<depth+radius {
            color+=red*fxGlow(fxRay(delta,d),radius+0.001)*0.19;
        }
    }
    for(var j=0;j<47;j++){
        let id=f32(j);
        let u=fract(time*0.34+0.618*id);
        let r=fxPolar(id*2.28-3.87*u)*(0.214+0.108*hash21(vec2f(id,3.9)));
        let delta=vec3f(r.x,0.048+0.538*u,r.y)-o;
        if dot(delta,d)<depth {
            color+=gilt*fxStar(delta,d,0.00183)*sin(u*3.141593);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)+dpdy(rd));
    return 0.5*(pact(ro,normalize(rd+e),time)+pact(ro,normalize(rd-e),time));
}
