// A blade has one flat panel and a folded return flap. Barycentric
// coordinates carry the painted gilt lines all the way to the tip.
struct Layer {
    depth:f32,
    color:vec3f
}

const gold=vec3f(1,0.55,0.14);
const white=vec3f(0.88,0.97,1.0);

fn panel(layer:ptr<function,Layer>,o:vec3f,d:vec3f,a:vec3f,b:vec3f,c:vec3f,paint:vec3f,tri:f32){
    let ba=b-a;
    let ca=c-a;
    let n=cross(ba,ca);
    let t=fxPlane(o-a,d,n,0.0);
    if t<=0.0 || t>=(*layer).depth {return;}
    let p=o+t*d-a;
    let u=dot(cross(p,ca),n)/dot(n,n);
    let v=dot(cross(ba,p),n)/dot(n,n);
    let w=1.0-u-v;
    if min(min(u,v),w)<0.0 {return;}
    let normal=normalize(n)*sign(-dot(n,d));
    let rim=min(min(u,v),w);
    let seam=1.0-smoothstep(0.014,0.034,abs(rim-0.071));
    let diamond=abs(abs(u-0.34)+abs(v-0.34)-0.122);
    let emblem=1.0-smoothstep(0.012,0.026,diamond);
    let edge=max(1.0-smoothstep(0.01,0.033,rim),max(emblem,seam));
    let pigment=mix(paint,gold*1.14,edge);
    let silk=0.91+noise3((p+a)*146.0)*0.16;
    let diffuse=0.47+0.34*dot(normal,normalize(vec3f(0.47,1.0,0.49)));
    (*layer).color=(pigment*diffuse+fxBrass(normal,d,pigment)*0.61)*silk*(0.87+0.22*tri);
    (*layer).depth=t;
}

fn bead(layer:ptr<function,Layer>,o:vec3f,d:vec3f,at:vec3f,r:f32,paint:vec3f){
    let hit=fxBall(o-at,d,r);
    if hit.x<hit.y && hit.x<(*layer).depth {
        (*layer).depth=hit.x;
        let n=normalize(o+d*hit.x-at);
        (*layer).color=fxBrass(n,d,paint)+paint*0.19;
    }
}

fn windRay(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let spin=3.71*t+0.63*sin(2.49*t);
    let pivot=vec3f(0,0.379,0);
    let yaw=fxRotate(0.34+0.38*sin(t*1.65));
    let tilt=fxRotate(0.029+0.17*sin(1.87*t));
    let v=yaw*(ro-pivot).xz;
    let w=yaw*rd.xz;
    let o=vec3f(v.x,tilt*vec2f(ro.y-pivot.y,v.y));
    let d=vec3f(w.x,tilt*vec2f(rd.y,w.y));
    var layer=Layer(32.0,fxFloor(ro,rd,vec3f(0.07,0.16,0.16),0.28));
    let handle=fxTrail(o,d,vec3f(0,-0.343,-0.043),vec3f(0,0,-0.043));
    if handle.x<0.008 {
        layer.color=gold*(0.68+0.41*cos(handle.x*378.0)+0.16*sin(handle.y*71.0));
        layer.depth=handle.z;
    }
    bead(&layer,o,d,vec3f(0,-0.343,-0.043),0.017,gold);
    bead(&layer,o,d,vec3f(0,0,-0.031),0.032,gold);
    let axle=fxTrail(o,d,vec3f(0,0,-0.04),vec3f(0,0,0.052));
    if axle.x<0.015 && axle.z<layer.depth {
        layer.color=gold*(1.27-axle.x*47.0);
        layer.depth=axle.z;
    }
    var wind=vec3f(0);
    for(var i=0;i<6;i++) {
        let k=f32(i);
        let angle=k*fxTau/6.0+spin;
        let rot=fxRotate(angle);
        let root=vec3f(0,0,0.019);
        let a=vec3f(rot*vec2f(0.251,-0.135),-0.019);
        let b=vec3f(rot*vec2f(0.199,0.055),0.043);
        let c=vec3f(rot*vec2f(0.087,0.046),0.079);
        let tip=vec3f(rot*vec2f(0.012,0.002),0.038);
        let tone=0.5+0.5*cos(k*2.0944);
        let paint=mix(vec3f(0.091,0.85,0.72),vec3f(0.88,0.095,0.21),tone);
        panel(&layer,o,d,root,a,b,paint,1.0);
        panel(&layer,o,d,root,b,c,mix(paint,white,0.41),0.0);
        panel(&layer,o,d,root,c,tip,paint,0.5);
        let hue=mix(paint,white,0.29);
        var last=a;
        var dist=1.0;
        var u=0.0;
        for(var j=1;j<=15;j++){
            let h=f32(j)/15.0;
            let radius=length(a.xy)+h*0.072;
            let point=vec3f(radius*fxPolar(angle-0.493-h*1.76),-0.019+0.084*sin(h*3.67+k)*sin(h*2.31));
            let trail=fxTrail(o,d,last,point);
            if trail.x<dist {dist=trail.x;u=h+(trail.y-1.0)/15.0;}
            last=point;
        }
        wind+=hue*(fxStar(a-o,d,0.006)+fxGlow(dist,0.003)*(1.0-u));
    }
    bead(&layer,o,d,vec3f(0,0,0.051),0.044,gold);
    bead(&layer,o,d,vec3f(0,0,0.078),0.026,vec3f(0.07,0.77,0.76));
    wind+=vec3f(0.34,1,0.84)*fxStar(vec3f(0,0,0.104)-o,d,0.0069);
    for(var i=0;i<65;i++){
        let k=f32(i);
        let h=fract(t*0.75+hash21(vec2f(k,0.92)));
        let r=0.169+0.144*hash21(vec2f(k,4.13));
        let p=vec3f(fxPolar(spin*0.71+2.4*k)*r,h*0.58-0.29);
        if dot(p-o,d)<layer.depth {
            wind+=mix(white,gold,0.5+0.5*cos(k))*sin(h*3.14159)*fxStar(p-o,d,0.0018);
        }
    }
    return layer.color+wind;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let r=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(windRay(ro,normalize(rd+r),time)+windRay(ro,normalize(rd-r),time));
}
