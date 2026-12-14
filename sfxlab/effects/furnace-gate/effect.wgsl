// A twin-faced furnace arch. The shutters retract into the lintel while
// the interior volume rises through the same opening on either side.
fn arch(q: vec2f) -> f32 {
    return max(max(abs(q.x)-0.198,0.029-q.y),(abs(q.x)+q.y-0.621)*0.7071);
}

fn gate(p: vec3f, parted: f32) -> vec2f {
    let h=arch(p.xy);
    let z=abs(p.z);
    let x=abs(p.x);
    let surround=max(abs(h-0.038)-0.042,z-0.084);
    let bevel=min(length(vec2f(h-0.004,z-0.086)),length(vec2f(h-0.074,z-0.08)))-0.011;
    let post=fxBox(vec3f(x-0.249,p.y-0.223,z-0.083),vec3f(0.022,0.22,0.041))-0.005;
    let collar=max(abs(abs(p.y-0.216)-0.159)-0.014,max(abs(x-0.249)-0.039,z-0.133));
    let foot=fxBox(p-vec3f(0,0.018,0),vec3f(0.315,0.017,0.17))-0.004;
    let stepEdge=fxBox(p-vec3f(0,0.045,0),vec3f(0.295,0.012,0.143))-0.003;
    let doorX=x-parted;
    let panel=max(h-0.001,max(-doorX,abs(z-0.063)-0.011));
    let ridge=length(vec2f(doorX-0.011,z-0.074))-0.005;
    let ledge=max(abs(abs(p.y-0.282)-0.133)-0.011,abs(z-0.079)-0.004);
    let ring=length(vec2f(length(vec2f(doorX,p.y-0.284))-0.100,z-0.075))-0.011;
    let gem=abs(doorX)+abs(p.y-0.282)*0.67+abs(z-0.081)-0.045;
    let accent=max(max(-doorX,h),min(min(ridge,ring),ledge));
    let crest=max(h,max(-doorX,gem*0.61));
    let doors=min(panel,post);
    let detailing=min(min(bevel,collar),min(stepEdge,accent));
    var result=vec2f(min(foot,surround),1.0);
    if doors<result.x {result=vec2f(doors,2);}
    if detailing<result.x {result=vec2f(detailing,3);}
    if crest<result.x {result=vec2f(crest,4);}
    return result;
}

fn trace(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let parted=0.016+0.158*smoothstep(-0.70,0.91,cos(time*1.69+2.27));
    let tilt=fxRotate(0.18);
    let oXZ=tilt*ro.xz;
    let dXZ=tilt*rd.xz;
    let o=fxCenter+1.075*(vec3f(oXZ.x,ro.y,oXZ.y)-fxCenter);
    let d=vec3f(dXZ.x,rd.y,dXZ.y);
    let orange=vec3f(1.0,0.207,0.009);
    var col=fxFloor(ro,rd,vec3f(0.21,0.047,0.01),0.45);
    var depth=10.0;
    let box=boxRange(o,d,vec3f(-0.35,0.0,-0.19),vec3f(0.35,0.754,0.19));
    var t=box.x;
    for(var i=0;i<107 && t<box.y;i++){
        let p=o+t*d;
        let h=gate(p,parted);
        if h.x<0.0004 {
            let e=vec2f(0.0005,-0.0005);
            let n=normalize(e.xyy*gate(p+e.xyy,parted).x+e.yyx*gate(p+e.yyx,parted).x
                           +e.yxy*gate(p+e.yxy,parted).x+e.xxx*gate(p+e.xxx,parted).x);
            depth=t;
            let light=normalize(vec3f(0,0.26,0)-p);
            let heat=max(0.0,dot(n,light));
            let patina=0.48+0.27*fbm3(p*63.0)+0.33*noise3(p*162.0);
            let halo=exp(-18.0*abs(abs(p.x)-parted));
            let tint=select(vec3f(0.19,0.23,0.29),vec3f(0.82,0.49,0.23),h.y>2.5);
            col=fxBrass(n,d,tint)*patina;
            if h.y<1.5 {
                col=vec3f(0.16,0.173,0.21)*patina*(0.58+0.53*max(0.0,n.y)+0.27*noise3(p*291.0));
                let seam=abs(fract((p.y+abs(p.x)*0.29)*12.0)-0.5);
                col*=0.36+0.64*smoothstep(0.0,0.033,seam);
                if p.y>0.4 && abs(p.z)>0.081 {
                    let scroll=0.5+0.5*cos(abs(p.x)*153.0);
                    let filigree=abs(arch(p.xy)-0.039+0.013*scroll);
                    col+=vec3f(1.0,0.62,0.22)*fxGlow(filigree,0.0024);
                }
            }
            col+=orange*(0.13*halo+0.61*heat+0.33*pow(max(0.0,dot(reflect(d,n),light)),4.0));
            if h.y>3.5 {
                col=vec3f(0.062,0.77,0.82)*(0.69+0.31*cos(time*3.3))*(0.74+0.62*n.y-0.39*n.x)+vec3f(0.22)*abs(n.y);
            }
            if h.y>1.5 && h.y<2.5 && abs(p.x)>0.223 {
                let rune=fxFold(vec2f(abs(p.x)-0.248,fract(p.y*15.0)*0.064-0.032),4.0);
                let inlay=abs(rune.x+abs(rune.y)-0.018);
                col+=vec3f(0.064,0.48,0.62)*fxGlow(inlay,0.0017);
            }
            break;
        }
        t+=h.x*0.78;
    }
    let interior=boxRange(o,d,vec3f(-0.22,0.045,-0.09),vec3f(0.22,0.626,0.09));
    let ds=(min(interior.y,depth)-interior.x)/46.0;
    if ds>0.0 {
        var gas=vec3f(0);
        var trans=1.0;
        for(var i=0;i<46;i++){
            let p=o+d*(interior.x+(f32(i)+0.5)*ds);
            let flow=vec3f(p.x,p.y-0.54*time,p.z);
            let curl=fbm3(flow*15.0);
            if arch(p.xy)>0.001 || abs(p.z)>0.051 {continue;}
            let fire=0.48-p.y-abs(p.z)*6.3+0.71*(curl-0.5);
            let core=smoothstep(0.045,0.46,fire);
            let opacity=1.0-exp(-(1.8+74.0*smoothstep(-0.06,0.14,fire))*ds);
            gas+=trans*opacity*mix(vec3f(1.35,0.126,0.015),vec3f(1.62,1.34,0.55),core);
            trans*=1.0-opacity;
        }
        col=trans*col+gas;
    }
    for(var i=0;i<64;i++){
        let f=f32(i);
        let a=fract(time*(0.55+0.44*hash21(vec2f(f,0.18)))+f*0.618);
        let x=(hash21(vec2f(f,6.7))*2.0-1.0)*parted;
        let v=vec3f(x+0.13*a*sin(f),0.13+0.49*a,select(-1.0,1.0,i%2==0)*(0.038+0.28*a));
        let delta=v-o;
        if dot(delta,d)<depth {
            col+=vec3f(1,0.62,0.13)*fxGlow(fxRay(delta,d),0.0035)*sin(3.14159*a);
        }
    }
    let spot=vec3f(0,0.204,0)-o;
    col+=orange*exp(-pow(fxRay(spot,d),2.0)*19.0)*parted*1.68;
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
