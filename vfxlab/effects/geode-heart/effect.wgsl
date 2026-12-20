// Each half hinges around a vertical axis, exposing mineral bands and a
// tessellated inner crust. The same coordinates drive geometry and grain.
fn halfStone(p:vec3f,t:f32)->vec3f{
    let open=0.5+0.5*sin(t*1.52-1.32);
    let q=vec3f(abs(p.x)-0.145-0.051*open,p.y,p.z);
    let angle=mix(0.16,0.97,open);
    let u=fxRotate(-angle)*q.xz;
    return vec3f(u.x,0.745*q.y,u.y);
}

fn malachite(p:vec3f,t:f32)->vec3f{
    let q=halfStone(p,t);
    let r=length(q);
    let v=q/max(0.00001,r);
    let geo=noise3(v*3.4+vec3f(3.25,5.2,3.0));
    let contour=r+0.022*(geo-0.5)+0.015*v.y*v.y;
    let cell=abs(fract(v*6.1+0.4*vec3f(geo,noise3(3.0*v.yzx),noise3(3.0*v.zxy))+0.5)-0.5);
    let f=max(max(cell.x,cell.y),cell.z);
    let crust=0.128-0.025*(1.0-1.8*f)+0.013*geo-contour;
    let outside=contour-0.195+0.014*(noise3(q*31.0)-0.5);
    let bevel=0.73*(contour-0.184+q.z);
    let distance=max(max(max(q.z,outside),bevel),crust);
    return vec3f(distance,contour,crust);
}

fn cavityNormal(p:vec3f,t:f32)->vec3f{
    let e=vec2f(0.00049,-0.00049);
    return normalize(e.xyy*malachite(p+e.xyy,t).x + e.yyx*malachite(p+e.yyx,t).x
           +e.yxy*malachite(p+e.yxy,t).x+e.xxx*malachite(p+e.xxx,t).x);
}

fn gemstone(o:vec3f,d:vec3f,t:f32)->vec3f{
    let spin=fxRotate(0.26*sin(0.87*t));
    let xy=spin*(o-fxCenter).xy;
    let uv=spin*d.xy;
    let ro=vec3f(xy,o.z);
    let rd=vec3f(uv,d.z);
    let range=boxRange(ro,rd,vec3f(-0.48,-0.31,-0.32),vec3f(0.48,0.31,0.32));
    let jade=vec3f(0.025,1.0,0.69);
    let gold=vec3f(1,0.78,0.29);
    var c=fxFloor(o,d,jade*0.082,0.33);
    var tr=range.x;
    var depth=8.0;
    
    for(var i=0;i<110 && tr<range.y;i++){
        let p=ro+rd*tr;
        let sd=malachite(p,t);
        if sd.x<0.00036 {
            let q=halfStone(p,t);
            let n=cavityNormal(p,t);
            let backlight=max(0.0,dot(n,normalize(vec3f(0.37,0.81,-0.72))));
            let sun=max(0.0,dot(n,normalize(vec3f(-0.64,0.63,0.38))));
            let rock=fbm3(q*63.0);
            let glitter=noise3(q*382.0);
            let polish=fxBrass(n,rd,jade);
            depth=tr;
            if sd.z > -0.002 {
                let lum=0.42+0.33*sin(t*3.4+5.1*p.y);
                let flash=pow(max(0.0,dot(reflect(rd,n),normalize(vec3f(0.45,0.76,0.15)))),22.0);
                c=polish*0.73+vec3f(0.022,0.38,0.29)*lum+vec3f(0.74,0.97,1.0)*flash;
                c*=0.83+0.37*rock;
            } else if q.z > -0.001 && sd.y<0.186 {
                let band=sd.y + 0.008*noise3(q*34.0) + 0.0018*rock;
                let wave=sin(652.0*band);
                let strata=0.58+0.19*wave+0.17*sin(1267.0*band)+0.08*sin(1987.0*band);
                let seam=min(abs(band-0.145),abs(band-0.179));
                c=mix(vec3f(0.035,0.11,0.13),jade,strata*strata)*0.87;
                c+=gold*fxGlow(seam,0.0015)+polish*0.16;
            } else {
                c=vec3f(0.27,0.29,0.36)*(0.18+0.79*rock)*(0.44+0.88*sun+0.76*backlight);
                c+=vec3f(0.047,0.092,0.084)*glitter;
                let seam=abs(fbm3(q*19.0)-0.47+0.064*rock);
                let fill=fxGlow(seam,0.016);
                c+=mix(gold,jade,0.21)*fill*(0.25+0.22*sun);
                if q.z > -0.021 && sd.y<0.191 {c=fxBrass(n,rd,gold)*0.91;}
            }
            break;
        }
        tr+=sd.x*0.48;
    }
    // The split releases a fine stream of translucent ore into the gap.
    let breath=0.5+0.5*sin(t*1.52-1.32);
    let heart=vec3f(0,0.034*sin(t*3.6),0);
    let size=breath*0.057;
    let beam=fxBall(ro-heart,rd,2.1*size);
    let spinGem=fxRotate(1.94*t);
    var r0=beam.x;
    for(var i=0;i<40 && r0<min(beam.y,depth);i++){
        let pos=ro+rd*r0-heart;
        let local=spinGem*pos.xz;
        let facet=fxFold(local,6.0);
        let surface=max(facet.x-0.94*size,facet.x+0.72*abs(pos.y)-1.15*size);
        if surface<0.00032 {
            let slant=select(0.0,0.72*sign(pos.y),abs(pos.y)>size*0.21);
            let nr=fxRotate(-1.94*t)*fxPolar(facet.z*fxTau/6.0);
            let n=normalize(vec3f(nr.x,slant,nr.y));
            c=jade*(0.21+0.84*max(0.0,dot(n,normalize(vec3f(-0.5,0.54,0.36)))))+0.32*fxBrass(n,rd,jade);
            if slant==0.0 {c=mix(c,fxBrass(n,rd,gold),0.72);}
            depth=r0;
            break;
        }
        r0+=0.67*surface;
    }
    c+=jade*0.27*breath*fxGlow(fxRay(heart-ro,rd),0.068);
    for(var j=0;j<50;j++){
        let k=f32(j);
        let phase=fract(k*0.618+0.37*t);
        let s=fxPolar(phase*5.6+fxTau*hash21(vec2f(k,6.29)));
        let orbit=0.063+0.091*hash21(vec2f(k,1.5));
        let center=vec3f(s.x*orbit,phase*0.67-0.33,s.y*orbit+0.015);
        let r=center-ro;
        if dot(r,rd)>depth {continue;}
        let w=0.0013+0.0028*hash21(vec2f(1.4,k));
        let shine=sin(phase*3.141593)*breath;
        c+=mix(jade,gold,step(0.003,w))*fxStar(r,rd,w)*shine;
    }
    return c;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let offset=0.22*(dpdx(rd)+dpdy(rd));
    return 0.5*(gemstone(ro,normalize(rd+offset),time)+gemstone(ro,normalize(rd-offset),time));
}
