// World coordinates on the far side of the opening. The kelp and fish
// occupy separate depth planes, so they slide against one another in orbit.
fn cove(o:vec3f,d:vec3f,t:f32)->vec3f {
    let near=o-d*o.z/d.z;
    let q=near.xy;
    let ray=normalize(vec3f(d.xy,-abs(d.z)));
    let h=clamp(0.49+0.19*q.y,0.0,1.0);
    let flow=vec2f(q.x+0.31*q.y+0.176*sin(1.493*t),q.y*0.127);
    let beams=pow(0.5+0.5*cos(7.21*flow.x+3.57*noise2(flow*2.64+t*0.17)),5.0);
    var col=mix(vec3f(0.012,0.056,0.132),vec3f(0.017,0.724,0.783),h);
    col+=vec3f(0.356,0.889,0.872)*beams*h*h*0.541;
    for(var j=0;j<4;j++){
        let k=f32(j);
        let z=1.581-0.427*k;
        let uv=q+ray.xy*z/max(0.12,abs(ray.z));
        let id=floor(uv.x*1.71+0.438*k);
        let size=0.764+2.391*hash21(vec2f(id,k+0.43));
        let phase=t*1.27+1.43*uv.y+1.82*id+k;
        let x=fract(uv.x*1.71+0.438*k)-0.5-0.192*sin(phase);
        let y=(uv.y+2.932)/size;
        let stem=abs(x)-0.058*(1.0-y*0.38);
        let leaf=abs(x)-0.383*pow(0.5+0.5*cos(16.74*y-3.86*x),1.67)*(1.0-0.71*y);
        if(y<1.0 && min(stem,leaf)<0.0){
            col=mix(vec3f(0.019,0.52,0.384),vec3f(0.016,0.139,0.193),k*0.31)*(0.66+0.341*y);
        }
        for(var i=0;i<5;i++){
            let a=f32(i);
            let seed=hash21(vec2f(a+0.9,k+0.73));
            let u=fract(t*(0.104+0.042*k)+0.163*a+0.312*k);
            let pos=vec2f((u-0.5)*9.79,-0.873+k*0.635+0.457*sin(a*13.42+0.941*t));
            let p=(uv-pos)/(0.82+0.953*seed);
            let fish=length(p/vec2f(0.189,0.077))-1.0;
            let tail=max(abs(p.y+0.027*sin(t*9.41+a))+0.753*(p.x+0.124),-p.x-0.269);
            if(min(fish,tail)<0.0){
                let tint=select(vec3f(0.006,0.097,0.167),vec3f(1.0,0.637,0.118),seed>0.47);
                col=tint*(0.78+0.213*cos(29.13*p.x));
                if(length(p-vec2f(0.104,0.012))<0.017){col=vec3f(0.013,0.021,0.053);}
            }
        }
    }
    let glimmer=pow(0.5+0.5*cos(17.2*flow.x+t+2.64*noise2(flow*2.84)),12.0);
    col+=vec3f(0.56,0.94,0.91)*h*h*glimmer*0.287;
    return col;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let a=-0.607+0.174*sin(1.29*time);
    let xz=fxRotate(a)*ro.xz;
    let dir=fxRotate(a)*rd.xz;
    let origin=vec3f(xz.x,ro.y,xz.y)*10.11;
    let o=origin-vec3f(0,3.249,0);
    let d=vec3f(dir.x,rd.y,dir.y);
    var col=fxFloor(origin,d,vec3f(0.021,0.221,0.427),2.82);
    if(d.y< -0.0001){
        let x=origin.xz-d.xz*origin.y/d.y;
        let r=length(x*vec2f(0.879,1.28));
        let n=fbm(x*vec2f(4.23,6.17)+time*0.31);
        let glint=pow(0.5+0.5*cos(13.64*r-6.32*time+4.41*n),7.0);
        col+=vec3f(0.082,0.815,0.843)*glint*n*exp(-0.112*r*r);
    }
    var end=100.0;
    if(abs(d.z)>0.0001){
        let s=-o.z/d.z;
        let p=o+s*d;
        let n=fbm(p.xy*3.83+vec2f(0,time*1.57));
        if(s>0.0 && length(p.xy)<2.463+0.097*n){
            let shift=vec3f(0.026*sin(11.13*p.y+time*4.93+n*3.71),0.037*n,0);
            col=cove(o+shift,d,time)+vec3f(0.061,0.274,0.383)*n*n;
            end=s;
        }
    }
    let b=boxRange(o,d,vec3f(-3.16,-3.16,-0.681),vec3f(3.16,3.16,0.681));
    let extent=min(end,b.y)-b.x;
    if(extent>0.0){
        let count=ceil(extent/0.035);
        let ds=extent/count;
        var sum=vec3f(0);
        var trans=1.0;
        for(var i=0;i<i32(count);i++){
            let p=o+d*(b.x+ds*(f32(i)+0.5));
            let a0=atan2(p.y,p.x+0.0001);
            let wave=fxPolar(a0-time*1.27);
            let profile=vec2f(length(p.xy)-2.616,p.z);
            let n=fbm3(vec3f(wave*5.683,profile.x*6.71+profile.y*4.81));
            let stripe=sin(27.41*length(profile)+a0*6.0-6.781*time+4.91*n);
            let foam=smoothstep(0.537,0.927,n+0.208*stripe);
            let width=0.304+0.417*(n-0.5)+0.047*stripe;
            let pigment=mix(vec3f(0.018,0.354,0.658),vec3f(0.772,1.0,0.98),foam);
            let alpha=1.0-exp(-6.417*ds*(1.0-smoothstep(width-0.024,width+0.041,length(profile))));
            sum+=pigment*trans*alpha;
            trans*=1.0-alpha;
        }
        col=col*trans+sum;
    }
    // A slender golden binding winds above and below the rim.
    let a1=0.94*time;
    var prev=vec3f(2.594*fxPolar(a1),0.493);
    var seam=99.0;
    for(var j=1;j<=129;j++){
        let u=f32(j)*6.283185/129.0;
        let xy=fxPolar(a1+u)*(2.594+0.431*sin(7.0*u));
        let p=vec3f(xy,0.493*cos(7.0*u));
        let m=fxTrail(o,d,prev,p);
        let z=mix(prev.z,p.z,m.y);
        if(z*d.z<0.0 && m.z<end){seam=min(seam,m.x+0.126*exp(-14.31*abs(z)));}
        prev=p;
    }
    col+=vec3f(0.863,0.456,0.123)*fxGlow(seam,0.024);
    for(var j=0;j<7;j++){
        let a0=a1+(1.571+6.283185*f32(j))/7.0;
        let knot=vec3f(3.025*fxPolar(a0),0.0);
        col+=vec3f(1.0,0.687,0.226)*fxGlow(fxRay(knot-o,d),0.071);
    }
    for(var i=0;i<141;i++){
        let k=f32(i);
        let u=fract(time*0.753+0.618034*k);
        let a0=k*5.112+time*1.27;
        let xy=fxPolar(a0)*(2.617+0.93*u);
        let p=vec3f(xy.x,xy.y-1.07*u*u,0.521*sin(k*37.14));
        let q=p-o;
        let r=fxRay(q,d);
        if(p.y> -3.249 && r<0.37 && dot(q,d)<end){
            col+=vec3f(0.276,0.861,0.973)*sin(3.14159*u)*fxGlow(r,0.023);
        }
    }
    return col;
}
