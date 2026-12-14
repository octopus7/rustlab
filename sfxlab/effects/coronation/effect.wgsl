// The crest is stamped in a tapered cylindrical sheet. Alternate
// fleurons receive a taller ridge and green gemstones.
fn crownShape(p: vec3f, lift: f32, turn: f32) -> vec2f {
    let q=fxRotate(turn)*p.xz;
    let y=p.y-lift;
    let r=length(q);
    let petals=fxFold(q.yx,8.0);
    let u=abs(petals.y);
    let major=cos(3.141593*petals.z)>0.0;
    let top=select(0.219,0.291,major);
    let taper=r-0.211-0.153*y;
    let goldBand=max(abs(y-0.041)-0.037,abs(taper)-0.013)-0.003;
    let roll=length(vec2f(abs(y-0.041)-0.032,taper-0.011))-0.012;
    let outer=0.46*(y-top)+u;
    let center=0.182 + select(-0.041,0.0,major);
    let aperture=abs(y-center)*0.42+u-0.022;
    let leaf=max(max(-aperture,outer),max(0.077-y,abs(taper)-0.008))-0.003;
    let fillet=length(vec2f(outer,taper-0.008))-0.006;
    let pearl=length(vec3f(petals.y,taper,y-top))-0.017;
    let seat=abs(y-0.074)*0.62+u-0.044;
    let bezel=max(abs(taper-0.016)-0.011,seat)-0.005;
    let jewel=max(abs(taper-0.031)*0.84+0.81*seat,seat+0.007);
    let beads=fxFold(q,48.0);
    let bead=length(vec3f(beads.y,taper-0.016,y-0.039))-0.007;
    let metal=min(min(goldBand,roll),min(leaf,max(fillet,0.072-y)));
    var hit=vec2f(min(metal,min(bezel,bead)),1.0);
    if jewel<hit.x { hit=vec2f(jewel,select(2.0,3.0,major));}
    if pearl<hit.x {hit=vec2f(pearl,4.0);}
    let xy=fxRotate(0.28)*p.xz;
    let ab=abs(xy);
    let corner=ab-vec2f(0.254,0.184);
    let rim=length(max(corner,vec2f(0)))+min(max(corner.x,corner.y),0.0)-0.066;
    let domed=0.018+0.043*(1.0-smoothstep(-0.18,0.009,rim));
    let pillow=max(rim,abs(p.y-0.067)-domed)*0.86-0.009;
    let cord=length(vec2f(rim-0.009,p.y-0.067))-0.006;
    let tassel=length(vec2f(length(ab-vec2f(0.305,0.238))-0.008,p.y-0.066))-0.010;
    let drop=length(ab-vec2f(0.305,0.238))-0.017+0.25*p.y;
    let tasselFringe=max(abs(p.y-0.035)-0.027,drop);
    let silk=min(tasselFringe,min(tassel,cord));
    if pillow<hit.x {hit=vec2f(pillow,5);}
    if silk<hit.x {hit=vec2f(silk,1);}
    return hit;
}

