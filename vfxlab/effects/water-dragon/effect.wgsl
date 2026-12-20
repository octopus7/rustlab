fn spine(u:f32,t:f32)->vec3f {
    let phase=6.88*u-0.171+0.247*sin(t*1.37-3.36*u);
    let x=-2.113*sin(phase);
    let y=5.317-4.73*u+0.243*sin(2.317*t-8.57*u);
    return vec3f(x,y,1.379*cos(phase));
}
fn bulb(p:vec3f,r:vec3f)->f32 {
    return (length(p/r)-1.0)*min(r.x,min(r.y,r.z));
}
fn mask(p:vec3f,t:f32)->vec2f {
    let q=vec3f(p.xy,abs(p.z));
    let skull=bulb(p,vec3f(0.734,0.682,0.646));
    let muzzle=bulb(p-vec3f(0.806,-0.154,0),vec3f(0.812,0.347,0.444));
    let jaw=bulb(p-vec3f(0.731,-0.531-0.092*sin(2.31*t),0),vec3f(0.691,0.126,0.356));
    let brow=fxRod(q,vec3f(0.523,0.268,0.461),vec3f(-0.391,0.541,0.585))-0.126;
    let nose=bulb(q-vec3f(1.39,0.012,0.216),vec3f(0.162,0.141,0.127));
    let eye=length(q-vec3f(0.391,0.121,0.527))-0.144;
    let cheek=fxRod(q,vec3f(0.089,-0.223,0.53),vec3f(-0.71,-0.179,0.86))-0.089;
    var hit=vec2f(min(skull,min(muzzle,jaw)),1.0);
    if(eye<hit.x){hit=vec2f(eye,2.0);}
    let trim=min(brow,min(nose,cheek));
    if(trim<hit.x){hit=vec2f(trim,3.0);}
    let axis=vec3f(-0.41,0.92,0.48);
    let y=clamp(q.y-0.234,0.0,1.22);
    let horn=fxRod(q,vec3f(-0.101,0.29,0.31),axis)-0.164+0.081*y;
    let tine=min(fxRod(q,axis,vec3f(-0.977,1.321,0.674)),fxRod(q,axis,vec3f(-0.36,1.349,0.512)))-0.195+0.141*y;
    if(min(horn,tine)<hit.x){hit=vec2f(min(horn,tine),3.0);}
    return hit;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let a=0.537+0.236*cos(1.36*time);
    let xz=fxRotate(-a)*ro.xz;
    let dir=fxRotate(-a)*rd.xz;
    let o=10.62*vec3f(xz.x,ro.y,xz.y);
    let d=vec3f(dir.x,rd.y,dir.y);
    var col=fxFloor(o,d,vec3f(0.028,0.238,0.274),2.94);
    if(d.y< -0.0001){
        let p=o.xz-d.xz*o.y/d.y;
        let r=length(p);
        let wake=0.5+0.5*cos(12.74*r+4.14*fbm(p*3.42)-6.67*time);
        col+=vec3f(0.036,0.724,0.741)*pow(wake,6.0)*exp(-0.131*r*r);
    }
    var end=100.0;
    let head=spine(0.0,time);
    var last=head;
    // Sweep a tapering body around the animated centreline. The nearest
    // section supplies local coordinates for the scales and the belly.
    for(var i=1;i<=76;i++){
        let u=f32(i)/76.0;
        let p=spine(u,time);
        let m=fxTrail(o,d,last,p);
        let r=0.456*(1.0-0.943*u*u*u);
        if(m.x<r){
            let axis=p-last;
            let projected=axis-d*dot(axis,d);
            let q=last-o;
            let radial=q-dot(q,d)*d;
            let sq=max(0.000001,dot(projected,projected));
            let base=-dot(radial,projected)/sq;
            let off=radial+base*projected;
            let depth=sqrt(max(0.0,r*r-dot(off,off)));
            let h=clamp(base-dot(axis,d)*depth/(sqrt(sq)*length(axis)),0.0,1.0);
            let v=u+(h-1.0)/76.0;
            let center=mix(last,p,h);
            let near=fxBall(o-center,d,r);
            let s=near.x;
            if(s<end && near.x<near.y){
                end=s;
                let tangent=normalize(spine(v+0.003,time)-spine(v-0.003,time));
                let delta=o+d*s-center;
                let n=normalize(delta-tangent*dot(delta,tangent)+0.00001);
                let side=normalize(cross(tangent,vec3f(0,1,0)));
                let up=cross(side,tangent);
                let angle=atan2(dot(n,side),dot(n,up)+0.00001);
                let row=floor(angle*3.81972);
                let tile=fract(vec2f(41.0*v+0.5*row,angle*3.81972))-0.5;
                let scale=exp(-12.0*abs(length(tile)-0.474));
                let crest=pow(0.5+0.5*sin(37.6*v-5.671*time),4.0);
                let key=0.421+0.58*max(0.0,dot(n,normalize(vec3f(-0.27,0.839,0.584))));
                let back=vec3f(0.018,0.551,0.589)+vec3f(0.149,0.331,0.31)*(scale+crest);
                let belly=vec3f(0.943,0.657,0.245)*(0.842+0.14*cos(297.2*v));
                col=mix(back,belly,smoothstep(0.48,0.63,-dot(n,up)))*key;
                col+=vec3f(0.28,0.96,1.0)*pow(clamp(1.0+dot(n,d),0.0,1.0),2.17);
            }
        }
        if(i%2==0){
            let tip=p+vec3f(-0.173,0.81-0.591*u,0.13*sin(45.8*u-time*3.23));
            let h=fxTrail(o,d,p,tip);
            if(h.x<0.188*(1.0-h.y) && h.z<end){
                end=h.z;
                col=mix(vec3f(0.049,0.288,0.58),vec3f(0.298,0.983,1.0),h.y);
            }
        }
        last=p;
    }
    let box=boxRange(o-head,d,vec3f(-1.31,-0.832,-1.12),vec3f(1.79,1.561,1.12));
    var s=box.x;
    for(var i=0;i<83 && s<min(box.y,end);i++){
        let p=o+d*s-head;
        let h=mask(p,time);
        if(h.x<0.0027){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*mask(p+e.xyy,time).x+e.yxy*mask(p+e.yxy,time).x+
                e.yyx*mask(p+e.yyx,time).x+e.xxx*mask(p+e.xxx,time).x);
            col=fxBrass(n,d,vec3f(0.038,0.782,0.753))+vec3f(0.026,0.147,0.133);
            if(h.y>2.5){col=fxBrass(n,d,vec3f(1.0,0.678,0.226));}
            else if(h.y>1.5){
                let iris=vec3f(1.0,0.398,0.049)+vec3f(0.86,0.61,0.351)*max(0.0,n.y);
                col=select(iris,vec3f(0.073,0.041,0.019),abs(p.x-0.437)<0.026 && abs(p.y-0.123)<0.103);
            }
            break;
        }
        s+=0.78*h.x;
    }
    let pearl=head+vec3f(2.428,-0.413+0.413*sin(2.7*time),0.15);
    let radius=fxRay(pearl-o,d);
    col+=vec3f(1.0,0.536,0.119)*(fxGlow(radius,0.367)+0.67*fxStar(pearl-o,d,0.067));
    for(var j=0;j<2;j++){
        let side=select(-1.0,1.0,j==0);
        var prev=head+vec3f(1.29,-0.021,0.324*side);
        var best=vec2f(100,0);
        for(var i=1;i<=26;i++){
            let u=f32(i)/26.0;
            let p=head+vec3f(1.29+0.702*sin(4.079*u)-0.971*u,-0.031-1.416*u+0.237*sin(u*7.43+time*3.81)*u,side*(0.331+0.914*u));
            let m=fxTrail(o,d,prev,p);
            if(m.x<best.x && m.z<end){best=vec2f(m.x,u);}
            prev=p;
        }
        col+=vec3f(0.613,0.939,1.0)*fxGlow(best.x,0.036-0.019*best.y);
    }
    // Bubbles and foam peel away from the bends in the spine.
    for(var i=0;i<141;i++){
        let k=f32(i);
        let u=fract(k*0.618034+0.263*time);
        let a=fxPolar(k*4.39+time*1.483);
        let offset=(0.58+0.51*hash21(vec2f(k,0.43)))*a;
        let p=spine(u,time)+vec3f(offset.x,0.636*sin(k*35.73+1.61*time),offset.y);
        let delta=p-o;
        let r=fxRay(delta,d);
        if(r<0.581 && dot(delta,d)<end){
            let ring=exp(-83.0*abs(r-0.029-0.036*hash21(vec2f(k,6.79))));
            col+=vec3f(0.281,0.891,1.0)*sin(3.14159*u)*(0.59*ring+0.48*fxGlow(r,0.021));
        }
    }
    return col;
}
