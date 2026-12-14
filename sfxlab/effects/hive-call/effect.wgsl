// The open ends of the comb have different heights. Keep the nearest wall
// across neighbouring axial cells, including any taller adjacent prism.
fn hexcell(p:vec3f,t:f32)->vec3f {
    var hit=vec3f(1.0,0.0,0.0);
    for(var j=-2;j<=2;j++){
        for(var i=max(-2,-2-j);i<=min(2,2-j);i++){
            let cell=vec2f(f32(i)+0.5*f32(j),0.5*f32(j));
            let q=abs(p.xy-vec2f(0.104,0.180133)*cell);
            let wall=max(q.x,dot(q,vec2f(0.5,0.866025)));
            if wall-0.052>=hit.x {continue;}
            let seed=hash21(cell+vec2f(5,1));
            let height=0.041+0.014*seed+0.014*sin(t*2.7+seed*4.0);
            let rim=max(abs(wall-0.046)-0.004,abs(p.z)-height)-0.0016;
            let drop=0.63+0.28*sin(t*2.74+seed*17.0);
            let f=min(1.0,wall/0.044);
            let liquid=max(wall-0.043,abs(p.z)-height*drop-0.007*f*f*f*f);
            let dist=min(rim,liquid);
            if dist<hit.x {hit=vec3f(dist,select(1.0,2.0,liquid<rim),seed);}
        }
    }
    return hit;
}

fn beePart(ro:vec3f,d:vec3f,center:vec3f,radii:vec3f)->vec4f {
    let p=(ro-center)/radii;
    let v=d/radii;
    let hit=fxBall(p,normalize(v),1.0);
    if hit.x>hit.y {return vec4f(0,0,0,6);}
    let depth=hit.x/length(v);
    let normal=normalize((p+v*depth)/radii);
    return vec4f(normal,depth);
}

