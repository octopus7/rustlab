fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}

fn smoothMin(a: f32, b: f32, k: f32) -> f32 {
    let u=max(k-abs(a-b),0.0)/k;
    return min(a,b)-0.25*u*u*k;
}

fn judge(p: vec3f, cry: f32) -> vec2f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let skull=length(q*vec3f(1.03,0.88,1.0))-0.132;
    let cheek=length((q-vec3f(0.078,-0.023,0.062))*vec3f(0.92,1,1.01))-0.061;
    let u=clamp((p.z-0.058)/0.184,0,1);
    let muzzle=length(vec2f(q.x,p.y+0.032+0.028*u))-0.093+0.046*u;
    let snout=max(muzzle,abs(p.z-0.146)-0.089);
    let upper=max(snout,-0.071-p.y-0.006*u);
    let nose=length((p-vec3f(0,-0.043,0.231))*vec3f(1,1.46,1.41))-0.049;
    let jaw=fxRod(p,vec3f(0,-0.099,0.048),vec3f(0,-0.093-0.041*cry,0.207))-0.028;
    let brow=fxRod(q,vec3f(0.034,0.046,0.116),vec3f(0.118,0.061,0.065))-0.011;
    let face=smoothMin(upper,smoothMin(skull,cheek,0.027),0.034);
    var hit=vec2f(min(face,jaw)*0.72,1);
    hit=unite(hit,vec2f(nose*0.69,2));
    hit=unite(hit,vec2f(brow,3));
    let eye=q-vec3f(0.068,0.021,0.117);
    let fang=length(vec2f(q.x-0.046,q.z-0.154))-0.012+(-q.y-0.069)*0.25;
    hit=unite(hit,vec2f(max(fang,abs(p.y+0.085)-0.019)*0.72,7));
    let iris=length(vec3f(eye.x,(eye.y-0.31*eye.x)*2.3,eye.z*1.59))-0.034;
    hit=unite(hit,vec2f(iris*0.4,4));
    let ear=q-vec3f(0.099,0.083,-0.018);
    let tip=clamp(ear.y/0.208,0,1);
    let cross0=length(vec2f(ear.x-0.044*tip,1.34*ear.z))-0.056*(1.0-tip);
    let ears=max(cross0,abs(ear.y-0.104)-0.104);
    hit=unite(hit,vec2f(ears*0.67,1));
    let inset=length(vec2f(ear.x-0.044*tip,(ear.z-0.036*(1.0-tip))*1.87))-0.031*(1.0-tip);
    hit=unite(hit,vec2f(max(inset,abs(ear.y-0.101)-0.081)*0.48,3));
    // Festooned nemes headcloth flares at the shoulders.
    let b=clamp((0.051-p.y)/0.284,0,1);
    let crown=length((p-vec3f(0,0,-0.066))*vec3f(0.96,0.93,1.19))-0.162;
    let fabric=length(vec2f(q.x-0.118-0.091*b,q.z+0.073-0.093*b*b))-0.067+0.012*b;
    let panel=max(fabric,abs(p.y+0.086)-0.151);
    hit=unite(hit,vec2f(smoothMin(crown,panel,0.041)*0.63,5));
    let neck=max(length(p.xz)-0.116,abs(p.y+0.164)-0.076);
    let collar=max(length(p.xz)-0.168+0.73*(p.y+0.213),abs(p.y+0.183)-0.058);
    hit=unite(hit,vec2f(neck,1));
    hit=unite(hit,vec2f(collar*0.68,6));
    let pendant=length((p-vec3f(0,-0.201,0.167))*vec3f(1.11,0.88,1.39))-0.038;
    hit=unite(hit,vec2f(pendant*0.59,4));
    let forehead=length((p-vec3f(0,0.091,0.107))*vec3f(1.37,0.86,1.2))-0.035;
    return unite(hit,vec2f(forehead*0.67,3));
}

