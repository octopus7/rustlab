fn power(t:f32)->f32{
    return 0.041+0.957*pow(0.5+0.5*cos(1.82*t),1.63);
}
fn strata(p:vec3f,t:f32)->vec3f{
    let a=power(t);
    let seam=0.021*sin(p.y*29.0+3.1*p.z)+0.024*noise3(vec3f(18.0*p.yz,0));
    let x=abs(p.x-seam);
    let width=0.012+a*(0.045+0.137*p.y);
    let local=x-width;
    let v=fbm3(p*vec3f(13,3,16));
    let y=p.y+0.034*sin(11.0*p.z+7.3*p.x);
    let shoulder=0.266-0.161*y+0.049*v;
    let arc=length(vec2f(local,0.91*p.z));
    let side=arc-shoulder;
    let top=p.y-0.574-0.11*v+0.46*arc;
    let gap=width-x;
    let rock=max(max(side,top*0.61),gap*0.69);
    let layer=fract(12.8*y);
    let bands=0.009*smoothstep(0.37,0.49,abs(layer-0.5));
    let face=max(rock,(0.019-y)*0.66)+bands;
    return vec3f(face,local,y);
}

fn canyon(p:vec3f,d:vec3f,hit:vec3f,t:f32)->vec3f{
    let e=vec2f(0.00074,-0.00074);
    let n=normalize(e.xyy*strata(p+e.xyy,t).x+e.yyx*strata(p+e.yyx,t).x
        +e.yxy*strata(p+e.yxy,t).x+e.xxx*strata(p+e.xxx,t).x);
    let stone=fbm3(p*vec3f(25,161,39));
    let sand=0.68+0.39*noise3(p*193.0);
    let mixin=sin(hit.z*92.0+2.69*stone);
    let clay=mix(vec3f(0.34,0.11,0.072),vec3f(0.87,0.49,0.29),stone);
    let sun=0.36+0.68*max(0.0,dot(n,normalize(vec3f(-0.46,0.71,0.72))));
    let violet=vec3f(0.61,0.19,1.0);
    let opal=vec3f(0.36,0.79,1.0);
    let layer=clay*sun*sand*(0.92+0.19*mixin);
    let inner=1.0-smoothstep(0.0,0.042,hit.y);
    let glow=fxGlow(fract(12.8*hit.z)-0.5,0.028);
    let flare=pow(0.5+0.5*cos(5.37*t-hit.z*14.0),3.0);
    var col=layer+violet*inner*(0.31+0.61*flare);
    col+=mix(violet,opal,stone)*glow*(0.18+1.4*inner)*flare;
    col+=opal*fxGlow(hit.y-0.019,0.0026)*(0.63+0.41*flare);
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let a=power(time);
    let violet=vec3f(0.57,0.13,0.96);
    let opal=vec3f(0.31,0.79,1.0);
    let bounds=boxRange(ro,rd,vec3f(-0.48,0,-0.394),vec3f(0.48,0.71,0.394));
    var col=fxFloor(ro,rd,violet*0.21,0.43);
    var depth=7.0;
    var z=bounds.x;
    for(var i=0;i<136 && z<bounds.y;i++){
        let p=ro+rd*z;
        let hit=strata(p,time);
        if hit.x<0.00034 {
            depth=z;
            col=canyon(p,rd,hit,time);
            break;
        }
        z+=hit.x*0.53;
    }
    let core=vec3f(0.012,0.39+0.051*sin(time*1.82),0);
    if dot(core-ro,rd)<depth {
        col+=opal*fxStar(core-ro,rd,0.015+0.011*a);
        col+=violet*fxGlow(fxRay(core-ro,rd),0.055);
    }
    for(var branch=0;branch<3;branch++){
        let side=f32(branch)-1.0;
        var prev=vec3f(0);
        for(var i=0;i<13;i++){
            let f=f32(i)/12.0;
            let noise=noise3(vec3f(f*16.0,side*12.3,time*6.3));
            let x=0.014+0.059*(noise-0.5)+0.015*sin(17.0*f+side);
            let point=vec3f(x,0.067+0.592*f,side*0.147+0.033*sin(6.1*f+side));
            if i>0 {
                let path=fxTrail(ro,rd,prev,point);
                let intensity=pow(0.5+0.5*sin(time*7.6+side*1.76),2.0);
                if path.z<depth {col+=opal*fxGlow(path.x,0.0021)*intensity;}
            }
            prev=point;
        }
    }
    for(var j=0;j<129;j++){
        let k=f32(j);
        let seed=hash21(vec2f(12,k));
        let f=fract(time*(0.27+0.39*seed)+hash21(vec2f(k,7)));
        let arc=fxPolar(2.4*k+f*5.67);
        let q=vec3f(arc.x*(0.044+0.134*a*f),0.071+0.642*f,arc.y*(0.083+0.219*seed));
        let s=0.002+0.012*seed;
        let size=s*sin(f*3.14159);
        let delta=ro-q;
        let tilt=fxRotate(3.84*time+9.21*k);
        let u=vec3f(tilt*delta.xy,delta.z);
        let v=vec3f(tilt*rd.xy,rd.z);
        let shape=vec3f(0.71,1.0,0.67)*size;
        let b=boxRange(u,v,-shape,shape);
        if b.x<b.y && b.x<depth {
            depth=b.x;
            let n=normalize(u+depth*v);
            col=mix(violet,opal,seed)*(0.77+0.53*n.y+0.21*noise3(n*7.3));
        }
        let tail=q-vec3f(0,0.024+0.061*seed,0);
        let hit=fxTrail(ro,rd,tail,q);
        if hit.z<depth {
            col+=mix(opal,violet,seed)*fxGlow(hit.x,0.0018)*hit.y*sin(f*3.14159)*a;
        }
    }
    return col;
}
