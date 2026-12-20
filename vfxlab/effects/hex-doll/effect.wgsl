fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}

fn smoothMin(a: f32, b: f32, k: f32) -> f32 {
    let u=max(k-abs(a-b),0.0)/k;
    return min(a,b)-0.25*u*u*k;
}

fn doll(p: vec3f, twitch: f32) -> vec2f {
    let body=length(p*vec3f(1,0.69,1.31))-0.106;
    let side=select(-1.0,1.0,p.x>0.0);
    let q=vec3f(abs(p.x),p.y,p.z);
    let thigh=fxRod(q,vec3f(0.05,-0.091,0),vec3f(0.104,-0.227+side*twitch*0.061,0.023+0.053*twitch))-0.047;
    let arm=fxRod(q,vec3f(0.068,0.048,0),vec3f(0.227,0.096+0.121*twitch*side,0.016-0.078*twitch))-0.043;
    let stuffing=smoothMin(body,min(arm,thigh),0.029);
    var hit=vec2f(stuffing,1);
    let head=p-vec3f(0,0.209,0.013);
    let face=length(head*vec3f(0.96,1,1.04))-0.129;
    hit=unite(hit,vec2f(face*0.95,2));
    let eye=head-vec3f(-0.051,0.018,0.11);
    let local=vec3f(0.92*eye.x+0.392*eye.z,eye.y,0.92*eye.z-0.392*eye.x);
    let button=max(length(local.xy)-0.039,abs(local.z)-0.009)-0.003;
    let circle=length(vec2f(length(local.xy)-0.032,local.z-0.013))-0.004;
    hit=unite(hit,vec2f(min(button,circle),3));
    let knots=length(vec3f(abs(local.x)-0.011,abs(local.y)-0.011,local.z-0.014))-0.005;
    hit=unite(hit,vec2f(knots,4));
    let scarf=length(vec2f(length(p.xz)-0.083,p.y-0.094+0.14*p.x))-0.017;
    let bow=length(p-vec3f(0.033,0.088,0.084))-0.022;
    hit=unite(hit,vec2f(min(scarf,bow)*0.82,5));
    let heart=p-vec3f(-0.017,0.012,0.081);
    let a=vec3f(abs(heart.x),heart.y,heart.z);
    let felt=length(vec3f(a.x-0.02,a.y-0.014,a.z*2.1))-0.0205;
    let point=max(abs(a.z)-0.008,max(a.x-0.034-0.8*a.y,a.y-0.006));
    return unite(hit,vec2f(min(felt*0.44,point*0.69),5));
}

