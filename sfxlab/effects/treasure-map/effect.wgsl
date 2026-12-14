var<private> discovery:f32;

fn crease(x:f32)->f32 {
    return 0.017*abs(fract(x/0.161+0.50)-0.50)*2.0+0.007*cos(11.8*x);
}

fn route(x:f32)->f32 {
    return 0.39*x + 0.071*sin(x*15.0);
}

fn coast(q:vec2f)->f32 {
    let land=min(min(length(q-vec2f(-0.263,-0.083))-0.128,length(q-vec2f(0.216,0.099))-0.137),
                      length(q-vec2f(-0.032,0.135))-0.054);
    return land+0.079*(fbm(q*26.0)-0.50);
}

fn chartSurface(p:vec3f)->vec2f {
    let sheet=max(max(abs(p.x)-0.347,abs(p.y)-0.236),abs(p.z-crease(p.x))-0.003);
    let roller=max(length(vec2f(abs(p.x)-0.349,p.z-0.021))-0.021,abs(p.y)-0.251);
    let bead=length(vec3f(abs(p.x)-0.349,abs(p.y)-0.257,p.z-0.021))-0.022;
    var hit=vec2f(sheet*0.89,1);
    if roller<hit.x {hit=vec2f(roller,2);}
    if bead<hit.x {hit=vec2f(bead,3);}
    let scale=max(0.002,discovery);
    let q=(p-vec3f(0.209,0.082,0.014))/vec3f(1,1,scale);
    let w=vec3f(abs(q.x)-0.059,abs(q.y)-0.045,q.z);
    let tower=max(length(w.xy)-0.023,abs(w.z-0.048)-0.055);
    let keep=fxBox(q-vec3f(0,0,0.067),vec3f(0.038,0.031,0.068));
    let wall=fxBox(q-vec3f(0,0,0.031),vec3f(0.061,0.044,0.034));
    let fort=min(min(tower,wall),keep)-0.003;
    let roof=max(0.80*(length(w.xy)+0.54*(w.z-0.107)-0.034),0.104-w.z);
    let peak=max(0.80*(max(abs(q.x),abs(q.y))+0.65*(q.z-0.14)-0.045),0.137-q.z);
    if discovery>0.01 {
        let stone=max(fort*scale,p.z-0.138*scale-0.022);
        let tile=max(min(peak,roof)*scale,p.z-0.213*scale-0.018);
        if stone<hit.x {hit=vec2f(stone,4);}
        if tile<hit.x {hit=vec2f(tile,5);}
    }
    return hit;
}

