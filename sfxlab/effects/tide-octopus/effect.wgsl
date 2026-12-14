// Direct analytic intersections keep the eight articulated arms smooth
// without marching the entire volume for every joint.
fn capsule(o:vec3f,d:vec3f,a:vec3f,b:vec3f,r:f32) -> vec2f {
    let v=b-a;
    let x=o-a;
    let slope=-0.035/20.0;
    let start=r-slope;
    let vv=dot(v,v)-slope*slope;
    let dv=dot(d,v);
    let xv=dot(x,v)+start*slope;
    let A=vv-dv*dv;
    let B=vv*dot(d,x)-xv*dv;
    let C=vv*(dot(x,x)-start*start)-xv*xv;
    let disc=B*B-A*C;
    if disc<0.0 {return vec2f(20.0,0);}
    let depth=select((-B-sqrt(disc))/A,20.0,abs(A)<1e-10);
    let h=xv+depth*dv;
    if depth>0.0 && h>0.0 && h<vv {return vec2f(depth,h/vv);}
    let side=select(0.0,1.0,h>0.0);
    let sphere=fxBall(x-v*side,d,start+slope*side);
    return vec2f(select(20.0,sphere.x,sphere.x<sphere.y),side);
}

fn reach(side:f32,u:f32,t:f32) -> vec3f {
    let cycle=side*1.69+3.38*t-u*6.9;
    let turn=fxTau*side/8.0+0.12*sin(cycle)*u;
    let flight=smoothstep(0.63,1.0,u);
    let radius=0.052+0.344*u-0.077*flight*(0.74+0.37*cos(cycle));
    let pos=fxPolar(turn)*radius;
    let lift=0.106*(1.0+0.79*cos(cycle))*flight;
    let y=-0.021-0.149*sin(2.17*u)+0.069*u*sin(cycle)+lift;
    return vec3f(pos.x,y,pos.y);
}

fn skin(p:vec3f,n:vec3f,d:vec3f,k:f32,u:f32,t:f32) -> vec3f {
    let ripple=cos(u*12.8-4.0*t+k*0.82);
    let coral=vec3f(0.99,0.24,0.31);
    let opal=vec3f(0.24,0.72,0.93);
    let hue=mix(coral,opal,0.46+0.43*ripple);
    let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
    let gloss=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.42,0.84,0.38)))),19.0);
    let diffuse=max(0.0,dot(n,normalize(vec3f(-0.59,0.79,0.64))));
    let spots=pow(smoothstep(0.65,0.96,noise3(p*142.0)),2.0);
    return hue*(0.47+0.42*diffuse)+vec3f(0.39,0.88,0.95)*(0.63*rim+0.47*spots)+vec3f(0.68*gloss);
}

fn scene(ro:vec3f,rd:vec3f,time:f32) -> vec3f {
    let origin=ro-fxCenter-vec3f(0,0.009+0.033*sin(3.38*time),0);
    let yaw=fxRotate(0.32*sin(1.41*time));
    let a=yaw*origin.xz;
    let b=yaw*rd.xz;
    let o=vec3f(a.x,origin.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    var col=fxFloor(ro,rd,vec3f(0.18,0.043,0.17),0.40);
    let radius=vec3f(0.143,0.165+0.014*sin(3.38*time),0.134);
    let center=vec3f(0,0.104,0);
    let hit=fxBall((o-center)/radius,normalize(d/radius),1.0)/length(d/radius);
    var last=9.0;
    if hit.x<hit.y {
        last=hit.x;
        let p=o+last*d;
        let n=normalize((p-center)/(radius*radius));
        col=skin(p,n,d,0.0,0.67*p.y,time);
        let q=p.xy-vec2f(0,0.192);
        let mark=max(length(q)-0.033,0.031-length(q-vec2f(0.014,0.013)));
        if p.z>0.02 {
            col=mix(col,vec3f(1.0,0.87,0.36),1.0-smoothstep(0.0,0.003,mark));
            let mouth=abs(length(p.xy-vec2f(0,0.071))-0.022);
            if p.y<0.059 {col*=0.31+0.69*smoothstep(0.001,0.003,mouth);}
        }
    }
    for(var side=-1;side<=1;side+=2) {
        let eye=vec3f(0.063*f32(side),0.091,0.115);
        let sphere=fxBall(o-eye,d,0.034);
        if sphere.x<sphere.y && sphere.x<last {
            last=sphere.x;
            let p=o+d*last-eye;
            let iris=fxGlow(length(p.xy)-0.023,0.0027);
            let light=fxGlow(length(p.xy-vec2f(-0.009,0.009)),0.006);
            col=vec3f(0.026,0.018,0.09)+vec3f(0.66,0.33,1.0)*iris+vec3f(0.91*light);
        }
    }

    var bloom=vec3f(0);
    for(var k=0;k<8;k++){
        let f=f32(k);
        var prev=reach(f,0.0,time);
        for(var j=1;j<=20;j++){
            let u=f32(j)/20.0;
            let pt=reach(f,u,time);
            let r=0.045-0.035*u;
            let segment=capsule(o,d,prev,pt,r);
            if segment.x<last {
                last=segment.x;
                let p=o+d*last;
                let n=normalize(p-mix(prev,pt,segment.y));
                let s=u-(1.0-segment.y)/20.0;
                col=skin(p,n,d,f,s,time);
                let radial=fxPolar(f*fxTau/8.0);
                let strip=dot(n.xz,vec2f(-radial.y,radial.x));
                let dots=length(vec2f(fract(14.0*s)-0.5,0.44*strip));
                let sucker=fxGlow(dots-0.108,0.049);
                col+=vec3f(0.94,0.72,0.34)*sucker*0.64;
            }
            prev=pt;
        }
        let offset=prev-o;
        if dot(offset,d)<last+0.015 {
            bloom+=vec3f(0.19,0.71,0.99)*fxGlow(fxRay(offset,d),0.015);
        }
    }
    for(var j=0;j<39;j++) {
        let f=f32(j);
        let age=fract(time*0.42+f*0.618);
        let xz=fxPolar(f*1.397+0.17*sin(8*age))*(0.254+0.088*hash21(vec2f(f,2)));
        let delta=vec3f(xz.x,-0.15+age*0.51,xz.y)-o;
        if dot(d,delta)<last {
            let r=fxRay(delta,d);
            let size=0.003+0.009*hash21(vec2f(f,4));
            let rim=fxGlow(r-size,0.0012);
            let shine=fxGlow(fxRay(delta-vec3f(-0.39,0.57,0.0)*size,d),0.002);
            col+=(vec3f(0.19,0.59,0.95)*rim+0.76*shine)*sin(age*3.14159);
        }
    }
    return col+bloom;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
