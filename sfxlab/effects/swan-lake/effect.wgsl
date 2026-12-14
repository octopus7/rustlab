fn oval(p:vec3f,r:vec3f)->f32 {
    return (length(p/r)-1.0)*min(r.x,min(r.y,r.z));
}
fn swans(p:vec3f,t:f32)->vec2f {
    let q=vec3f(abs(p.x),p.yz);
    let bow=0.123*sin(t*1.87);
    let body=oval(q-vec3f(1.617,0.817,0),vec3f(1.527,0.807,0.946));
    let head=vec3f(0.813+bow,3.997-bow,0.037);
    let skull=oval(q-head,vec3f(0.464,0.411,0.377));
    let pupil=length(vec3f(q.xy-head.xy,abs(q.z-0.037))-vec3f(-0.201,0.114,0.309))-0.061;
    let uv=fxRotate(-0.513)*(q.xy-head.xy);
    let beak=oval(vec3f(uv+vec2f(0.561,0),q.z-0.037),vec3f(0.443,0.141,0.177));
    var hit=vec2f(min(body,skull),1.0);
    if(pupil<hit.x){hit=vec2f(pupil,2.0);}
    if(beak<hit.x){hit=vec2f(beak,3.0);}
    let a=vec3f(0.813,1.139,0.0);
    let b=vec3f(1.113,2.311,0.042);
    let c=vec3f(2.884,3.891+bow,0.027);
    let d=vec3f(1.463,4.749,0.021);
    var last=a;
    for(var i=1;i<=17;i++){
        let u=f32(i)/17.0;
        let ab=mix(a,b,u);
        let bc=mix(b,c,u);
        let cd=mix(c,d,u);
        let de=mix(d,head,u);
        let abc=mix(ab,bc,u);
        let bcd=mix(bc,cd,u);
        let cde=mix(cd,de,u);
        let v=mix(mix(abc,bcd,u),mix(bcd,cde,u),u);
        let span=v-last;
        let along=clamp(dot(q-last,span)/max(0.000001,dot(span,span)),0.0,1.0);
        let taper=1.0-u+(1.0-along)/17.0;
        let neck=length(q-last-along*span)-0.191-0.186*taper*taper;
        if(neck<hit.x){hit=vec2f(neck,1.0);}
        last=v;
    }
    for(var i=0;i<6;i++){
        let k=f32(i);
        let shaft=vec2f(2.19+0.061*k,1.158+0.167*k);
        let wing=fxRotate(-0.191-0.119*k-0.079*sin(t*2.379))*(q.xy-shaft);
        let feather=oval(vec3f(wing,abs(q.z)-0.693+0.063*k),vec3f(1.383-0.081*k,0.218,0.269));
        if(feather<hit.x){hit=vec2f(feather,4.0);}
    }
    return hit;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let a=0.626+0.496*cos(1.571*time);
    let xz=fxRotate(a)*ro.xz;
    let v=fxRotate(a)*rd.xz;
    let o=vec3f(xz.x,ro.y,xz.y)*10.973;
    let d=vec3f(v.x,rd.y,v.y);
    var col=studio(rd);
    var end=100.0;
    if(d.y< -0.0001){
        end=(0.514-o.y)/d.y;
        let q=o.xz+end*d.xz;
        let p=vec2f(abs(q.x)-1.511,q.y);
        let n=fbm(q*vec2f(3.126,7.931)-0.217*time);
        let ring=pow(0.5+0.5*cos(13.164*length(p)+4.217*n-4.717*time),5.0);
        let lake=vec3f(0.027,0.183,0.471)*(0.519+n)+vec3f(0.173,0.639,0.979)*ring*n;
        let reflection=vec3f(0.627,0.171,0.346)*exp(-3.161*q.x*q.x)*n;
        col+=(lake+reflection)*(1.0-smoothstep(2.31,3.793,length(q*vec2f(0.781,1.23))));
    }
    let bounds=boxRange(o,d,vec3f(-3.814,0.5,-1.264),vec3f(3.814,4.876,1.264));
    var s=bounds.x;
    for(var i=0;i<119 && s<min(end,bounds.y);i++){
        let p=o+d*s;
        let h=swans(p,time);
        if(h.x<0.0027){
            end=s;
            let e=vec2f(0.017,-0.017);
            let n=normalize(e.xyy*swans(p+e.xyy,time).x+e.yxy*swans(p+e.yxy,time).x+
                e.yyx*swans(p+e.yyx,time).x+e.xxx*swans(p+e.xxx,time).x);
            let key=0.263+0.613*max(0.0,dot(n,normalize(vec3f(-0.471,0.76,0.543))));
            let rim=pow(clamp(1.0+dot(n,d),0.0,1.0),1.617);
            let tint=mix(vec3f(0.273,0.414,0.716),vec3f(0.947,0.916,0.983),key);
            col=tint+vec3f(0.236,0.416,0.584)*rim;
            if(h.y==2.0){col=vec3f(0.031,0.017,0.081);}
            if(h.y==3.0){col=vec3f(1.0,0.571,0.107)*(0.641+0.461*key);}
            if(h.y==4.0){col+=vec3f(0.161,0.063,0.083)*sin(p.x*8.21+time);}
            break;
        }
        s+=0.673*h.x;
    }
    let heart=vec3f(0,5.627+0.181*sin(2.51*time),0);
    var prev=heart+vec3f(0,0.291,0);
    var near=100.0;
    for(var i=1;i<=56;i++){
        let t=6.283185*f32(i)/56.0;
        let p=heart+vec3f(0.741*sin(t)*sin(t)*sin(t),0.604*cos(t)-0.212*cos(2.0*t)-0.082*cos(3.0*t)-0.031*cos(4.0*t),0.13*sin(t+time));
        let m=fxTrail(o,d,prev,p);
        near=min(near,m.x);
        prev=p;
    }
    col+=vec3f(1.0,0.153,0.389)*(fxGlow(near,0.057)+0.41*fxGlow(fxRay(heart-o,d),0.571));
    for(var i=0;i<81;i++){
        let k=f32(i);
        let u=fract(time*0.239+0.618034*k);
        let xzStar=fxPolar(k*5.31+0.514*time)*(1.32+2.013*hash21(vec2f(k,11.74)));
        let delta=vec3f(xzStar.x,0.593+5.533*u,xzStar.y)-o;
        let r=fxRay(delta,d);
        if(r<0.619 && dot(delta,d)<end){col+=vec3f(1.0,0.673,0.871)*fxStar(delta,d,0.022)*sin(u*3.14159);}
    }
    return col;
}
