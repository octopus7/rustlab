// Each stone uses a scaled sphere in its own moving frame. Keep world-space
// depth by retaining the length of the scaled ray.
struct Pebble {
    at: vec3f,
    axes: vec3f,
    roll: f32,
}

fn piece(k:f32,time:f32)->Pebble {
    let pulse=0.5+0.5*sin(1.42*time+0.18*k);
    let radius=0.207-0.027*k;
    let height=0.058-0.0048*k;
    let y=0.059+0.115*k-0.0048*k*k;
    let lever=0.176*pulse*(k/5.0);
    let lean=fxPolar(1.4*time+2.28*k);
    let h=height*(1.0+0.073*cos(k*1.47));
    let orbit=lean*(0.013+0.032*abs(sin(k*0.7))+0.23*lever);
    let roll=0.15*sin(1.42*time+2.28*k);
    let offset=vec3f(orbit.x,y+lever,orbit.y);
    return Pebble(offset,vec3f(radius,h,radius*(0.78+0.21*sin(3.8*k))),roll);
}

fn riverbed(p:vec2f,t:f32)->vec3f{
    let radius=length(p);
    let wave=0.5+0.5*cos(85.0*radius-5.9*t+2.19*noise3(vec3f(p*23,0.79*t)));
    let reflection=exp(-9.0*radius*radius);
    let ripple=0.5+0.5*noise3(vec3f(36.0*p.x,96.0*p.y,0.77*t));
    return vec3f(0.05,0.37,0.42)*reflection*ripple*(0.32+0.61*pow(wave,4.0));
}

fn balance(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    var depth=6.0;
    var col=studio(rd);
    let ground=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    let gold=vec3f(1.0,0.69,0.28);
    let teal=vec3f(0.11,0.81,0.79);
    if ground>0.0 {
        depth=ground;
        let p=(ro+rd*ground).xz;
        col+=riverbed(p,time)*smoothstep(0.11,0.24,length(p));
    }
    for(var i=0;i<6;i++){
        let k=f32(i);
        let stone=piece(k,time);
        let turn=fxRotate(stone.roll);
        let delta=ro-stone.at;
        let o=vec3f(turn*delta.xy,delta.z)/stone.axes;
        let d=vec3f(turn*rd.xy,rd.z)/stone.axes;
        let hit=fxBall(o,normalize(d),1.0);
        let z=hit.x/length(d);
        if hit.x>=hit.y || z>depth {continue;}
        depth=z;
        let q=o+z*d;
        let local=q/stone.axes;
        let n=normalize(vec3f(transpose(turn)*local.xy,local.z));
        let facing=pow(1.0-abs(dot(rd,n)),3.0);
        let light=normalize(vec3f(-0.69,0.71,0.64));
        let sun=max(0.0,dot(n,light));
        let noise=fbm3(q*vec3f(3.7,1.7,3.4)+vec3f(k));
        let grain=noise3(q*54.0);
        let bed=select(vec3f(0.22,0.265,0.31),vec3f(0.56,0.34,0.26),i%3==1);
        let mineral=0.56+0.36*noise+0.19*grain;
        let vein=abs(0.22*q.x+q.y+0.18*sin(2.09*k)+0.32*noise-0.14);
        let quartz=1.0-smoothstep(0.023,0.057,vein);
        let ore=fxGlow(vein-0.103,0.019);
        let diffuse=mix(bed,vec3f(0.79,0.81,0.69),quartz*0.77)*mineral;
        let gleam=pow(max(0.0,dot(reflect(rd,n),light)),21.0);
        let wet=0.09+0.96*smoothstep(-0.93,0.27,q.y);
        col=diffuse*(0.32+0.93*sun)*wet;
        col+=vec3f(0.73,0.81,0.91)*(0.27*gleam+0.29*facing);
        col+=gold*ore*(0.43+0.18*cos(3.0*time+1.5*k));
    }
    var prev=vec3f(0);
    var a=piece(0.0,time);
    var b=piece(1.0,time);
    for(var j=0;j<=135;j++){
        let f=f32(j)/135.0;
        if j>0 && j%27==0 {
            a=b;
            b=piece(min(f32(j/27+1),5.0),time);
        }
        let level=f32(j%27)/27.0;
        let center=mix(a.at,b.at,smoothstep(0.0,1.0,level));
        let theta=f*21.36+time*1.55;
        let spiral=fxPolar(theta)*(0.245-0.139*f+0.016*sin(theta*1.84+time));
        let point=center+vec3f(spiral.x,0.046*sin(theta*0.47),spiral.y);
        if j>0 {
            let segment=fxTrail(ro,rd,prev,point);
            if segment.z<depth && segment.x<0.048 {
                let pulse=pow(0.5+0.5*cos(14.0*f-4.1*time),3.0);
                let width=0.00117+0.0016*pulse;
                col+=mix(gold,teal,0.47+0.43*sin(theta*0.51))*fxGlow(segment.x,width)*(0.36+0.66*pulse);
            }
            if j%9==0 && dot(point-ro,rd)<depth {col+=gold*fxStar(point-ro,rd,0.0024);}
        }
        prev=point;
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let aa=0.21*(dpdx(rd)+dpdy(rd));
    return 0.5*(balance(ro,normalize(rd+aa),time)+balance(ro,normalize(rd-aa),time));
}
