fn floe(o:vec3f,d:vec3f,h:f32)->vec4f {
    let axes=array<vec3f,4>(vec3f(1,0,0),vec3f(0.5,0,0.8660254),vec3f(-0.5,0,0.8660254),vec3f(0,1,0));
    var near=0.0;
    var far=99.0;
    var normal=vec3f(0);
    for(var j=0;j<4;j++){
        let axis=axes[j];
        let size=select(0.467,h*0.5,j==3);
        let w=dot(d,axis);
        let denom=select(w,1e-7,abs(w)<1e-7);
        let a=(-size-dot(o,axis))/denom;
        let b=(size-dot(o,axis))/denom;
        if(min(a,b)>near){near=min(a,b);normal=-axis*sign(denom);}
        far=min(far,max(a,b));
    }
    if(near>far){return vec4f(0,0,0,100);}
    return vec4f(normal,near);
}
fn crystal(p:vec3f,t:f32)->f32 {
    let q=fxRotate(1.341*t)*p.xz;
    let h=abs(p.y);
    let prism=max(abs(q.x),0.5*abs(q.x)+0.8660254*abs(q.y));
    return max(prism-0.641,prism+0.531*h-0.976)*0.817;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=ro*11.694;
    var col=fxFloor(o,rd,vec3f(0.057,0.536,0.803),3.43);
    var end=100.0;
    let center=vec3f(0,4.69+0.261*sin(2.41*time),0);
    let b=boxRange(o-center,rd,vec3f(-0.93,-1.97,-0.93),vec3f(0.93,1.97,0.93));
    var s=b.x;
    for(var i=0;i<87 && s<b.y;i++){
        let p=o+s*rd-center;
        let h=crystal(p,time);
        if(h<0.0023){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*crystal(p+e.xyy,time)+e.yxy*crystal(p+e.yxy,time)+
                e.yyx*crystal(p+e.yyx,time)+e.xxx*crystal(p+e.xxx,time));
            let core=pow(0.5+0.5*cos(4.12*p.y-6.39*time),5.0);
            let grain=fbm3((p+refract(rd,n,0.74)*0.69)*3.94+time*0.411);
            let lace=exp(-35.0*abs(grain-0.576));
            col=fxBrass(n,rd,vec3f(0.281,0.437,0.963))+vec3f(0.269,0.778,1.0)*(0.172+0.537*core+0.491*lace);
            break;
        }
        s+=h;
    }
    if(rd.y< -0.0001){
        end=min(end,-o.y/rd.y);
    }
    for(var j=-4;j<=4;j++){
        for(var i=-4;i<=4;i++){
            let q=vec2f(f32(i)+0.5*f32(j),0.8660254*f32(j));
            let r=length(q);
            if(r>3.747){continue;}
            let phase=0.5+0.5*cos(1.689*r-2.411*time+0.117*sin(q.x*4.31));
            let rise=phase*phase*phase;
            let w=hash21(vec2f(f32(i),f32(j)));
            let h=0.33+0.28*w+rise*(0.91+1.211*w)+1.12*exp(-0.843*r*r);
            let base=vec3f(q.x,h*0.5,q.y);
            if(fxRay(base-o,rd)>h*0.5+0.559){continue;}
            let hit=floe(o-base,rd,h);
            if(hit.w<end){
                end=hit.w;
                let p=o+rd*end-base;
                let n=hit.xyz;
                let light=max(0.0,dot(n,normalize(vec3f(-0.53,0.621,0.371))));
                let edge=max(abs(p.x),0.5*abs(p.x)+0.8660254*abs(p.z));
                let rim=select(abs(0.5*h-p.y),0.467-edge,n.y>0.5);
                let frost=fbm3((p+base)*3.971);
                let crack=exp(-54.0*abs(frost-0.458));
                let top=vec3f(0.163,0.372,0.744)+vec3f(0.374,0.591,0.524)*(rise+0.368*frost);
                let wall=mix(vec3f(0.017,0.056,0.213),vec3f(0.068,0.513,0.823),0.211+0.61*light+0.293*p.y/h);
                col=select(wall,top,n.y>0.5)+vec3f(0.437,0.831,0.931)*(0.694*exp(-59.0*rim)+0.296*crack);
            }
        }
    }
    for(var i=0;i<2;i++){
        let side=select(-1.0,1.0,i==0);
        let normal=normalize(vec3f(0.497*side,1.0,0.41*sin(1.713*time)));
        let right=normalize(cross(normal,vec3f(0,0,1)));
        let axis=cross(normal,right);
        var prev=center+right*1.174;
        var nearest=vec2f(99,0);
        for(var j=1;j<=48;j++){
            let a=6.283185*f32(j)/48.0;
            let p=center+1.174*(right*cos(a)+axis*sin(a));
            let m=fxTrail(o,rd,prev,p);
            if(m.z<end && m.x<nearest.x){nearest=vec2f(m.x,a+(m.y-1.0)*0.1308997);}
            prev=p;
        }
        let mark=pow(0.5+0.5*cos(12.0*nearest.y+time*6.17*side),3.0);
        col+=vec3f(0.713,0.531,1.0)*fxGlow(nearest.x,0.019)*(0.39+0.443*mark);
    }
    let focus=fxTrail(o,rd,vec3f(0,0.421,0),center);
    if(focus.z<end){
        col+=vec3f(0.147,0.573,1.0)*(fxGlow(focus.x,0.111)+0.36*fxGlow(focus.x,0.624));
    }
    for(var i=0;i<113;i++){
        let k=f32(i);
        let u=fract(0.381*time+0.618034*k);
        let xz=fxPolar(4.31*k-time*0.83)*(0.84+2.279*u);
        let p=vec3f(xz.x,5.817-4.61*u+0.52*sin(k*17.431),xz.y);
        let delta=p-o;
        let r=fxRay(delta,rd);
        if(r<0.613 && dot(delta,rd)<end){
            let sparkle=select(fxGlow(r,0.023),fxStar(delta,rd,0.033),i%8==0);
            col+=vec3f(0.619,0.861,1.0)*sin(u*3.14159)*sparkle;
        }
    }
    return col;
}