fn ceremony(ro: vec3f,d: vec3f,t: f32) -> vec3f {
    let phase=fract(t*0.184);
    let descent=smoothstep(0.18,0.62,phase)*(1.0-smoothstep(0.69,0.96,phase));
    let lift=0.34-0.213*descent+0.011*cos(t*3.9);
    let turn=0.43*sin(t*1.42)+0.15*cos(t*0.84);
    let gold=vec3f(1.0,0.655,0.184);
    let range=boxRange(ro,d,vec3f(-0.42,0.0,-0.42),vec3f(0.42,0.70,0.42));
    var depth=range.x;
    var last=5.0;
    var color=fxFloor(ro,d,vec3f(0.25,0.094,0.035),0.409);
    let ground=fxPlane(ro,d,vec3f(0,1,0),0);
    if ground>0 {
        let q=fxRotate(0.28)*(ro+d*ground).xz;
        color*=1.0-0.91*exp(-28.0*length(max(abs(q)-vec2f(0.30,0.235),vec2f(0))));
    }
    for(var i=0;i<130 && depth<range.y;i++) {
        let p=ro+depth*d;
        let h=crownShape(p,lift,turn);
        if h.x<0.00044 {
            last=depth;
            let e=vec2f(0.00061,-0.00061);
            let n=normalize(e.xyy*crownShape(p+e.xyy,lift,turn).x+e.yyx*crownShape(p+e.yyx,lift,turn).x+
                            e.yxy*crownShape(p+e.yxy,lift,turn).x+e.xxx*crownShape(p+e.xxx,lift,turn).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.55,0.74,0.66))));
            let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.7);
            let r=length(p.xz);
            let facing=smoothstep(-0.1,0.1,dot(p.xz,n.xz));
            let y=p.y-lift;
            color=(fxBrass(n,d,gold)+gold*(0.17+0.29*light))*(0.67+0.34*facing);
            color*=0.95+0.05*noise3(p*132.0);
            if y>0.094 {
                let uv=fxRotate(turn)*p.xz;
                let sector=fxFold(uv.yx,8.0);
                let top=select(0.219,0.291,cos(3.14159*sector.z)>0.0);
                let ridge=abs(0.46*(y-top)+abs(sector.y)+0.017);
                color=mix(color,color*vec3f(0.31,0.39,0.48),1.0-smoothstep(0.001,0.003,ridge));
            }
            if y>0.021 && y<0.062 && r<0.23 {
                color*=vec3f(0.21,0.37,0.48);
            }
            if h.y==2 || h.y==3 {
                let gem=select(vec3f(0.71,0.018,0.112),vec3f(0.01,0.74,0.51),h.y>2.5);
                color=fxBrass(n,d,gem)+gem*(0.25+light*0.73)+edge*0.56;
            }
            if h.y==4 {color=vec3f(0.97,0.84,0.63)*(0.46+0.63*light+0.42*edge);}
            if h.y==5 {
                let velvet=vec3f(0.63,0.021,0.071);
                color=velvet*(0.25+0.61*light+0.22*noise3(p*139.0))+vec3f(0.42,0.072,0.18)*edge;
                let wrinkle=fbm3(vec3f(p.x*17.0,p.y*90.0,p.z*8.0));
                color*=0.68+0.46*wrinkle;
                let ab=abs(fxRotate(0.28)*p.xz);
                let rim=ab-vec2f(0.254,0.184);
                let hem=length(max(rim,vec2f(0)))+min(max(rim.x,rim.y),0.0)-0.038;
                let stitch=abs(hem)+0.003*sin(314.0*(ab.x-ab.y));
                color+=gold*0.51*(1.0-smoothstep(0.0006,0.0026,stitch));
                color+=vec3f(0.36,0.008,0.0)*exp(-33.0*abs(r-0.21))*descent;
                color*=1.0-0.57*descent*(1.0-smoothstep(0.16,0.24,r));
            }
            break;
        }
        depth+=h.x*0.75;
    }
    for(var j=0;j<8;j++){
        let k=f32(j);
        let top=select(0.219,0.291,j%2==0);
        let s=fxRotate(-turn)*fxPolar(1.5707963-k*0.7853982)*(0.211+0.153*top);
        let tip=vec3f(s.x,top+lift,s.y)-ro;
        let glint=0.219+0.66*pow(max(0.0,sin(3.6*t+k*2.82)),5.0);
        if dot(tip,d)<last+0.02 {
            color+=vec3f(1.0,0.85,0.52)*fxStar(tip,d,0.007)*glint;
        }
    }
    for(var j=0;j<75;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,8));
        let life=fract(t*0.30+0.618*k);
        let a=fxPolar(8.4*life+k*0.41+0.69*t);
        let xy=a*(0.258+0.081*seed);
        let p=vec3f(xy.x,0.068+0.63*life,xy.y)-ro;
        if dot(p,d)<last {
            let lum=sin(3.14159*life);
            color+=gold*fxStar(p,d,0.0018+0.0016*seed)*lum*0.82;
        }
    }
    // A brief ripple radiates across the ground at the moment of approach.
    let age=clamp((phase-0.48)*3.1,0.0,1.0);
    if ground>0 && ground<last {
        let r=length((ro+d*ground).xz);
        color+=gold*0.74*sin(age*3.14159)*fxGlow(r-0.23-0.23*age,0.005);
    }
    return color;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(ceremony(ro,normalize(rd+footprint),time) + ceremony(ro,normalize(rd-footprint),time));
}
