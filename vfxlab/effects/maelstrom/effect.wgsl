// The entire pool is tipped towards the viewer. Its surface continues
// into a long, narrow neck, with an annular opening at the bottom.
fn tide(p:vec3f,t:f32)->vec4f {
    let r=length(p.xz);
    let a=atan2(p.x,p.z+0.00001);
    let twist=a-1.73*t+1.88*log(0.34+r)+0.16*p.y;
    let q=vec3f(fxPolar(twist)*(1.32+1.49*r),p.y*1.43+0.61*t);
    let detail=noise3(q*4.31+vec3f(0,t,0));
    let n=0.71*fbm3(q*1.51)+0.29*detail;
    let wave=sin(5.0*twist+3.73*n);
    let rough=0.66*(n-0.5)+0.13*wave;
    let width=0.269+0.163*n;
    let b=0.387+0.102*sin(a*3.0+1.727*t+p.y)+0.18*exp(-p.y*p.y);
    let h=3.861-3.41*exp(-1.38*max(0.0,r-b))+rough;
    let lip=3.551+0.21*sin(4.0*twist)+0.091*wave+0.427*(n-0.5);
    let drop=max(abs(p.y-h)-width, max(b-r,r-lip));
    let funnel=max(abs(r-b)-0.187,max(p.y-1.17,0.181-p.y));
    let dist=min(drop*clamp(r-0.3,0.23,1.0),funnel);
    return vec4f(dist,n,wave,twist);
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let world=10.86*ro;
    let o=vec3f(world.x,fxRotate(-0.637)*(world.yz-vec2f(3.24,0))+vec2f(3.24,0));
    let d=vec3f(rd.x,fxRotate(-0.637)*rd.yz);
    var col=fxFloor(world,rd,vec3f(0.021,0.236,0.288),2.73);
    let box=boxRange(o,d,vec3f(-4.08,0,-4.08),vec3f(4.08,4.76,4.08));
    var end=100.0;
    let extent=box.y-box.x;
    if(extent>0.0){
        let count=ceil(extent/0.043);
        let ds=extent/count;
        var sum=vec3f(0);
        var trans=1.0;
        for(var i=0;i<i32(count);i++){
            let s=box.x+ds*(f32(i)+0.5);
            let p=o+s*d;
            let r=length(p.xz);
            let m=tide(p,time);
            if(m.x<0.18){
                let thread=pow(0.5+0.5*sin(9.0*m.w+5.84*m.y),7.0);
                let white=smoothstep(0.71,1.09,m.y+0.239*m.z+0.286*thread+0.206*smoothstep(3.19,3.79,r));
                let hue=clamp(-0.027+0.234*p.y-0.234*r+0.39*m.y+0.18*thread,0.0,1.0);
                let base=mix(vec3f(0.009,0.053,0.191),vec3f(0.023,0.726,0.69),hue);
                let curl=vec3f(0.112,0.771,0.963)*thread*0.717;
                let w=mix(base+curl,vec3f(0.947,1.0,0.957),white)*(0.131+0.873*smoothstep(1.89,3.87,p.y));
                let a=1.0-exp(-ds*(3.8+2.71*white)*(1.0-smoothstep(-0.094,0.115,m.x)));
                sum+=w*trans*a;
                trans*=1.0-a;
                if(trans<0.55){end=min(end,s);}
                if(trans<0.007){break;}
            }
        }
        col=col*trans+sum;
    }
    for(var i=0;i<143;i++){
        let k=f32(i);
        let u=fract(time*0.473+k*0.618034);
        let r=3.94-3.5*u;
        let a=5.71*k+2.68*time+2.66*u*u;
        let y=4.29-3.48*exp(-1.5*(r-0.44))+0.437*sin(3.14*u)*hash21(vec2f(k,8.63));
        let p=vec3f(r*sin(a),y,r*cos(a));
        let b=p+vec3f(0.091*cos(a),-0.083*u,-0.091*sin(a));
        let m=fxTrail(o,d,p,b);
        if(m.z<end && m.x<0.47){
            let fade=sin(u*3.14159);
            col+=vec3f(0.43,0.939,1.0)*fxGlow(m.x,0.022)*fade;
        }
    }
    for(var i=0;i<13;i++){
        let k=f32(i);
        let u=fract(k*0.618034+0.271*time);
        let a=5.167*k+2.27*time+1.8*u*u;
        let r=3.65-3.2*u;
        let y=4.306-3.62*exp(-1.39*(r-0.45));
        let p=vec3f(r*sin(a),y,r*cos(a));
        let v=vec3f(cos(a),0.42*sin(2.7*time+k),-sin(a));
        let m=fxTrail(o,d,p-v*0.196,p+v*0.196);
        if(m.x<0.067 && m.z<end){
            let bark=noise3(vec3f(m.y*2.174,m.x*61.41,k));
            let wet=0.78*exp(-41.0*abs(m.x-0.049));
            let oak=mix(vec3f(0.122,0.054,0.029),vec3f(0.724,0.42,0.157),bark)+vec3f(0.219,0.287,0.316)*wet;
            col=mix(col,oak,smoothstep(0.0,0.14,u)*(1.0-smoothstep(0.82,1.0,u)));
        }
    }
    for(var i=0;i<119;i++){
        let k=f32(i);
        let u=fract(time*0.762+k*0.618034);
        let a=k*4.537+time*1.73;
        let r=3.09+1.13*u;
        let y=4.017+u*(2.19+1.86*hash21(vec2f(k,17.03)))-4.47*u*u;
        let p=vec3f(r*sin(a),y,r*cos(a));
        let delta=p-o;
        let gap=fxRay(delta,d);
        if(gap<0.38 && dot(delta,d)<end){
            col+=vec3f(0.28,0.84,0.926)*fxGlow(gap,0.024)*sin(u*3.14159);
        }
    }
    return col;
}
