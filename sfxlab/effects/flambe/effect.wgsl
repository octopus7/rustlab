fn skillet(p:vec3f)->vec2f {
    let r=length(p.xz);
    let base=max(r-0.187,abs(p.y)-0.012);
    let side=max(abs(r-0.182-0.57*p.y)-0.009,abs(p.y-0.041)-0.046);
    let brim=length(vec2f(r-0.23,p.y-0.084))-0.008;
    let neck=fxRod(p,vec3f(-0.198,0.041,0),vec3f(-0.37,0.123,0))-0.019;
    let grip=fxRod(p,vec3f(-0.277,0.078,0),vec3f(-0.409,0.141,0))-0.029;
    let band=length(vec2f(r-0.203,p.y-0.021))-0.005;
    let iron=min(min(base,side),neck);
    let gold=min(brim,band);
    return vec2f(min(iron,min(grip,gold)),select(select(0.0,1.0,gold<iron),2.0,grip<min(iron,gold)));
}

fn trace(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let swing=0.5+0.5*cos(5.19*time);
    let center=vec3f(0.076+0.036*cos(5.19*time),0.141+0.037*swing,0);
    let tilt=fxRotate(0.19*sin(5.19*time));
    let o=vec3f(tilt*(ro-center).xy,ro.z);
    let d=vec3f(tilt*rd.xy,rd.z);
    let sapphire=vec3f(0.091,0.341,1.0);
    let orange=vec3f(1.0,0.193,0.012);
    let gold=vec3f(1.0,0.621,0.146);
    var col=fxFloor(ro,rd,orange*0.293,0.333);
    let span=boxRange(o,d,vec3f(-0.457,-0.044,-0.264),vec3f(0.266,0.198,0.264));
    var t=span.x;
    var depth=9.0;
    for(var i=0;i<87 && t<span.y;i++){
        let p=o+t*d;
        let h=skillet(p);
        if h.x<0.00044 {
            depth=t;
            let e=vec2f(0.00052,-0.00052);
            let n=normalize(e.xyy*skillet(p+e.xyy).x+e.yxy*skillet(p+e.yxy).x
                           +e.xxx*skillet(p+e.xxx).x+e.yyx*skillet(p+e.yyx).x);
            let iron=vec3f(0.163,0.19,0.237);
            let wood=vec3f(0.48,0.086,0.041)*(0.79+0.29*noise3(p*59.0));
            let tint=select(select(iron,gold,h.y>0.5),wood,h.y>1.5);
            col=fxBrass(n,d,tint)+orange*exp(-19.3*abs(p.y-0.061))*0.29;
            break;
        }
        t+=h.x*0.82;
    }
    for(var j=0;j<22;j++){
        let f=f32(j);
        let seed=hash21(vec2f(f,17.29));
        let age=fract(time*0.826+0.43*seed+0.29);
        let q=fxPolar(f*2.397+age*0.62)*sqrt(0.104+f/24.0)*0.171;
        let y=0.049+(0.78+1.06*seed)*age*(1.0-age);
        let pos=vec3f(q.x,y,q.y);
        let r=0.019+0.021*seed;
        let ball=fxBall(o-pos,d,r);
        if ball.x<ball.y && ball.x<depth {
            depth=ball.x;
            let n=normalize(o+depth*d-pos);
            let fruit=select(select(vec3f(0.97,0.033,0.038),gold,j%3==1),vec3f(0.379,0.791,0.044),j%3==0);
            let light=max(0.0,dot(n,normalize(vec3f(-0.21,0.64,0.46))));
            let shine=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.63,0.71,0.58)))),34.0);
            col=fruit*(0.62+0.51*light)+orange*0.39*max(0.0,-n.y)+vec3f(0.78)*shine;
        }
    }
    let fire=boxRange(o,d,vec3f(-0.313,-0.11,-0.33),vec3f(0.33,0.54,0.331));
    let len=min(depth,fire.y)-fire.x;
    if len>0.0 {
        let ds=len/78.0;
        var light=vec3f(0);
        var trans=1.0;
        for(var i=0;i<78;i++){
            let p=o+d*(fire.x+(f32(i)+0.5)*ds);
            let flow=vec3f(p.x,p.y-time*0.719,p.z)*vec3f(17.23,8.67,17.23);
            let noise=fbm3(flow)-0.5;
            let detail=noise3(flow*3.1)-0.5;
            let radius=length(p.xz);
            let wave=0.067+0.046*swing-abs(radius-0.191)-0.41*abs(p.y-0.089)+0.191*noise+0.073*detail;
            let mask=smoothstep(-0.028,0.071,wave)*smoothstep(-0.091,0.071,p.y)
                   *(1.0-smoothstep(0.328,0.503,p.y))*(1.0-smoothstep(0.239,0.304,radius));
            let a=1.0-exp(-ds*mask*10.7);
            let hue=mix(sapphire,orange+gold*mask,smoothstep(0.081,0.209,p.y+0.071*noise));
            light+=trans*a*hue*1.29;
            trans*=1.0-a;
        }
        col=col*trans+light;
    }
    for(var i=0;i<97;i++) {
        let f=f32(i);
        let age=fract(f*0.61803+1.34*time);
        let q=fxPolar(f*1.91+age*1.71)*(0.156+0.121*age);
        let y=0.062+age*(0.217+0.289*hash21(vec2f(f,6.29)));
        let v=vec3f(q.x,y,q.y)-o;
        if dot(v,d)<depth {col+=gold*fxGlow(fxRay(v,d),0.0023)*sin(age*3.14);}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
