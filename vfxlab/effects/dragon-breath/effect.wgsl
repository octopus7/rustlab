// The lower jaw travels independently from the other pieces. The fire jet
// follows the mask as it rocks forward and forms a turbulent expanding fan.
fn gape(t:f32)->f32 {
    return 0.51+0.46*sin(t*4.3-1.1);
}

fn mask(p:vec3f,t:f32)->vec2f{
    let h=vec3f(p.x,p.y,abs(p.z));
    let jaw=fxRotate(0.14+gape(t)*0.36)*(p.xy-vec2f(0.005,-0.038));
    let snout=fxBox(h-vec3f(0.084,0.019,0),vec3f(0.069,0.018,0.047))-0.025;
    let crown=length(h*vec3f(0.98,0.85,1.0))-0.104;
    let chin=fxBox(vec3f(jaw.x-0.082,jaw.y,h.z),vec3f(0.066,0.004,0.043))-0.018;
    var hit=vec2f(min(crown,min(snout,chin)),0);
    let brow=fxRod(h,vec3f(-0.028,0.102,0.086),vec3f(0.085,0.055,0.078))-0.022;
    let nose=fxRod(h,vec3f(0.131,0.048,0.036),vec3f(0.165,0.057,0.036))-0.016;
    let cheek=fxRod(h,vec3f(-0.073,0.047,0.142),vec3f(0.027,-0.031,0.087))-0.017;
    let trim=min(brow,min(nose,cheek));
    if trim<hit.x {hit=vec2f(trim,1.0);}
    let u=clamp((h.y-0.077)/0.13,0.0,1.0);
    let spike=fxRod(h-vec3f(-0.032,0,0.019)*sin(u*3.14),vec3f(-0.041,0.075,0.052),vec3f(-0.144,0.211,0.121));
    let horn=spike-0.049*(1.0-u)-0.004;
    if horn<hit.x {hit=vec2f(horn*0.56,1.0);}
    let socket=h-vec3f(0.037,0.046,0.091);
    let eye=length(socket*vec3f(0.76,1.13,1.15))-0.026;
    let hole=length(h-vec3f(0.173,0.057,0.043))-0.014;
    let pupil=min(eye,hole);
    if pupil<hit.x {hit=vec2f(pupil,2.0);}
    let fangH=clamp(-h.y/0.062,0.0,1.0);
    let fang=fxRod(h,vec3f(0.151,0.005,0.058),vec3f(0.139,-0.061,0.051))-0.012*(1.0-fangH)-0.001;
    if fang<hit.x {hit=vec2f(fang,3.0);}
    let hinge=length(vec2f(length(h.xy-vec2f(-0.009,-0.017))-0.034,h.z-0.102))-0.009;
    if hinge<hit.x {hit=vec2f(hinge,1.0);}
    return hit;
}

