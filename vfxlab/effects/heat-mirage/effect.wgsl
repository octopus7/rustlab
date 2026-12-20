// Ray through a convection cell. Use a compressed vertical coordinate for
// the broad thermocline, then sample finer rising turbulence at its edge.
fn mirage(p:vec3f,t:f32) -> vec3f {
    let r=length(p.xz);
    let h=p.y;
    let z=smoothstep(0.024,0.125,h)*(1.0-smoothstep(0.22,0.50,h));
    let field=vec3f(p.x*6.7,h*62.0-3.7*t,p.z*6.7);
    let drift=fbm3(field*vec3f(0.8,0.22,0.8))-0.5;
    let curl=noise3(field+drift*1.7)-0.5;
    let dist=0.027*curl+0.057*drift;
    let bend=z*(1.0-smoothstep(0.33,0.46,r));
    return p+vec3f(dist,dist*0.53+0.008*sin(226.0*h+3.1*t),drift*0.058)*bend;
}

fn shrine(p:vec3f,t:f32)->vec2f{
    let g=fxFold(fxRotate(0.17*t)*p.xz,9.0);
    let q=vec2f(g.x-0.264,g.y);
    let height=0.354+0.071*cos(2.094395*g.z+0.94*t);
    let width=0.031-0.014*p.y/height;
    let column=max(max(abs(q.x),abs(q.y))-width,abs(p.y-height*0.50)-height*0.5);
    let finial=0.71*(abs(q.x)+abs(q.y)+abs(p.y-height-0.049)*0.55-0.029);
    let neck=max(max(abs(q.x),abs(q.y))-0.026,abs(p.y-height+0.016)-0.007);
    let base=max(max(abs(q.x),abs(q.y))-0.041,abs(p.y-0.022)-0.022);
    var d=vec2f(min(column,min(neck,base)),0.0);
    if finial<d.x {d=vec2f(finial,1.0);}
    let sun=length(p-vec3f(0,0.402+0.042*sin(t*1.3),0))-0.203;
    if sun<d.x {d=vec2f(sun,2.0);}
    return d;
}

fn trace(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let sun=vec3f(0,0.402+0.042*sin(time*1.3),0);
    let aqua=vec3f(0.06,0.87,1.0);
    let amber=vec3f(1.0,0.41,0.087);
    let radiance=fxRay(sun-ro,rd);
    var col=fxFloor(ro,rd,vec3f(0.69,0.27,0.052),0.278);
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.003);
    if floorT>0.0 {
        let q=(ro+rd*floorT).xz;
        let r=length(q);
        let wave=0.5+0.5*cos(fxTau*(time*0.78-r*8.2));
        let pool=1.0-smoothstep(0.197,0.238,r);
        let hash=fbm3(vec3f(q*vec2f(21.0,30.0),time*0.9));
        col=mix(col,mix(vec3f(0.063,0.17,0.39),aqua,hash*0.8)+amber*0.44*wave,pool);
        col+=vec3f(1.0,0.72,0.15)*(fxGlow(abs(abs(r-0.233)-0.009),0.0017)
               +fxGlow(abs(r-0.338),0.0023)*(0.64+0.32*sin(47.0*atan2(q.y,q.x))));
    }
    let bounds=boxRange(ro,rd,vec3f(-0.4,0.001,-0.4),vec3f(0.4,0.68,0.4));
    var dist=bounds.x;
    var depth=10.0;
    for(var i=0;i<137 && dist<bounds.y;i++){
        let world=ro+dist*rd;
        let p=mirage(world,time);
        let hit=shrine(p,time);
        if hit.x<0.00065 {
            depth=dist;
            let e=vec2f(0.00065,-0.00065);
            let n=normalize(e.xyy*shrine(p+e.xyy,time).x+e.yxy*shrine(p+e.yxy,time).x
                           +e.xxx*shrine(p+e.xxx,time).x+e.yyx*shrine(p+e.yyx,time).x);
            let rim=pow(1.0-abs(dot(n,rd)),2.0);
            if hit.y<0.5 {
                let field=fxFold(fxRotate(0.17*time)*p.xz,9.0);
                let lum=max(0.0,dot(n,normalize(sun-p)));
                let glyph=abs(max(abs(field.x-0.264),abs(field.y))-0.009);
                let ribs=abs(fract(p.y*21.0)-0.5);
                let lines=select(0.0,1.0,ribs<0.066 || p.y<0.045 || glyph<0.002);
                let trim=fxBrass(n,rd,vec3f(1.0,0.58,0.19));
                col=mix(vec3f(0.084,0.044,0.099)+amber*lum*0.69,trim*1.38,lines);
                col+=vec3f(0.39,0.19,0.096)*rim;
            } else if hit.y<1.5 {
                col=aqua*(0.58+0.68*max(0.0,n.z))+vec3f(rim);
            } else {
                let l=(p.y-sun.y)*2.42+0.5;
                let stripe=abs(fract(p.y*24.0-time*0.07)-0.5);
                let glow=smoothstep(0.176-l*0.26,0.235-l*0.26,stripe);
                col=mix(vec3f(0.99,0.068,0.13),vec3f(1.19,1.07,0.38),l)*mix(0.22,1.1,glow);
                col+=vec3f(1.0,0.59,0.29)*rim;
            }
            break;
        }
        dist+=max(0.00042,hit.x*mix(0.34,0.88,smoothstep(0.25,0.49,world.y)));
    }
    col+=amber*0.32*fxGlow(max(0.0,radiance-0.201),0.023)*smoothstep(-0.28,0.0,depth-dot(sun-ro,rd));
    for(var i=0;i<9;i++){
        let f=f32(i);
        let q=fxPolar(f*fxTau/9.0-time*0.17)*0.264;
        let y=0.403+0.071*cos(2.094395*f+0.94*time);
        let delta=vec3f(q.x,y,q.y)-ro;
        if dot(delta,rd)<depth+0.043 {
            col+=aqua*fxStar(delta,rd,0.0043);
        }
    }
    for(var j=0;j<82;j++){
        let f=f32(j);
        let age=fract(time*0.39+f*0.618);
        let spiral=fxPolar(f*2.84+age*2.05-time*0.14)*(0.296+0.047*sin(f*17.0+age*2.0));
        let offset=vec3f(spiral.x,age*0.51,spiral.y)-ro;
        let shift=dot(offset,rd);
        if shift<depth {
            let w=0.001+0.0011*hash21(vec2f(f,8.0));
            col+=amber*fxStar(offset,rd,w)*sin(age*3.14159)*0.92;
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) - dpdy(rd)) * 0.244;
    return 0.5 * (trace(ro, normalize(rd + offset), time)
                + trace(ro, normalize(rd - offset), time));
}
