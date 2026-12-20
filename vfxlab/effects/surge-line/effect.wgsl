const amber=vec3f(1.0,0.61,0.094);
const lilac=vec3f(0.578,0.167,0.94);
const spark=vec3f(0.97,0.88,1);

// A six-vertex lightning glyph with a raised rim, extruded along the radius.
fn signet(q:vec2f)->f32 {
    let vertices=array<vec2f,6>(
        vec2f(0.061,0.116),vec2f(-0.075,-0.018),vec2f(-0.012,-0.012),
        vec2f(-0.055,-0.119),vec2f(0.074,0.017),vec2f(0.014,0.013));
    var nearest=1.0;
    var inside=false;
    for(var j=0;j<6;j++) {
        let a=vertices[j];
        let b=vertices[(j+1)%6];
        let span=b-a;
        let r=q-a;
        let t=clamp(dot(r,span)/dot(span,span),0.0,1.0);
        nearest=min(nearest,length(r-span*t));
        if (a.y>q.y)!=(b.y>q.y) {
            if q.x<span.x*(q.y-a.y)/span.y+a.x {inside=!inside;}
        }
    }
    return select(nearest,-nearest,inside);
}

fn orbit(p:vec3f,spin:f32)->vec3f {
    let q=fxFold(p.xz,6.0);
    let wave=0.052*sin(q.z*2.0944+spin*2.11);
    let glyph=signet(vec2f(q.y,p.y-wave));
    let shape=max(glyph,abs(q.x-0.245)-0.012)-0.003;
    return vec3f(shape,glyph,q.z);
}

fn charge(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let turn=fxRotate(t*1.33+0.76);
    let tilt=fxRotate(0.52+0.29*sin(t*2.37));
    let pitch=fxRotate(-0.287+0.155*cos(t*1.71));
    let c=pitch*vec2f(ro.y-0.324,ro.z);
    let e0=pitch*rd.yz;
    let a=tilt*vec2f(ro.x,c.x);
    let b=tilt*vec2f(rd.x,e0.x);
    let x=turn*vec2f(a.x,c.y);
    let y=turn*vec2f(b.x,e0.y);
    let o=vec3f(x.x,a.y,x.y);
    let d=vec3f(y.x,b.y,y.y);
    let span=boxRange(o,d,vec3f(-0.294,-0.185,-0.294),vec3f(0.294,0.185,0.294));
    var col=fxFloor(ro,rd,vec3f(0.135,0.082,0.063),0.33);
    var depth=9.0;
    var z=span.x;
    for(var j=0;j<102 && z<span.y;j++) {
        let p=o+d*z;
        let hit=orbit(p,t);
        if hit.x<0.00041 {
            let e=vec2f(0.00047,-0.00047);
            let n=normalize(e.xyy*orbit(p+e.xyy,t).x+e.yyx*orbit(p+e.yyx,t).x
                           +e.yxy*orbit(p+e.yxy,t).x+e.xxx*orbit(p+e.xxx,t).x);
            let energy=pow(0.5+0.5*cos(hit.z*fxTau/6.0-t*3.27),3.0);
            let rim=1.0-smoothstep(0.002,0.006,-hit.y);
            let core=mix(amber,vec3f(0.84,0.111,0.032),0.32+0.29*sin(24.1*p.y+t));
            col=fxBrass(n,d,mix(core,amber,rim))*0.77;
            col+=amber*(0.21+0.57*energy)+spark*rim*0.43;
            depth=z;
            break;
        }
        z+=hit.x*0.78;
    }
    for(var j=0;j<6;j++){
        let k=f32(j);
        let a0=k*fxTau/6.0;
        let power=0.22+0.77*pow(0.5+0.5*cos(a0-t*3.27),3.0);
        var distance=1.0;
        var prior=vec3f(0);
        for(var m=0;m<=28;m++){
            let h=f32(m)/28.0;
            let angle=a0+h*fxTau/6.0;
            let noise=noise3(vec3f(k,f32(m),t*9.3))-0.5;
            let y0=0.052*sin((k+h)*2.0944+t*2.11)+0.072*noise*sin(h*3.14159);
            let q=fxPolar(angle)*(0.245+0.093*sin(h*3.14159)*(0.29+noise));
            let p=vec3f(q.x,y0,q.y);
            if m>0 {
                let wire=fxTrail(o,d,prior,p);
                if wire.z<depth {distance=min(distance,wire.x);}
            }
            prior=p;
        }
        col+=power*(lilac*fxGlow(distance,0.0077)+spark*fxGlow(distance,0.0021));
    }
    for(var j=0;j<3;j++){
        let k=f32(j)-1.0;
        var prior=vec3f(0);
        var line=0.0;
        for(var m=0;m<=54;m++) {
            let h=f32(m)/54.0;
            let q=fxPolar(h*fxTau+k*2.0944-t*2.31)*(0.316-0.106*abs(k));
            let p=vec3f(q.x,0.166*k+0.043*sin(h*12.56-t*2.61),q.y);
            if m>0 {
                let wire=fxTrail(o,d,prior,p);
                if wire.z<depth {
                    line=max(line,fxGlow(wire.x,0.0026)*(1.0-h));
                }
            } else if dot(p-o,d)<depth {col+=amber*fxStar(p-o,d,0.008);}
            prior=p;
        }
        col+=mix(lilac,amber,0.5+0.41*k)*line;
    }
    for(var j=0;j<60;j++) {
        let k=f32(j);
        let h=fract(1.12*t+hash21(vec2f(k,4.43)));
        let q=fxPolar(k*2.41-t*1.71)*(0.23+0.083*hash21(vec2f(3.19,k)));
        let p=vec3f(q.x,0.474*(h-0.5),q.y);
        if dot(p-o,d)<depth {
            col+=mix(amber,lilac,h)*fxStar(p-o,d,0.00227)*sin(h*3.14159);
        }
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(charge(ro,normalize(rd+r),time)+charge(ro,normalize(rd-r),time));
}
