// Branch radii taper across each segment. The depth component allows
// hundreds of branches to occlude each other and both walls of the bubble.
fn reef(o:vec3f,d:vec3f,a:vec3f,b:vec3f,root:f32,tip:f32,tint:vec3f,end:f32)->vec4f {
    let m=fxTrail(o,d,a,b);
    let r=mix(root,tip,m.y);
    if(m.x>=r || m.z-r>end){return vec4f(0,0,0,100);}
    let depth=m.z-sqrt(max(0.0,r*r-m.x*m.x));
    let p=o+d*depth;
    let n=normalize(p-mix(a,b,m.y));
    let key=0.43+0.48*max(0.0,dot(n,normalize(vec3f(-0.61,0.76,0.32))));
    let grain=noise3(p*41.71);
    let rim=pow(clamp(1.0+dot(d,n),0.0,1.0),2.0);
    let col=tint*(key+0.24*grain)+vec3f(0.99,0.579,0.273)*(rim*0.58+0.24*grain*grain);
    return vec4f(col,depth);
}
fn cells(q:vec2f)->f32 {
    let pitch=vec2f(1.0,1.732051);
    let a=q-pitch*round(q/pitch);
    let b=q-pitch*(round(q/pitch-0.5)+0.5);
    let u=abs(select(a,b,dot(a,a)>dot(b,b)));
    return abs(max(u.x,dot(u,vec2f(0.5,0.8660254)))-0.5);
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=ro*10.27;
    let center=vec3f(0,3.13+0.19*sin(time*1.31),0);
    let radius=2.428+0.101*sin(time*2.27);
    var col=fxFloor(o,rd,vec3f(0.036,0.235,0.321),2.86);
    var end=100.0;
    if(rd.y< -0.0001){
        let q=o.xz-rd.xz*o.y/rd.y;
        let grain=fbm(q*vec2f(4.2,5.73)+0.291*time);
        let lace=exp(-43.0*abs(grain-0.543));
        col+=vec3f(0.093,0.663,0.847)*(grain+0.7*lace)*exp(-0.112*dot(q,q));
    }
    // A ring of encrusted stones ties the roots to the seafloor.
    for(var i=0;i<47;i++){
        let k=f32(i);
        let xz=fxPolar(k*2.39996)*(1.276+0.98*hash21(vec2f(k,8.19)));
        let rad=0.236+0.291*hash21(vec2f(k,41.33));
        let centerRock=vec3f(xz.x,-0.091,xz.y);
        let hit=fxBall(o-centerRock,rd,rad);
        if(hit.x<hit.y && hit.x<end){
            let n=normalize(o+rd*hit.x-centerRock);
            let moss=fbm3(n*2.71+centerRock);
            col=mix(vec3f(0.021,0.073,0.172),vec3f(0.041,0.574,0.482),moss)*(0.54+0.51*n.y);
            end=hit.x;
        }
    }
    var sparks=vec3f(0);
    for(var i=0;i<12;i++){
        let k=f32(i);
        let theta=0.523599*k+0.091*sin(k*47.391);
        let v=vec3f(cos(theta),0,sin(theta));
        let w=vec3f(-sin(theta),0,cos(theta));
        let size=1.66+1.27*hash21(vec2f(k,19.1))+0.61*cos(2.0*theta);
        let wave=0.13*sin(1.7*time+k);
        let a=v*1.76;
        let b=v*2.53+w*(wave+0.236*sin(4.1*k))+vec3f(0,size*0.356,0);
        let c=v*(2.72+wave)+w*(0.371*sin(7.53*k))+vec3f(0,size,0);
        let tint=mix(vec3f(1.0,0.315,0.074),vec3f(0.897,0.043,0.293),0.5+0.5*sin(k*37.64));
        if(fxRay(b-o,rd)>2.97){continue;}
        let stem=reef(o,rd,a,b,0.169,0.129,tint,end);
        if(stem.w<end){end=stem.w;col=stem.xyz;}
        let trunk=reef(o,rd,b,c,0.132,0.049,tint,end);
        if(trunk.w<end){end=trunk.w;col=trunk.xyz;}
        for(var j=0;j<5;j++){
            let z=f32(j);
            let hand=select(-1.0,1.0,j%2==0);
            let p=mix(b,c,0.145*z);
            let q=p+hand*(0.417+0.199*sin(z+k))*w+0.132*v+vec3f(0,size*0.124,0);
            let tip=q+vec3f(0,size*(0.095+0.058*cos(2.91*z+k)),0)+wave*w;
            let split=mix(q,p,0.32)+0.212*hand*w+vec3f(0,0.293,0);
            let branch=reef(o,rd,p,q,0.095,0.068,tint,end);
            if(branch.w<end){end=branch.w;col=branch.xyz;}
            let twig=reef(o,rd,q,tip,0.07,0.048,tint,end);
            if(twig.w<end){end=twig.w;col=twig.xyz;}
            let leaf=reef(o,rd,mix(p,q,0.391),split,0.045,0.033,tint,end);
            if(leaf.w<end){end=leaf.w;col=leaf.xyz;}
            let delta=tip-o;
            let r=fxRay(delta,rd);
            if(r<1.2 && dot(delta,rd)<end+0.094){
                sparks+=vec3f(1.0,0.473,0.126)*fxGlow(r,0.061)*(0.561+0.37*sin(time*3.61+k+z));
            }
        }
    }
    for(var i=0;i<49;i++){
        let k=f32(i);
        let u=fract(0.263*time+0.618034*k);
        let xz=fxPolar(k*5.392+0.21*time)*(2.61+0.38*sin(k*1.21+time));
        let q=vec3f(xz.x,0.619+5.57*u,xz.y)-o;
        let r=fxRay(q,rd);
        if(r<0.174 && dot(q,rd)<end){
            let edge=exp(-96.0*abs(r-0.047-0.031*sin(k*37.42)));
            sparks+=vec3f(0.351,0.847,1.0)*edge*sin(u*3.14159);
        }
    }
    let ball=fxBall(o-center,rd,radius);
    if(ball.x<ball.y && ball.x<end){
        let n=normalize(o+rd*ball.x-center);
        let rim=pow(clamp(1.0+dot(rd,n),0.0,1.0),1.97);
        let a=atan2(n.x,n.z+0.00001);
        let angle=asin(clamp(n.y,-1.0,1.0));
        let hex=cells(vec2f(a*4.774648+time*0.361,angle*4.77));
        let pulse=pow(0.5+0.5*cos(angle*4.39-time*3.179),4.0);
        let net=exp(-47.0*hex)*(0.186+0.741*pulse)*(1.0-smoothstep(0.79,1.0,abs(n.y)));
        let highlight=pow(max(dot(reflect(rd,n),normalize(vec3f(-0.61,0.778,0.411))),0.0),39.0);
        col=col*0.69+vec3f(0.032,0.361,0.714)*(0.46+rim)+vec3f(0.534,0.939,1.0)*(rim+highlight);
        col+=mix(vec3f(0.229,0.911,1.0),vec3f(1.0,0.74,0.249),pulse)*net;
    }
    let gap=abs(fxRay(center-o,rd)-radius);
    col+=vec3f(0.076,0.648,1.0)*fxGlow(gap,0.061)*0.47;
    return col+sparks;
}