fn breath(p:vec3f,t:f32)->vec2f{
    let s=p.x-0.121;
    let y=p.y+0.031+0.26*s+0.046*gape(t)-0.067*sin(s*9.0-t*8.1)*s;
    let z=p.z+0.097*s*sin(6.0*s-t*4.9);
    return vec2f(y,z);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let surge=gape(time);
    let head=vec3f(-0.258+0.029*surge,0.409+0.061*sin(time*2.1),-0.025);
    let yaw=fxRotate(0.19*sin(1.78*time)-0.188);
    let org=yaw*(ro-head).xz;
    let dir=yaw*rd.xz;
    let o=vec3f(org.x,ro.y-head.y,org.y);
    let d=vec3f(dir.x,rd.y,dir.y);
    let orange=vec3f(1.0,0.197,0.021);
    let honey=vec3f(1.0,0.712,0.097);
    var col=fxFloor(ro,rd,orange*(0.25+0.11*surge),0.39);
    let bounds=boxRange(o,d,vec3f(-0.181,-0.176,-0.19),vec3f(0.191,0.226,0.19));
    var z=8.0;
    var t=bounds.x;
    for(var i=0;i<87 && t<bounds.y;i++){
        let p=o+t*d;
        let h=mask(p,time);
        if h.x<0.00046 {
            z=t;
            let e=vec2f(0.00053,-0.00053);
            let n=normalize(e.xyy*mask(p+e.xyy,time).x+e.yxy*mask(p+e.yxy,time).x
                           +e.xxx*mask(p+e.xxx,time).x+e.yyx*mask(p+e.yyx,time).x);
            let grain=noise3(p*94.0);
            let scales=abs(sin(108.0*p.y+1.5*sin(111.0*p.x)));
            let material=vec3f(0.58,0.147,0.055)*(0.78+0.28*grain+0.26*scales);
            let brass=vec3f(1.0,0.624,0.177);
            col=fxBrass(n,d,select(material,brass,h.y>0.5));
            if h.y>1.5 {col=select(honey+vec3f(0.37),vec3f(0.071,0.018,0.012),p.x>0.13);}
            if h.y>0.5 && h.y<1.5 && p.y>0.12 {
                let relief=smoothstep(0.3,0.48,abs(fract(45.0*p.y+3.1*p.x)-0.5));
                col*=1.0-0.42*relief;
            }
            if h.y>2.5 {col=vec3f(0.93,0.81,0.57)*(0.67+0.35*abs(n.z));}
            col+=orange*0.82*max(n.x,0.0)*surge;
            break;
        }
        t+=h.x*0.81;
    }
    let plume=boxRange(o,d,vec3f(0.054,-head.y,-0.289),vec3f(0.735,0.198,0.289));
    let end=min(plume.y,z);
    var trans=1.0;
    var light=vec3f(0);
    if end>plume.x {
        let ds=(end-plume.x)/90.0;
        for(var k=0;k<90;k++){
            let p=o+d*(plume.x+(f32(k)+0.5)*ds);
            let s=p.x-0.111;
            let q=breath(p,time);
            let swell=gape(time-0.65*s);
            let wide=0.023+s*(0.094+0.16*swell);
            let flow=vec3f(s-time*1.13,q)*vec3f(7.9,13.2,13.2);
            let roll=noise3(flow)-0.5;
            let field=fbm3(flow*2.13+vec3f(1.6*roll,0,0.3))-0.5;
            let gas=wide-length(q)+(0.036+0.37*s)*(roll+field);
            let range=0.521+0.094*roll+0.117*field-0.41*length(q);
            let fade=smoothstep(-0.042,0.029,s)*(1.0-smoothstep(range-0.145,range,s))
                *smoothstep(0.0,0.041,p.y+head.y);
            let burn=smoothstep(-0.012,0.034,gas)*fade;
            let a=1.0-exp(-ds*burn*33.0);
            let east=mix(vec3f(1.39,0.074,0.013),vec3f(1.56,1.32,0.29),smoothstep(-0.016,0.119,gas));
            let jet=mix(vec3f(1.5,1.3,0.81),east,smoothstep(0.0,0.19,s));
            light+=trans*a*jet;
            trans*=1.0-a;
        }
    }
    col=col*trans+light;
    for(var side=-1;side<=1;side+=2){
        let spark=vec3f(0.041,0.043,0.113*f32(side))-o;
        if dot(spark,d)<z+0.021 {col+=honey*fxStar(spark,d,0.0063);}
        var prev=vec3f(0.14,0.02,0.053*f32(side));
        for(var j=1;j<=23;j++){
            let u=f32(j)/23.0;
            let path=vec3f(0.14-0.27*u*u+0.028*sin(u*8.0),
                0.02-0.128*sin(u*3.89)+0.024*u*sin(11.0*u+time*3.2),
                f32(side)*(0.053+0.172*u+0.018*sin(4.2*u)));
            let knot=fxTrail(o,d,prev,path);
            if knot.z<z+0.004 && knot.x<0.02 {
                col+=honey*fxGlow(knot.x,0.0031-0.0019*u)*0.42;
            }
            prev=path;
        }
    }
    for(var i=0;i<96;i++){
        let f=f32(i);
        let age=fract(1.42*time+f*0.61803);
        let x=0.146+0.477*age;
        let center=-breath(vec3f(x,0,0),time);
        let yz=center+fxPolar(f*32.77+age*1.91)*age*(0.047+0.171*hash21(vec2f(f,5.0)));
        let pos=vec3f(x,yz);
        let tail=pos-vec3f(0.027,-0.009+0.008*age,0);
        let streak=fxTrail(o,d,pos,tail);
        if streak.z<z && streak.x<0.039 {
            col+=honey*fxGlow(streak.x,0.0019)*(1.0-streak.y)*sin(3.14159*age);
        }
    }
    return col;
}
