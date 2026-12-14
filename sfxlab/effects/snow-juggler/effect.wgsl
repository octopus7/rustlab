fn wrist(t:f32,side:f32)->vec3f {
    let beat=sin(5.57*t+side*1.571);
    return vec3f(side*(1.941+0.184*beat),3.21+0.29*beat,0.743);
}
fn snowman(p:vec3f,t:f32)->vec2f {
    let body=length(p-vec3f(0,1.117,0))-1.347;
    let middle=length(p-vec3f(0,2.596,0))-1.051;
    let head=length(p-vec3f(0,3.947,0))-0.892;
    var m=vec2f(min(body,min(middle,head)),1.0);
    let q=p-vec3f(0,3.947,0);
    let v=vec3f(abs(q.x),q.yz);
    let eye=length(v-vec3f(0.293,0.143,0.824))-0.093;
    let nose=max(length(q.xy-vec2f(0,0.13*q.z-0.112))-0.344+0.219*q.z,max(0.693-q.z,q.z-1.54));
    let metal=vec3f(fxRotate(0.214+0.061*sin(t*2.63))*q.xy,q.z);
    let brim=max(length(metal.xz)-1.132,abs(metal.y-0.637)-0.069);
    let cap=max(length(metal.xz)-0.73,abs(metal.y-1.118)-0.481);
    let ribbon=max(length(metal.xz)-0.746,abs(metal.y-0.877)-0.127);
    let band=length(vec2f(length(p.xz)-0.792,p.y-3.371+0.062*p.x))-0.201;
    let flap=fxBox(vec3f(p.x-0.349-0.22*sin(p.y*2.01+t),p.y-2.823,p.z-1.077-0.131*cos(3.11*p.y+t)),vec3f(0.171,0.627,0.081))*0.72;
    if(min(brim,cap)<m.x){m=vec2f(min(brim,cap),2.0);}
    if(eye<m.x){m=vec2f(eye,2.0);}
    if(nose<m.x){m=vec2f(nose,3.0);}
    let scarf=min(ribbon,min(band,flap));
    if(scarf<m.x){m=vec2f(scarf,4.0);}
    for(var i=0;i<4;i++){
        let x=0.129*f32(i);
        let smile=length(v-vec3f(x,-0.351+0.831*x*x,0.811-0.128*x))-0.051;
        if(smile<m.x){m=vec2f(smile,2.0);}
    }
    for(var i=0;i<3;i++){
        let h=1.973+0.419*f32(i);
        let button=length(p-vec3f(0,h,sqrt(1.105-(h-2.596)*(h-2.596))))-0.093;
        if(button<m.x){m=vec2f(button,2.0);}
    }
    let side=select(-1.0,1.0,p.x>0.0);
    let hand=wrist(t,side);
    let bend=vec3f(1.449*side,2.63,0.284);
    let arm=min(fxRod(p,vec3f(0,2.72,0),bend),fxRod(p,bend,hand))-0.081;
    let twig=fxRod(p,mix(bend,hand,0.71),hand+vec3f(0.287*side,-0.179,0.161))-0.051;
    if(min(arm,twig)<m.x){m=vec2f(min(arm,twig),5.0);}
    return m;
}
fn toss(u:f32,side:f32)->vec3f {
    let x=(2.0*u-1.0)*1.963*side;
    return vec3f(x,3.442+12.69*u*(1.0-u),0.991+0.881*side*sin(3.14159*u));
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let angle=0.593+0.179*sin(1.831*time);
    let xz=fxRotate(angle)*ro.xz;
    let ray=fxRotate(angle)*rd.xz;
    let o=10.723*vec3f(xz.x,ro.y,xz.y);
    let d=vec3f(ray.x,rd.y,ray.y);
    var col=fxFloor(o,d,vec3f(0.219,0.361,0.517),2.413);
    var end=99.0;
    if(d.y< -0.001){
        end=-o.y/d.y;
        let q=o.xz+end*d.xz;
        let n=fbm(q*3.41);
        col+=vec3f(0.467,0.724,0.877)*n*(1.0-smoothstep(1.612,3.532,length(q)+n));
    }
    let box=boxRange(o,d,vec3f(-2.811,0,-1.51),vec3f(2.811,5.981,1.714));
    var s=box.x;
    for(var i=0;i<104 && s<min(end,box.y);i++){
        let p=o+d*s;
        let h=snowman(p,time);
        if(h.x<0.0026){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*snowman(p+e.xyy,time).x+e.yxy*snowman(p+e.yxy,time).x+
                e.yyx*snowman(p+e.yyx,time).x+e.xxx*snowman(p+e.xxx,time).x);
            let key=0.39+0.592*max(0.0,dot(n,normalize(vec3f(-0.427,0.743,0.57))));
            let grain=noise3(p*34.37);
            col=mix(vec3f(0.262,0.463,0.773),vec3f(1.0),key)*(0.891+0.161*grain);
            if(h.y==2.0){col=fxBrass(n,d,vec3f(0.062,0.093,0.173));}
            if(h.y==3.0){col=vec3f(1.0,0.464,0.071)*key;}
            if(h.y==4.0){col=vec3f(0.914,0.064,0.123)*key*(0.831+0.174*grain);}
            if(h.y==5.0){col=vec3f(0.531,0.291,0.131)*key;}
            break;
        }
        s+=0.786*h.x;
    }
    for(var i=0;i<3;i++){
        let k=f32(i);
        let cycle=time*0.591+k/3.0;
        let side=select(-1.0,1.0,fract(floor(cycle)*0.5)<0.5);
        let u=fract(cycle);
        let pos=toss(u,side);
        let hit=fxBall(o-pos,d,0.244);
        if(hit.x<hit.y && hit.x<end){
            end=hit.x;
            let n=normalize(o+d*hit.x-pos);
            col=vec3f(0.71,0.863,1.0)*(0.821+0.319*n.y);
        }
        let color=select(vec3f(0.191,0.761,1.0),vec3f(1.0,0.531,0.146),i==1);
        if(dot(pos-o,d)<end+0.363){col+=color*fxGlow(fxRay(pos-o,d),0.296)*0.671;}
        for(var j=0;j<23;j++){
            let v=f32(j)/23.0;
            let p=toss(max(0.0,u-v*0.318),side);
            if(u<v*0.318 || dot(p-o,d)>end){continue;}
            col+=color*fxGlow(fxRay(p-o,d),0.042)*(1.0-v);
        }
    }
    for(var i=0;i<107;i++){
        let k=f32(i);
        let u=fract(0.22*time+k*0.618034);
        let xzDust=fxPolar(k*5.91+time*0.471)*(1.61+1.627*hash21(vec2f(k,7.17)));
        let delta=vec3f(xzDust.x,6.43*(1.0-u),xzDust.y)-o;
        let r=fxRay(delta,d);
        if(dot(delta,d)<end && r<0.461){
            let flash=select(fxGlow(r,0.022),fxStar(delta,d,0.029),i%13==0);
            col+=vec3f(0.537,0.746,0.981)*flash*sin(3.14159*u);
        }
    }
    return col;
}
