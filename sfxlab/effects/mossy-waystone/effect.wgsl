fn shape(p:vec3f,t:f32)->vec3f {
    let h=clamp(p.y/0.631,0.0,1.0);
    let body=fxFold(fxRotate(0.79)*p.xz,4.0);
    let width=0.132-0.043*h-0.63*max(0.0,p.y-0.516);
    let stone=max(max(0.049-p.y,p.y-0.653),max(body.x-width,body.x+abs(body.y)-2.0*width+0.015));
    var m=vec3f(stone*0.62,1,body.y);
    let r=length(p.xz);
    let base=fxFold(fxRotate(0.119)*p.xz,9.0);
    let slab=max(abs(p.y-0.041)-0.041,base.x-0.221+0.14*p.y);
    let ledge=max(abs(p.y-0.099)-0.022,base.x-0.164);
    if min(slab,ledge)<m.x {m=vec3f(min(slab,ledge),2,base.y);}
    let helix=fxRotate(-0.72-12.19*p.y)*p.xz;
    let growth=0.397+0.164*(0.5+0.5*sin(t*1.971));
    let radius=0.157-0.033*h;
    let stem=max(max(0.031-p.y,p.y-growth),length(helix-vec2f(radius,0))-0.0126);
    if 0.49*stem<m.x {m=vec3f(0.49*stem,3,0);}
    for(var i=0;i<10;i++){
        let node=f32(i);
        let root=0.052*node+0.036;
        let sprout=smoothstep(-0.031,0.044,growth-root);
        if sprout<0.06 {continue;}
        let side=cos(3.14159*node);
        let local=fxRotate(-0.72-12.19*root)*p.xz;
        let base=0.157-0.033*root/0.631;
        let len=0.106*sprout;
        let u=clamp((local.x-base)/len,0.0,1.0);
        let y=root+(0.047+0.012*sin(3.7*t+node))*u*sprout;
        let tip=local.y-0.029*side*u*sprout;
        let w=0.033*sin(3.14*u)*sprout;
        let leaf=max(max(abs(tip)-w,abs(p.y-y)-0.005),max(base-local.x,local.x-base-len));
        if leaf<m.x {m=vec3f(leaf,4,tip);}
    }
    return m;
}
fn treeMark(q:vec2f)->f32 {
    let p=vec3f(abs(q.x),q.y,0);
    let stem=fxRod(p,vec3f(0,0.178,0),vec3f(0,0.469,0));
    let root=fxRod(p,vec3f(0,0.247,0),vec3f(0.057,0.183,0));
    let fork=fxRod(p,vec3f(0,0.306,0),vec3f(0.069,0.373,0));
    let high=fxRod(p,vec3f(0,0.372,0),vec3f(0.047,0.424,0));
    let dot1=abs(length(q-vec2f(0,0.481))-0.016);
    let crown=abs(length(p.xy-vec2f(0.003,0.397))-0.084);
    return min(min(min(stem,root),min(fork,high)),min(dot1,crown));
}
fn beacon(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let mint=vec3f(0.233,1.0,0.632);
    let gold=vec3f(1.0,0.658,0.187);
    let aqua=vec3f(0.164,0.574,1.0);
    var col=fxFloor(ro,rd,mint*0.093,0.337);
    let span=boxRange(ro,rd,vec3f(-0.301,0,-0.301),vec3f(0.301,0.687,0.301));
    var z=span.x;
    var stop=4.0;
    for(var i=0;i<147 && z<span.y;i++){
        let p=ro+rd*z;
        let m=shape(p,t);
        if m.x<0.00053 {
            let e=vec2f(0.00068,-0.00068);
            let n=normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
                            e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
            let light=0.31+0.76*max(0.0,dot(n,normalize(vec3f(-0.61,0.82,0.52))));
            let rim=pow(clamp(dot(n,rd)+1.0,0.0,1.0),2.3);
            let dirt=fbm3(p*84.0);
            let moss=vec3f(0.217,0.507,0.144)*(0.57+0.77*dirt);
            let granite=mix(vec3f(0.133,0.114,0.212),vec3f(0.419,0.457,0.606),dirt);
            let weather=fbm3(p*14.1)+0.24*dirt-0.35*p.y;
            col=mix(granite,moss,smoothstep(0.584,0.679,weather))*light;
            if m.y==1.0 {
                let glyph=treeMark(vec2f(m.z,p.y));
                let rise=0.21+0.79*smoothstep(-0.87,0.879,sin(t*3.7-p.y*11.3));
                col+=mix(mint,gold,p.y)*fxGlow(glyph,0.0033)*rise;
                col+=mint*fxGlow(p.y-0.518,0.0028)*0.74;
                col+=aqua*fxGlow(p.y-0.152,0.0022)*0.67;
            }
            if m.y==2.0 {col+=gold*fxGlow(p.y-0.036,0.0023);}
            if m.y==3.0 {col=moss*light;}
            if m.y==4.0 {col=moss*light*1.48+mint*0.48*fxGlow(m.z,0.0016);}
            col+=aqua*0.23*rim;
            stop=z;
            break;
        }
        z+=m.x*0.55;
    }
    let tip=vec3f(0,0.664,0)-ro;
    let pulse=0.51+0.41*sin(3.71*t-7.33);
    if dot(tip,rd)<stop {col+=gold*pulse*fxStar(tip,rd,0.0081);}
    for(var j=0;j<76;j++){
        let f=f32(j);
        let age=fract(t*0.391+0.618034*f);
        let a=f*1.86129+age*4.17+t*0.73;
        let r=0.024+(1.0-age)*(0.206+0.128*hash21(vec2f(f,3.91)));
        let pos=vec3f(r*cos(a),0.039+0.631*age,r*sin(a));
        let d=pos-ro;
        if dot(d,rd)<stop {
            let c=mix(mint,gold,age);
            let power=sin(3.14159*age);
            col+=c*power*fxGlow(fxRay(d,rd),0.0032);
            let streak=fxTrail(ro,rd,pos,pos+vec3f(0,-0.034,0));
            col+=c*0.31*power*fxGlow(streak.x,0.0017)*(1.0-streak.y);
        }
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let j=0.236*(dpdx(rd)+dpdy(rd));
    return 0.5*(beacon(ro,normalize(rd+j),t)+beacon(ro,normalize(rd-j),t));
}
