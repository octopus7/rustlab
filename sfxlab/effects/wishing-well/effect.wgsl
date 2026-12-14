var<private> coin:vec3f;
var<private> tumble:mat2x2f;
var<private> boon:f32;
var<private> size:f32;

fn offering(p:vec3f)->vec3f {
    let q=p-coin;
    return vec3f(q.x,tumble*q.yz);
}

fn wishSurface(p:vec3f)->vec2f {
    let r=length(p.xz);
    let row=clamp(floor((p.y-0.008)/0.061),0.0,3.0);
    let cell=fxFold(fxRotate(row*0.2244)*p.xz,14.0);
    let block=fxBox(vec3f(cell.x-0.219,p.y-0.0385-row*0.061,cell.y),vec3f(0.034+0.007*abs(row-1.5),0.023,0.223*cell.x-0.009))-0.006;
    let grout=max(abs(r-0.22)-0.019,abs(p.y-0.13)-0.116);
    let well=min(max(block,0.164-r),grout);
    let post=fxBox(vec3f(abs(p.x)-0.225,p.y-0.371,p.z),vec3f(0.023,0.146,0.023))-0.006;
    let beam=fxBox(p-vec3f(0,0.496,0),vec3f(0.246,0.018,0.027))-0.005;
    let plank=fxRotate(0.57)*vec2f(abs(p.x)-0.148,p.y-0.572);
    let roof=fxBox(vec3f(plank,p.z),vec3f(0.179,0.011,0.137))-0.005;
    let band=fxBox(vec3f(abs(p.x)-0.225,abs(p.y-0.391)-0.108,p.z),vec3f(0.031,0.011,0.031))-0.003;
    let ridge=fxBox(vec3f(plank,abs(p.z)-0.137),vec3f(0.179,0.016,0.005))-0.005;
    var hit=vec2f(well*0.91,1);
    let wood=min(post,beam);
    if wood<hit.x {hit=vec2f(wood,2);}
    if roof<hit.x {hit=vec2f(roof,3);}
    let gold=min(band,ridge);
    if gold<hit.x {hit=vec2f(gold,4);}
    let q=offering(p);
    let deposit=max(abs(q.z)-0.004*size,length(q.xy)-0.035*size)-0.002*size;
    if size>0.01 && deposit<hit.x {hit=vec2f(deposit,5);}
    let stone=abs(p.y-0.369)+1.36*max(abs(p.x),abs(p.z))+0.55*min(abs(p.x),abs(p.z));
    let gift=(stone-0.088*boon)*0.49;
    if boon>0.005 && gift<hit.x {hit=vec2f(gift,6);}
    return hit;
}

fn wish(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.223);
    let toss=clamp(phase*3.5,0.0,1.0);
    size=smoothstep(0.0,0.064,phase)*(1.0-smoothstep(0.262,0.298,phase));
    coin=vec3f(-0.119*(1.0-toss),0.204+1.21*toss*(1.0-toss)-0.074*toss,0.313*(1.0-toss));
    tumble=fxRotate(18.0*toss);
    boon=smoothstep(0.256,0.409,phase)*(1.0-smoothstep(0.748,0.928,phase));
    let aqua=vec3f(0.027,0.87,0.86);
    let blue=vec3f(0.081,0.28,0.74);
    let turn=fxRotate(0.317*sin(1.67*time+0.56));
    let eye=ro-vec3f(0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,aqua*(0.13+boon*0.17),0.341);
    let ground=fxPlane(o,d,vec3f(0,1,0),0.0);
    if ground>0.0 {col*=0.3+0.7*smoothstep(0.228,0.317,length((o+ground*d).xz));}
    let span=boxRange(o,d,vec3f(-0.33,0,-0.306),vec3f(0.33,0.768,0.372));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<91 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=wishSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*wishSurface(p+e.xyy).x+e.yyx*wishSurface(p+e.yyx).x+
                            e.yxy*wishSurface(p+e.yxy).x+e.xxx*wishSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            let r=length(p.xz);
            let shine=boon*max(0.0,dot(n,normalize(vec3f(0,0.367,0)-p)))*exp(-5.0*abs(p.y-0.36));
            if mat==1 {
                let row=clamp(floor((p.y-0.008)/0.061),0.0,3.0);
                let cell=fxFold(fxRotate(row*0.2244)*p.xz,14.0);
                let grit=fbm3(p*84.0)*0.49+hash21(vec2f(cell.z,row))*0.21;
                col=select(0.59,1.0,r>0.241 || r<0.199 || p.y>0.237)*vec3f(0.52,0.55,0.69)*(0.30+grit)*(0.53+0.69*light+0.27*rim);
                if row==3 && r>0.234 {
                    let gem=abs(p.y-0.222)+abs(cell.y)*0.71;
                    col+=aqua*fxGlow(gem-0.016,0.0024)*(0.21+boon);
                }
            }
            if mat==2 {
                let grain=select(vec3f(180,8,141),vec3f(8,141,180),p.y>0.473);
                col=vec3f(0.51,0.22,0.079)*(0.49+0.67*light+0.34*noise3(grain*p));
            }
            if mat==3 {
                let tile=fract(21.0*p.z+0.5*floor(18.0*abs(p.x)));
                let seam=min(abs(fract(18.0*abs(p.x))-0.5),abs(tile-0.5));
                col=vec3f(0.16,0.34,0.46)*(0.48+light*0.71)*(0.46+0.54*smoothstep(0.0,0.061,seam));
            }
            if mat==5 {
                let q=offering(p);
                col+=gold*(0.21+fxGlow(length(q.xy)-0.028,0.0012));
            }
            if mat==6 {col=fxBrass(n,d,aqua)+blue*(0.34+rim)+aqua*(0.24+0.18*sin(63.0*p.y-time*6.0));}
            col+=aqua*shine*0.53;
            break;
        }
        depth+=hit.x*0.85;
    }
    let water=fxPlane(o,d,vec3f(0,1,0),0.211);
    if water>0 && water<last {
        let q=(o+water*d).xz;
        let r=length(q);
        if r<0.185 {
            let wave=cos(149.0*r-time*15.0);
            col=mix(blue,aqua,0.36+0.28*wave)*0.57;
            col+=aqua*(0.32+boon)*fxGlow(r-0.159,0.0032);
            col+=aqua*boon*exp(-16.0*r);
            last=water;
        }
    }
    for(var j=0;j<46;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,3.0));
        let age=fract(seed+time*0.86);
        let u=fxPolar(k*2.4+age*3.1);
        let r=0.151-0.113*age;
        let delta=vec3f(u.x*r,0.216+age*(0.189+seed*0.098),u.y*r)-o;
        if dot(delta,d)<last {col+=mix(aqua,gold,seed)*boon*fxStar(delta,d,0.0021+0.0029*seed)*sin(age*3.14159);}
    }
    let light=vec3f(0,0.368,0)-o;
    if dot(light,d)<last+0.087 {col+=aqua*boon*fxGlow(fxRay(light,d),0.058)*0.52;}
    if dot(coin-o,d)<last+0.038 {col+=gold*fxStar(coin-o,d,0.012)*size*(1.0-smoothstep(0.235,0.28,phase));}
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(wish(ro,normalize(rd+footprint),time) + wish(ro,normalize(rd-footprint),time));
}
