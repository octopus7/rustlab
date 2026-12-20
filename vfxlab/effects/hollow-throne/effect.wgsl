fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}



fn seat(p: vec3f, time: f32) -> vec2f {
    let q=vec3f(abs(p.x),p.y,p.z);
    let x=q.x;
    let y=q.y;
    let z=q.z;
    let platform=fxBox(p-vec3f(0,0.035,0),vec3f(0.258,0.026,0.195))-0.009;
    let riser=fxBox(p-vec3f(0,0.079,-0.024),vec3f(0.213,0.021,0.158))-0.007;
    var h=vec2f(min(platform,riser),1);
    let plinth=fxBox(p-vec3f(0,0.059,0),vec3f(0.25,0.007,0.192))-0.004;
    h=unite(h,vec2f(plinth,2));
    let cloth=fxBox(p-vec3f(0,0.151,-0.008),vec3f(0.181,0.033,0.121))-0.018;
    h=unite(h,vec2f(cloth,3));
    let leg=fxBox(q-vec3f(0.164,0.173,0.096),vec3f(0.032,0.082,0.031))-0.008;
    let side=fxBox(q-vec3f(0.166,0.246,-0.019),vec3f(0.033,0.018,0.123))-0.009;
    h=unite(h,vec2f(min(leg,side),1));
    let pommel=length(q-vec3f(0.165,0.258,0.123))-0.041;
    let jewel=length(q-vec3f(0.165,0.259,0.157))-0.021;
    let edge=fxBox(q-vec3f(0.164,0.193,0.096),vec3f(0.046,0.008,0.043))-0.003;
    h=unite(h,vec2f(min(pommel,edge),2));
    h=unite(h,vec2f(jewel,4));
    let lean=z+0.119+0.16*(y-0.19);
    let panel=max(max(x-0.151,abs(lean)-0.025),max(0.119-y,y-0.544+0.52*x));
    h=unite(h,vec2f(panel*0.82,3));
    // Nine obsidian spires arc behind the velvet upholstery.
    let id=round(clamp((x-0.32*(y-0.25)*x)/0.049,0,4));
    let height=0.654-0.053*id+0.051*select(0.0,1.0,id==4.0);
    let span=0.049*id*(1.0+0.32*(y-0.25));
    let r=length(vec2f(x-span,lean+0.026));
    let spine=max(max(r-0.029+0.22*max(0.0,y-height+0.128),0.083-y),y-height);
    let collar=length(vec2f(r-0.022,y-height+0.098))-0.008;
    h=unite(h,vec2f(spine*0.83,1));
    h=unite(h,vec2f(collar*0.83,2));
    let point=length(vec2f(r,y-height))-0.009;
    h=unite(h,vec2f(point,4));
    let center=vec3f(0,0.477+0.034*cos(2.41*time),0.052);
    let c=p-center;
    let fold=fxFold(fxRotate(time*0.81)*c.xz,8.0);
    let band=length(vec2f(length(c.xz)-0.103,c.y))-0.014;
    let spike=length(vec2f(fold.x-0.101-0.23*c.y,fold.y*0.53))-0.019+0.205*c.y;
    let crown=max(spike,max(-c.y,c.y-0.104));
    h=unite(h,vec2f(min(band,crown*0.86),2));
    let gem=length(vec3f(fold.x-0.116,fold.y,c.y-0.012))-0.013;
    return unite(h,vec2f(gem,4));
}