fn swarm(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let gold=vec3f(1.0,0.59,0.11);
    let honey=vec3f(0.86,0.244,0.027);
    let center=vec3f(0.0,0.39+0.021*sin(t*2.31),0);
    let spin=fxRotate(0.31+0.39*sin(t*0.89));
    let u=spin*(ro-center).xz;
    let v=spin*rd.xz;
    let o=vec3f(u.x,ro.y-center.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    var color=fxFloor(ro,rd,vec3f(0.16,0.066,0.012),0.31);
    let bounds=boxRange(o,d,vec3f(-0.279,-0.27,-0.18),vec3f(0.279,0.27,0.18));
    var z=bounds.x;
    var stop=6.0;
    for(var i=0;i<136 && z<bounds.y;i++){
        let p=o+d*z;
        let h=hexcell(p,t);
        if h.x<0.00039 {
            let e=vec2f(0.00061,-0.00061);
            let n=normalize(e.xyy*hexcell(p+e.xyy,t).x + e.yyx*hexcell(p+e.yyx,t).x
                     +e.yxy*hexcell(p+e.yxy,t).x + e.xxx*hexcell(p+e.xxx,t).x);
            let edge=pow(clamp(1.0+dot(n,d),0.0,1.0),2.0);
            if h.y==1.0 {
                color=fxBrass(n,d,gold)*0.72+honey*0.18;
            } else {
                let gleam=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(0.24,0.36,0.91)))),11.0);
                color=mix(honey,gold,0.44+0.43*sin(t*2.91+9.0*h.z));
                color*=0.69+0.43*noise3(p*31.0);
                color+=gold*pow(0.5+0.5*sin(t*4.3+h.z*11.9),11.0)*0.83;
                color+=vec3f(0.79,0.57,0.22)*(0.62*gleam+0.69*edge);
            }
            stop=z;
            break;
        }
        z+=h.x*0.94;
    }
    for(var j=0;j<7;j++){
        let f=f32(j);
        let angle=f*fxTau/7.0+t*1.13+0.12*sin(f+t);
        let radial=fxPolar(angle);
        let pos=vec3f(radial.x*(0.341+0.031*sin(2.2*t)),0.238*sin(1.88*t+f*2.6+0.5)-0.045,radial.y*0.323);
        for(var m=1; m<=8; m++){
            let age=f32(m)*0.033;
            let tail=fxPolar(angle-age*1.55)*0.347;
            let dust=vec3f(tail.x,0.238*sin(1.88*(t-age)+f*2.6+0.5)-0.045,tail.y)-o;
            if dot(dust,d)<stop {color+=gold*fxGlow(fxRay(dust,d),0.0028)*(0.64-2.1*age);}
        }
        if fxRay(pos-o,d)>0.162 {continue;}
        let axisX=normalize(vec3f(-radial.y,0.23*cos(1.88*t+f*2.6),radial.x));
        let axisZ=normalize(cross(axisX,vec3f(0,1,0)));
        let axisY=cross(axisZ,axisX);
        let basis=transpose(mat3x3f(axisX,axisY,axisZ));
        let eye=basis*(o-pos);
        let ray=basis*d;
        let body=beePart(eye,ray,vec3f(0),vec3f(0.041,0.026,0.026));
        let head=beePart(eye,ray,vec3f(0.033,0.005,0),vec3f(0.019));
        if body.w<stop {
            stop=body.w;
            let x=(eye+ray*stop).x;
            color=select(gold,vec3f(0.142,0.067,0.022),sin(202.0*x)>0.0)*(0.71+0.28*body.y);
        }
        if head.w<stop {
            stop=head.w;
            color=vec3f(0.16,0.084,0.026)+vec3f(0.46)*pow(max(0.0,head.y),4.0);
        }
        for(var side=-1;side<=1;side+=2){
            let k=f32(side);
            let pupil=beePart(eye,ray,vec3f(0.044,0.012,k*0.012),vec3f(0.0075));
            if pupil.w<stop {
                stop=pupil.w;
                color=vec3f(0.039,0.018,0.057)+0.58*pow(max(0.0,pupil.y),5.0);
            }
            let antenna=fxTrail(eye,ray,vec3f(0.038,0.02,k*0.005),vec3f(0.057,0.044,k*0.012));
            if antenna.z<stop && antenna.x<0.0017 {color=gold*0.91;stop=antenna.z;}
            let flap=fxRotate(k*(0.58+0.52*sin(26.0*t+f*2.28)));
            let wingO=vec3f(eye.x,flap*(eye.yz-vec2f(0.014,0)));
            let wingD=vec3f(ray.x,flap*ray.yz);
            let wing=beePart(wingO,wingD,vec3f(-0.015,0,k*0.033),vec3f(0.026,0.003,0.046));
            if wing.w<stop{
                let shine=pow(clamp(1.0+dot(wing.xyz,wingD),0.0,1.0),1.8);
                color=mix(color,vec3f(0.43,0.91,0.94),0.52+0.45*shine);
                stop=wing.w;
            }
        }
        color+=gold*0.21*exp(-266.0*pow(fxRay(pos-o,d),2.0));
    }
    for(var i=-1;i<=1;i++){
        let f=f32(i);
        let age=fract(t*0.83+f*0.34);
        let pos=vec3f(0.102*f,-0.211-0.166*age*age,0);
        let splash=fxPlane(ro,rd,vec3f(0,1,0),0.003);
        if splash>0 && splash<stop {
            let q=(o+d*splash).xz-pos.xz;
            color+=gold*fxGlow(length(q)-0.091*age,0.0028)*(1.0-age);
        }
        let drop=beePart(o,d,pos,vec3f(0.015,0.022,0.015));
        if drop.w<stop {
            stop=drop.w;
            color=gold+vec3f(0.49)*max(0.0,drop.x);
        }
    }
    return color;
}

fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let delta=0.22*(dpdx(rd)+dpdy(rd));
    return 0.5*(swarm(ro,normalize(rd+delta),t)+swarm(ro,normalize(rd-delta),t));
}
