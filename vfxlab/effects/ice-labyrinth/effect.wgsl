fn maze(p:vec3f,t:f32)->vec2f {
    let r=length(p.xz);
    var hit=vec2f(max(r-3.634,abs(p.y-0.347)-0.327),1.0);
    for(var j=0;j<4;j++){
        let k=f32(j);
        let radius=1.073+0.814*k;
        let speed=select(1.0,-1.0,j%2==0)*(0.221+0.171*k);
        let q=fxFold(fxRotate(speed*t+1.43*k)*p.xz,3.0+k);
        let h=3.541-0.637*k+0.314*cos(2.931*t+q.z*4.11+k);
        let gap=0.257+0.051*k;
        let arc=max(abs(r-radius)-0.132,gap-abs(q.y));
        let wall=max(arc,p.y-h);
        if(wall<hit.x){hit=vec2f(wall,select(2.0,3.0,p.y>h-0.072 || abs(p.y-0.831)<0.046));}
        let edge=max(abs(r-radius)-0.169,abs(abs(q.y)-gap-0.1)-0.112);
        let post=max(edge,p.y-h-0.373+2.419*max(0.0,edge+0.103));
        if(post<hit.x){hit=vec2f(post,select(2.0,3.0,p.y>h+0.061));}
        let sector=fxFold(fxRotate(speed*t+1.43*k)*p.xz,6.0+2.0*k);
        let jamb=max(abs(r-radius-0.414)-0.437,abs(sector.y)-0.099);
        if(j<3 && sector.z%2.0>0.5){
            let bridge=max(jamb,p.y-h+1.221);
            if(bridge<hit.x){hit=vec2f(bridge,2.0);}
        }
    }
    return hit;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let world=ro*11.879-vec3f(0,0.38,0);
    let o=vec3f(world.x,fxRotate(-0.341)*(world.yz-vec2f(2.617,0))+vec2f(2.617,0));
    let d=vec3f(rd.x,fxRotate(-0.341)*rd.yz);
    var col=fxFloor(world,rd,vec3f(0.021,0.281,0.587),3.159);
    let b=boxRange(o,d,vec3f(-3.87,0,-3.87),vec3f(3.87,4.771,3.87));
    let core=vec3f(0.139*sin(2.791*time),4.963+0.341*sin(2.43*time),0);
    var s=b.x;
    var end=100.0;
    for(var i=0;i<167 && s<b.y;i++){
        let p=o+d*s;
        let m=maze(p,time);
        if(m.x<0.0031){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*maze(p+e.xyy,time).x+e.yxy*maze(p+e.yxy,time).x+
                e.yyx*maze(p+e.yyx,time).x+e.xxx*maze(p+e.xxx,time).x);
            let rim=pow(clamp(1.0+dot(d,n),0.0,1.0),2.133);
            let key=0.371+0.637*max(0.0,dot(n,normalize(vec3f(-0.547,0.613,0.517))));
            let frost=fbm3(vec3f(length(p.xz)*5.11,p.y*1.913,atan2(p.x,p.z+0.001)*6.716+time));
            let crack=exp(-43.0*abs(frost-0.627));
            let icy=mix(vec3f(0.063,0.206,0.507),vec3f(0.171,0.716,0.937),key)+vec3f(0.581,0.921,1.0)*(0.69*rim+0.27*crack);
            col=select(icy,fxBrass(n,d,vec3f(0.817,0.591,0.193)),m.y>2.5);
            if(m.y<1.5){col=vec3f(0.046,0.163,0.346)*(0.51+frost)+vec3f(0.241,0.493,0.611)*crack;}
            col+=vec3f(1.0,0.367,0.079)*exp(-0.791*length(p-core))*max(0.0,dot(n,normalize(core-p)));
            break;
        }
        s+=max(0.0026,0.659*m.x);
    }
    let p=fxBall(o-core,d,1.444);
    if(p.x<p.y){
        for(var i=0;i<47;i++){
            let depth=mix(p.x,p.y,(f32(i)+0.5)/47.0);
            if(depth>end){break;}
            let q=o+d*depth-core;
            let n=fbm3(q*3.691-vec3f(0,3.476*time,0));
            let h=length(q.xz)+0.491*abs(q.y)+0.141*q.y;
            let fire=exp(-4.471*max(0.0,h-0.641*n))*(1.0-smoothstep(0.913,1.444,length(q)));
            col+=vec3f(1.0,0.196+0.429*n,0.054)*fire*0.109;
        }
    }
    for(var i=0;i<65;i++){
        let k=f32(i);
        let age=fract(time*0.396+0.618034*k);
        let q=fxPolar(k*5.712+time*1.341)*(0.41+2.391*age);
        let delta=vec3f(q.x,4.41+2.47*age+0.573*sin(k*4.11),q.y)-o;
        let r=fxRay(delta,d);
        if(r<0.63 && dot(delta,d)<end){col+=vec3f(1.0,0.467,0.121)*sin(3.14159*age)*fxGlow(r,0.027);}
    }
    return col;
}