fn chart(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.196);
    let fade=1.0-smoothstep(0.829,0.986,phase);
    let path=smoothstep(0.014,0.346,phase)*fade;
    discovery=smoothstep(0.323,0.438,phase)*fade;
    let tilt=fxRotate(0.706+0.14*sin(1.24*time));
    let ruby=vec3f(0.86,0.085,0.042);
    let umber=vec3f(0.23,0.087,0.024);
    let sea=vec3f(0.10,0.48,0.53);
    let turn=fxRotate(0.32*sin(time*1.47));
    let eye=ro-vec3f(0,0.269+0.024*cos(2.3*time),0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,tilt*vec2f(eye.y,xo.y));
    let d=vec3f(xd.x,tilt*vec2f(rd.y,xd.y));
    var col=fxFloor(ro,rd,sea*0.24,0.341);

    let span=boxRange(o,d,vec3f(-0.39,-0.286,-0.021),vec3f(0.39,0.286,0.227));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<112 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=chartSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*chartSurface(p+e.xyy).x+e.yyx*chartSurface(p+e.yyx).x+
                            e.yxy*chartSurface(p+e.yxy).x+e.xxx*chartSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            if mat==1 {
                let q=p.xy;
                let water=coast(q);
                let edge=min(0.34-abs(q.x),0.232-abs(q.y));
                let weather=fbm(q*112.0)*0.27+0.13*fbm(q*51.0);
                let paper=vec3f(1.0,0.76,0.42);
                col=mix(paper,sea*(0.88+0.12*sin(193.0*q.y)),smoothstep(-0.001,0.001,water));
                col+=vec3f(0.16,0.22,0.16)*fxGlow(water-0.011,0.0018);
                col=mix(umber,col,smoothstep(0.0006,0.003,abs(water)));
                col*=0.64+weather+0.19*light;
                col=mix(umber,col,smoothstep(-0.007,0.02,edge));
                col*=1.0-0.6*fxGlow(abs(edge-0.012)-0.003,0.0009);
                let rose=q-vec2f(-0.239,0.143);
                let rays=fxFold(rose,8.0);
                let needle=rays.x*0.26+abs(rays.y)-0.016+0.006*(rays.z%2.0);
                let compass=min(needle,abs(length(rose)-0.046)-0.0012);
                if compass<0 {col=select(umber,paper*0.9,rays.y>0.0 && needle<0.0);}
                let track=q.y-route(q.x);
                let dotx=abs(fract((q.x+0.249)*37.0)-0.5);
                let trail=max(max(dotx*0.024-0.007,abs(track)-0.003),abs(q.x+0.017)-0.224);
                if trail<0.0016 {col=umber;}
                let swept=1.0-smoothstep(0.45*path-0.25,0.45*path-0.241,q.x);
                if trail<0.0 && swept>0.0 {col=ruby+gold*swept*0.69;}
                let tile=(floor(20.0*q)+0.5)*0.05;
                if length(tile-vec2f(-0.263,-0.083))<0.107 && tile.x> -0.31 && abs(tile.y-route(tile.x))>0.034 {
                    let v=fract(20.0*q)-0.50;
                    if max(abs(v.x)+0.56*v.y-0.113,abs(v.y)-0.277)<0 {col=vec3f(0.11,0.34,0.17);}
                    if abs(v.x)<0.034 && abs(v.y+0.283)<0.102 {col=umber;}
                }
                let harbor=length(q-vec2f(-0.246,route(-0.246)))-0.013;
                if harbor<0.0 {col=select(ruby,umber,harbor> -0.003);}
                let mark=abs(q-vec2f(0.209,0.082));
                let crossbar=max(abs(mark.x-mark.y)-0.009,mark.x+mark.y-0.082);
                if crossbar<0.0 {col=ruby;}
                col+=gold*fxGlow(length(mark)-0.112,0.002)*discovery;
            }
            if mat==2 {col=vec3f(0.63,0.32,0.12)*(0.44+0.69*light+0.12*noise3(p*173.0));}
            if mat==4 {
                let q=p-vec3f(0.209,0.082,0.014);
                let z=q.z/max(discovery,0.001);
                let rows=abs(fract(61.0*z)-0.5);
                let slit=abs(fract(30.0*(q.x+q.y))-0.5);
                col=vec3f(0.97,0.86,0.62)*(0.55+light*0.43+0.079*smoothstep(0.02,0.12,rows));
                if z>0.074 && slit<0.11 && rows<0.31 {col=umber;}
            }
            if mat==5 {col=fxBrass(n,d,ruby)+ruby*0.26;}
            break;
        }
        depth+=hit.x*0.92;
    }
    let x=-0.246+0.455*path;
    let point=vec3f(x,route(x),crease(x)+0.016);
    if dot(point-o,d)<last {col+=gold*fxStar(point-o,d,0.013)*fade;}
    for(var i=0;i<27;i++){
        let k=f32(i);
        let age=fract(time*0.71+hash21(vec2f(k,8.94)));
        let offset=fxPolar(k*2.4+age)*(0.12-0.061*age);
        let delta=vec3f(vec2f(0.209,0.082)+offset,0.029+age*0.262)-o;
        if dot(delta,d)<last && d.z<0.14 {col+=gold*fxStar(delta,d,0.0035)*sin(age*3.14159)*discovery;}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(chart(ro,normalize(rd+footprint),time) + chart(ro,normalize(rd-footprint),time));
}