fn curse(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let pulse=pow(0.5+0.5*cos(5.39*time),5.0);
    let twitch=0.36*sin(3.18*time)+0.31*pulse;
    let yaw=0.41*sin(time*1.79);
    let tilt=0.22*sin(time*2.19)-0.19*pulse;
    let axis=vec3f(cos(yaw),0,sin(yaw));
    let basis=mat3x3f(axis*cos(tilt)+vec3f(0,sin(tilt),0),vec3f(0,cos(tilt),0)-axis*sin(tilt),
        vec3f(-sin(yaw),0,cos(yaw)));
    let center=vec3f(0,0.313+0.033*cos(1.83*time),0);
    let o=(ro-center)*basis;
    let d=rd*basis;
    let red=vec3f(1.13,0.037,0.092);
    let straw=vec3f(0.86,0.61,0.346);
    let thread=vec3f(0.093,0.026,0.032);
    let violet=vec3f(0.522,0.092,0.916);
    let span=fxBall(o,d,0.414);
    var color=fxFloor(ro,rd,violet*(0.17+0.27*pulse),0.285);
    var t=span.x;
    var depth=9.0;
    for(var i=0;i<113 && t<span.y;i++){
        let p=o+d*t;
        let h=doll(p,twitch);
        if h.x<0.00046 {
            depth=t;
            let e=vec2f(0.00059,-0.00059);
            let n=normalize(e.xyy*doll(p+e.xyy,twitch).x+e.yyx*doll(p+e.yyx,twitch).x
                +e.yxy*doll(p+e.yxy,twitch).x+e.xxx*doll(p+e.xxx,twitch).x);
            let key=max(0.0,dot(n,normalize(vec3f(-0.49,0.81,0.67))));
            let edge=pow(clamp(1.0+dot(d,n),0,1),2.7);
            let weave=sin(557.0*p.y+2.6*cos(27.0*p.z))*cos(511.0*p.x+79.0*p.z);
            let fleck=noise3(p*139.0);
            color=straw*(0.27+0.64*key)*(0.71+0.39*fleck+0.14*weave)+violet*edge*0.42;
            if h.y<=2 {
                let v=abs(p.z-0.011);
                let threadline=abs(fract((p.x+p.y+0.6*p.z)*56.0)-0.5)*0.016;
                let hem=min(v-0.0018,max(v-0.011,threadline-0.002));
                color=mix(thread,color,smoothstep(-0.001,0.001,hem));
                if h.y==1 && (p.y< -0.15 || abs(p.x)>0.149) {
                    let band=select(abs(p.y+0.184-0.041*twitch*sign(p.x)),abs(abs(p.x)-0.191),p.y>0);
                    color=mix(color,thread+red*0.32,1.0-smoothstep(0.0023,0.0041,abs(band-0.005)));
                }
            }
            if h.y==2 && p.z>0.051 {
                let q=p.xy-vec2f(0,0.209);
                let x=abs(q-vec2f(0.053,0.017));
                let cross0=max(abs(x.x-x.y)-0.006,max(x.x,x.y)-0.026);
                let lip=q.y+0.053-3.19*q.x*q.x;
                let stitch=abs(fract(q.x*52.0+0.5)-0.5)-0.094;
                let grin=max(abs(lip)-0.0032,abs(q.x)-0.074);
                let marks=max(max(abs(lip)-0.013,abs(q.x)-0.07),stitch*0.019);
                color=mix(color,thread,1.0-smoothstep(-0.001,0.001,min(cross0,min(grin,marks))));
                color+=red*(0.37+0.67*pulse)*fxGlow(max(cross0+0.004,0.0),0.0027);
            }
            if h.y==3 {color=fxBrass(n,d,vec3f(0.124,0.039,0.281));}
            if h.y==4 {color=straw*(0.69+0.33*key);}
            if h.y==5 {
                color=red*(0.37+0.42*key+0.29*pulse+0.18*weave);
                if p.y<0.065 {
                    let q=p.xy-vec2f(-0.017,0.012);
                    let edge0=abs(abs(q.x)-0.027-0.8*q.y);
                    let stitches=abs(fract(q.y*102.0)-0.5);
                    if q.y<0.001 && stitches<0.17 {color+=straw*0.74*fxGlow(edge0,0.0016);}
                }
            }
            break;
        }
        t+=h.x*0.81;
    }
    // Enchanted pins approach the heart, hesitate, then eject in sequence.
    for(var k=0;k<7;k++){
        let id=f32(k);
        let a=id*fxTau/7.0+0.232;
        let outward=fxPolar(a);
        let tip=vec3f(0,0.006,0.052);
        let axis0=normalize(vec3f(outward.x*1.17,outward.y*0.87,-0.11+0.63*cos(id*3.2+time*0.61)));
        let stroke=0.5+0.5*sin(time*4.31+id*2.73);
        let start=tip+axis0*(0.053+0.174*stroke);
        let end=start+axis0*0.159;
        let pin=fxTrail(o,d,start,end);
        let radius=0.0017+0.0034*pin.y;
        if pin.z<depth {
            let mask=1.0-smoothstep(radius-0.0009,radius+0.0009,pin.x);
            if mask>0.86 {depth=pin.z;}
            color=mix(color,vec3f(0.91,0.86,0.79)*(0.42+0.46*cos(pin.x*357.0)),mask);
        }
        let sphere=fxBall(o-end,d,0.024);
        if sphere.y>0 && sphere.x<depth {
            depth=sphere.x;
            let n=normalize(o+d*depth-end);
            color=fxBrass(n,d,select(red,violet,k%2==0));
        }
        if dot(end-o,d)<depth+0.026 {
            color+=red*fxGlow(fxRay(end-o,d),0.017)*0.28;
        }
    }
    let heart=vec3f(-0.017,0.012,0.090)-o;
    if dot(heart,d)<depth+0.039 {color+=red*fxStar(heart,d,0.008)*(0.17+0.61*pulse);}
    for(var i=0;i<53;i++){
        let id=f32(i);
        let u=fract(time*0.37+id*0.618);
        let ring=fxPolar(id*1.73+u*2.63)*(0.21+0.157*hash21(vec2f(id,7.28)));
        let delta=vec3f(ring.x,0.65*u-0.313,ring.y)-o;
        if dot(delta,d)<depth {
            let glow=fxGlow(fxRay(delta,d),0.0023+0.0018*pulse);
            color+=mix(red,violet,0.31+0.41*u)*glow*sin(3.14159*u);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(curse(ro,normalize(rd+e),time)+curse(ro,normalize(rd-e),time));
}