fn monarch(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let yaw=0.36*sin(time*0.91);
    let a=fxRotate(yaw)*ro.xz;
    let b=fxRotate(yaw)*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    let red=vec3f(1.19,0.047,0.137);
    let violet=vec3f(0.524,0.091,1.07);
    let gold=vec3f(0.981,0.527,0.137);
    let span=boxRange(o,d,vec3f(-0.293,0,-0.281),vec3f(0.293,0.691,0.247));
    var t=span.x;
    var depth=9.0;
    var color=fxFloor(ro,rd,violet*0.18,0.343);
    for(var k=0;k<128 && t<span.y;k++){
        let p=o+d*t;
        let h=seat(p,time);
        if h.x<0.00039 {
            depth=t;
            let e=vec2f(0.00054,-0.00054);
            let n=normalize(e.xyy*seat(p+e.xyy,time).x+e.yyx*seat(p+e.yyx,time).x
                +e.yxy*seat(p+e.yxy,time).x+e.xxx*seat(p+e.xxx,time).x);
            let rim=pow(clamp(1.0+dot(n,d),0,1),2.2);
            let lit=max(0.0,dot(n,normalize(vec3f(-0.49,0.76,0.51))));
            let speck=fbm3(p*61.0);
            color=fxBrass(n,d,vec3f(0.069,0.051,0.129))*(0.64+0.34*speck);
            if h.y==2 {color=fxBrass(n,d,gold)*(0.76+0.31*speck);}
            if h.y==3 {
                let v=p.y+0.53*p.z;
                let seam=min(abs(fract((p.x-v)*14.0)-0.5),abs(fract((p.x+v)*14.0)-0.5));
                color=vec3f(0.43,0.017,0.096)*(0.59+0.54*lit+0.19*speck-0.36*fxGlow(seam,0.031));
            }
            if h.y==4 {
                let spec=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.51,0.53,0.67)))),11.0);
                color=red*(0.38+0.57*lit)+gold*rim+vec3f(0.89,0.74,0.61)*spec;
            }
            color+=violet*rim*0.26;
            break;
        }
        t+=h.x*0.81;
    }
    // Smoke briefly gathers into a face below the floating crown.
    let head=vec3f(0,0.403+0.034*cos(2.41*time),0.058);
    let extent=min(depth,span.y)-span.x;
    if extent>0 {
        let ds=extent/71.0;
        var trans=1.0;
        var fog=vec3f(0);
        for(var j=0;j<71;j++){
            let p=o+(span.x+(f32(j)+0.5)*ds)*d;
            let q=p-head;
            let mist=fbm3(18.0*p-vec3f(0,time*2.71,0));
            let body=length((q+vec3f(0,0.114,0.014))*vec3f(0.82,0.66,1.16));
            let robe=smoothstep(0.029,0.138,-q.y)*exp(-10.0*body)*mist;
            let shell=length(q*vec3f(1,0.87,1.07))-0.076+0.024*(mist-0.5);
            let skull=fxGlow(shell,0.012);
            let face=length(vec3f(abs(q.x)-0.033,q.y-0.011,q.z-0.068));
            let mask=smoothstep(0.012,0.026,face);
            let bodyMask=1.0-smoothstep(-0.024,0.003,shell);
            fog+=ds*trans*violet*(skull*mask*5.61+robe*13.4);
            trans*=exp(-ds*(bodyMask*25.0+19.0*robe+42.0*(1.0-mask)));
        }
        color=color*trans+fog;
    }
    for(var j=0;j<2;j++){
        let eye=head+vec3f(select(-0.032,0.032,j==1),0.011,0.063)-o;
        if dot(eye,d)<depth {color+=vec3f(1.44,0.32,0.076)*fxStar(eye,d,0.0064);}
    }
    for(var i=0;i<68;i++){
        let id=f32(i);
        let age=fract(0.31*time+id*0.618);
        let radius=0.245+0.12*hash21(vec2f(id,4.12));
        let q=fxPolar(id*1.73+age*2.63)*radius;
        let delta=vec3f(q.x,0.07+age*0.562,q.y)-o;
        if dot(delta,d)<depth {
            color+=mix(red,gold,age)*fxGlow(fxRay(delta,d),0.0028)*sin(3.14159*age);
        }
    }
    return color;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)+dpdy(rd));
    return 0.5*(monarch(ro,normalize(rd+e),time)+monarch(ro,normalize(rd-e),time));
}
