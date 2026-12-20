fn center(k:f32,t:f32)->vec3f {
    let a=2.193*k+0.438*t;
    let q=fxPolar(a)*(1.073+0.119*sin(t*1.579+k));
    return vec3f(q.x,5.631-1.493*k,q.y);
}
fn lotus(p:vec3f,t:f32)->vec2f {
    let q=fxFold(fxRotate(t*0.311)*p.xz,8.0);
    let r=length(p.xz);
    let h=p.y;
    let lip=0.642-1.461*abs(q.y);
    let wall=abs(h+0.241-0.581*r*r)-0.051;
    let petal=max(wall,h-lip)*0.573;
    let brim=length(vec2f(h-lip,h+0.241-0.581*r*r))-0.053;
    let foot=max(r-0.317,abs(h+0.307)-0.097);
    let pool=max(r-0.883,abs(h-0.217-0.023*sin(17.61*r-6.74*t))-0.056);
    var hit=vec2f(min(petal,foot),1.0);
    if(pool<hit.x){hit=vec2f(pool,2.0);}
    if(brim*0.489<hit.x){hit=vec2f(0.489*brim,3.0);}
    return hit;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=ro*10.347;
    var col=fxFloor(o,rd,vec3f(0.011,0.161,0.238),2.487);
    var end=100.0;
    if(rd.y< -0.0001){
        end=-o.y/rd.y;
        let q=o.xz+rd.xz*end;
        let r=length(q);
        let n=fbm(q*3.971+0.321*time);
        let rings=pow(0.5+0.5*cos(15.43*r-7.387*time+3.241*n),5.0);
        col+=vec3f(0.037,0.637,0.887)*(0.26*n+0.713*rings)*exp(-0.161*r*r);
    }
    for(var j=0;j<4;j++){
        let k=f32(j);
        let c=center(k,time);
        let b=boxRange(o-c,rd,vec3f(-1.429,-0.53,-1.429),vec3f(1.429,0.793,1.429));
        var s=b.x;
        for(var i=0;i<83 && s<min(end,b.y);i++){
            let p=o+rd*s-c;
            let h=lotus(p,time+k);
            if(h.x<0.0024){
                end=s;
                let e=vec2f(0.004,-0.004);
                let n=normalize(e.xyy*lotus(p+e.xyy,time+k).x+e.yxy*lotus(p+e.yxy,time+k).x+
                    e.yyx*lotus(p+e.yyx,time+k).x+e.xxx*lotus(p+e.xxx,time+k).x);
                let brass=select(vec3f(0.773,0.397,0.176),vec3f(1.0,0.871,0.391),h.y>2.5);
                let petal=fxFold(fxRotate((time+k)*0.311)*p.xz,8.0);
                let stripe=exp(-29.0*abs(petal.y));
                col=fxBrass(n,rd,brass)+vec3f(0.719,0.341,0.097)*(0.239+0.437*stripe);
                col+=vec3f(0.037,0.257,0.397)*max(0.0,-n.y);
                if(h.y==2.0){
                    let glint=pow(0.5+0.5*sin(13.931*length(p.xz)-7.61*time),4.0);
                    col=vec3f(0.046,0.476,0.719)+vec3f(0.351,0.771,1.0)*glint;
                }
                break;
            }
            s+=0.833*h.x;
        }
    }
    for(var j=0;j<4;j++){
        let k=f32(j);
        let c=center(k,time);
        for(var i=0;i<24;i++){
            let z=f32(i);
            let u=fract(time*1.314+0.618034*z);
            let axis=fxPolar(z*4.31+k+time*0.389);
            let p=c+vec3f(axis.x*u*1.579,0.261+1.711*u-1.984*u*u,axis.y*u*1.579);
            let delta=p-o;
            let gap=fxRay(delta,rd);
            if(gap<0.417 && dot(delta,rd)<end){
                col+=vec3f(0.234,0.813,1.0)*fxGlow(gap,0.026)*sin(u*3.14159);
            }
        }
        for(var i=0;i<8;i++){
            let q=1.233*fxPolar(0.785398*f32(i)-(time+k)*0.311);
            let p=c+vec3f(q.x,0.649,q.y);
            if(dot(p-o,rd)<end+0.137){col+=vec3f(1.0,0.662,0.246)*fxStar(p-o,rd,0.022)*0.581;}
        }
    }
    for(var j=0;j<5;j++){
        let k=f32(j);
        let c=select(center(k-1.0,time),vec3f(0,7.186,0),j==0);
        let destination=select(center(k,time),vec3f(0,0,0),j==4);
        let start=c-vec3f(0,0.364,0);
        let finish=destination+vec3f(0,0.236,0);
        let axis=normalize(finish-start);
        let h=normalize(cross(axis,vec3f(0,1,0)));
        let v=cross(axis,h);
        for(var i=0;i<12;i++){
            let u=f32(i)/11.0;
            let q=mix(start,finish,u);
            let side=select(h,v,i%2==0);
            let radius=0.083;
            let approach=fxRay(q-o,rd);
            if(approach<0.231){
                var prev=q+axis*0.139;
                var nearest=vec2f(99,0);
                for(var l=1;l<=9;l++){
                    let a=6.283185*f32(l)/9.0;
                    let p=q+axis*0.139*cos(a)+side*radius*sin(a);
                    let m=fxTrail(o,rd,prev,p);
                    if(m.x<nearest.x){nearest=vec2f(m.x,m.z);}
                    prev=p;
                }
                if(nearest.x<0.026 && nearest.y<end){
                    end=nearest.y;
                    col=vec3f(0.911,0.633,0.211)*(0.417+0.683*(1.0-nearest.x/0.026));
                }
            }
        }
        for(var i=0;i<28;i++){
            let z=f32(i);
            let u=fract(time*1.341+0.618034*z);
            let q=mix(start,finish,u)+vec3f(0,0.337*sin(3.14159*u),0);
            let offset=0.096*h*sin(z*4.31+k)+0.071*v*cos(z*5.73);
            let delta=q+offset-o;
            let r=fxRay(delta,rd);
            if(r<0.471 && dot(delta,rd)<end+0.124){
                col+=vec3f(0.196,0.771,0.991)*fxGlow(r,0.027)*sin(u*3.14159);
            }
        }
    }
    return col;
}
