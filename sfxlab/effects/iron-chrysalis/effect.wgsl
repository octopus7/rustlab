// Each scale has a separate hinge and a release delay. Adjacent crowns
// alternate by half a sector so there are no vertical seams when closed.
fn opening(t:f32,row:f32)->f32 {
    return smoothstep(-0.37,0.79,sin(1.74*t-0.81*row-2.42));
}

fn scalePoint(p:vec3f,t:f32,k:f32)->vec3f {
    let shift=0.392699*k+t*0.62;
    let q=fxFold(fxRotate(shift)*p.xz,8.0);
    let a=opening(t,k);
    let y=0.123+0.120*k;
    let radius=0.138+0.060*sin(1.04*k+0.17);
    let pivot=fxRotate(-0.51+0.19*k+0.96*a)*vec2f(q.x-radius-0.107*a,p.y-y);
    return vec3f(pivot.x,pivot.y-0.042,q.y);
}

fn carapace(p:vec3f,t:f32) -> vec3f {
    let r=length(p.xz);
    let ped=max(r-0.169,abs(p.y-0.047)-0.021)-0.009;
    let stem=max(r-0.043,abs(p.y-0.129)-0.071);
    let torus=length(vec2f(r-0.116,p.y-0.077))-0.014;
    let crystal=length((p-vec3f(0,0.332,0))*vec3f(1.0,0.54,1.0))-0.107;
    var h=vec3f(min(min(ped,stem),torus),2.0,0);
    if crystal<h.x {h=vec3f(crystal,3.0,0);}
    for(var j=0;j<4;j++){
        let k=f32(j);
        let q=scalePoint(p,t,k);
        let z=abs(q.z);
        let u=q.x+z*0.26;
        let arc=0.061+0.014*sin(k*1.20);
        let arrow=max(max(abs(q.y)-0.084,z-arc),z*0.70+abs(q.y)*0.79-0.078);
        let panel=max(arrow,abs(u)-0.009)*0.80;
        let edge=max(abs(arrow)-0.0034,abs(u)-0.014)*0.74;
        let pin=length(vec3f(q.x-0.007,q.y+0.046,q.z))-0.015;
        let strip=min(edge,pin);
        if panel<h.x {h=vec3f(panel,1,k);}
        if strip<h.x {h=vec3f(strip,2,k);}
    }
    return h;
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let blue=vec3f(0.066,0.43,0.89);
    let sun=vec3f(1.0,0.51,0.16);
    let box=boxRange(ro,rd,vec3f(-0.44,0,-0.44),vec3f(0.44,0.693,0.44));
    var depth=box.x;
    var limit=9.0;
    var col=fxFloor(ro,rd,vec3f(0.087,0.071,0.16),0.37);
    for(var i=0;i<126 && depth<box.y;i++) {
        let p=ro+rd*depth;
        let h=carapace(p,t);
        if h.x<0.00063 {
            let e=vec2f(0.00087,-0.00087);
            let n=normalize(e.xyy*carapace(p+e.xyy,t).x+e.yxy*carapace(p+e.yxy,t).x
                     +e.yyx*carapace(p+e.yyx,t).x+e.xxx*carapace(p+e.xxx,t).x);
            limit=depth;
            let ink=vec3f(0.071,0.164,0.41);
            col=fxBrass(n,rd,select(ink,sun,h.y>1.5));
            let bounce=max(0.0,dot(n,normalize(fxCenter-p)));
            col+=sun*bounce*0.47;
            if p.y<0.072 {
                let groove=abs(p.y-0.046);
                let motif=fxFold(p.xz,16.0);
                let chip=abs(groove+abs(motif.y)*0.45-0.012);
                col=mix(col,vec3f(0.031,0.18,0.27)+blue*fxGlow(chip,0.0017),1.0-smoothstep(0.015,0.018,groove));
            }
            if h.y==1 {
                let q=scalePoint(p,t,h.z);
                let chevron=abs(q.y+0.53*abs(q.z)-0.036);
                let line=min(chevron,abs(q.y+0.53*abs(q.z)-0.012));
                col+=blue*fxGlow(line,0.0034)*(0.73+0.52*opening(t,h.z));
            }
            if h.y==3 {
                let heat=fbm3(24.0*p-vec3f(0,t*2.34,0));
                col=mix(vec3f(0.93,0.116,0.024),vec3f(1,0.97,0.43),heat);
                col+=sun*pow(1.0-abs(dot(n,rd)),2.0);
            }
            break;
        }
        depth+=0.76*h.x;
    }
    for(var i=0;i<66;i++){
        let k=f32(i);
        let age=fract(0.46*t+k*0.618034);
        let q=fxPolar(5.0*age+fxTau*hash21(vec2f(k,2.01)))*(0.079+0.28*age);
        let delta=vec3f(q.x,0.184+0.56*age,q.y)-ro;
        if dot(delta,rd)<limit {
            let brightness=sin(3.141593*age)*(0.48+0.51*opening(t,1.0));
            col+=sun*fxStar(delta,rd,0.0018+0.0017*hash21(vec2f(k,0)))*brightness;
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