fn verdict(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let yaw=0.59+0.47*sin(time*1.51);
    let angle=-0.04+0.14*cos(2.08*time);
    let front=vec3f(sin(yaw),0,cos(yaw));
    let up=vec3f(0,1,0);
    let basis=mat3x3f(cross(up,front),up*cos(angle)-front*sin(angle),front*cos(angle)+up*sin(angle));
    let o=(ro-vec3f(0,0.344+0.021*sin(time*2.7),0))*basis;
    let d=rd*basis;
    let cry=pow(0.5+0.5*cos(time*3.39),3.0);
    let gold=vec3f(0.987,0.541,0.112);
    let jade=vec3f(0.079,1.041,0.879);
    let lapis=vec3f(0.027,0.129,0.391);
    var color=fxFloor(ro,rd,gold*0.116,0.318);
    var depth=9.0;
    let range=fxBall(o,d,0.402);
    var t=range.x;
    for(var k=0;k<137 && t<range.y;k++){
        let p=o+t*d;
        let h=judge(p,cry);
        if h.x<0.0004 {
            depth=t;
            let e=vec2f(0.00062,-0.00062);
            let n=normalize(e.xyy*judge(p+e.xyy,cry).x+e.yyx*judge(p+e.yyx,cry).x
                +e.yxy*judge(p+e.yxy,cry).x+e.xxx*judge(p+e.xxx,cry).x);
            let key=max(0.0,dot(n,normalize(vec3f(-0.56,0.71,0.62))));
            let rim=pow(clamp(1.0+dot(n,d),0,1),2.81);
            let stone=vec3f(0.032,0.035,0.064);
            let worn=0.68+0.44*fbm3(p*77.0);
            let brass=fxBrass(n,d,gold)*worn;
            color=stone+vec3f(0.105,0.109,0.154)*key+vec3f(0.12,0.16,0.19)*rim;
            if h.y==1 {
                let eye=abs(p.x)-0.067;
                let kohl=abs(eye-0.33*(p.y-0.003));
                if p.y<0.023 && p.y> -0.069 && p.z>0.093 {
                    color+=gold*0.58*fxGlow(kohl,0.0029);
                }
            }
            if h.y==2 {color=fxBrass(n,d,stone);}
            if h.y==3 {color=brass;}
            if h.y==4 {
                color=jade*(0.39+0.47*key+0.53*rim+0.14*cry);
                let spec=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.41,0.56,0.76)))),11.0);
                color+=vec3f(0.71,0.98,0.91)*spec;
                if p.y<0.0 {color+=gold*fxGlow(length((p.xy+vec2f(0,0.201))*vec2f(1.11,0.88))-0.029,0.0022);}
                if p.y>0 && abs(abs(p.x)-0.069)<0.005 {color*=0.18;}
            }
            if h.y==7 {color=vec3f(0.87,0.81,0.64)*(0.39+0.59*key);}
            if h.y==5 {
                let stripe=abs(fract(p.y*27.0+0.59*abs(p.x))-0.5);
                color=mix(lapis*(0.39+key),brass,smoothstep(0.23,0.28,stripe));
            }
            if h.y==6 {
                let q=fxFold(p.xz,32);
                let mark=abs(fract(34.0*p.y)-0.5);
                let tile=select(lapis,jade*0.56,cos(q.z*3.14159)>0);
                color=mix(tile*(0.53+0.42*key),brass,smoothstep(0.31,0.39,mark));
            }
            break;
        }
        t+=h.x*0.83;
    }
    // The solar disk turns independently behind the jackal's ears.
    let plane=fxPlane(o,d,vec3f(0,0,1),-0.242);
    if plane>0 && plane<depth {
        let p=o+d*plane;
        let q=fxFold(fxRotate(0.43*time)*p.xy,24.0);
        let r=length(p.xy);
        let notch=abs(q.x-0.298)+1.03*abs(q.y);
        color+=gold*(0.63*fxGlow(r-0.267,0.0021)+0.81*fxGlow(r-0.337,0.0024));
        color+=gold*fxGlow(notch-0.027,0.0016)+jade*0.69*fxGlow(notch,0.007);
    }
    for(var j=0;j<2;j++){
        let eye=vec3f(select(-0.069,0.069,j==1),0.022,0.136)-o;
        if dot(eye,d)<depth+0.016 {color+=jade*fxStar(eye,d,0.005)*0.61;}
    }
    for(var j=0;j<62;j++){
        let id=f32(j);
        let age=fract(0.237*time+id*0.618);
        let orbit=fxPolar(id*1.837+age*2.4)*(0.271+0.069*hash21(vec2f(id,7.94)));
        let v=vec3f(orbit.x,age*0.589-0.309,orbit.y)-o;
        if dot(v,d)<depth {
            color+=mix(gold,jade,0.36*age)*fxGlow(fxRay(v,d),0.0026)*sin(age*3.14159);
        }
    }
    return color;
}
fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)-dpdy(rd));
    let origin=fxCenter+(ro-fxCenter)/0.942;
    return 0.5*(verdict(origin,normalize(rd+e),time)+verdict(origin,normalize(rd-e),time));
}
