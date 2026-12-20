fn corona(ray:vec3f,time:f32)->vec3f{
    let v=normalize(ray+vec3f(0.00001));
    let swirl=vec2f(cos(time*0.36),sin(time*0.36));
    let gas=vec3f(dot(v.xz,swirl),v.y,dot(v.xz,vec2f(-swirl.y,swirl.x)));
    let cloud=fbm3(4.1*gas+vec3f(0,time*0.54,0));
    let thread=noise3(gas*22.0+vec3f(0,cloud*5.3,time*0.8));
    return vec3f(1.63,0.31+0.64*cloud,0.107)*(0.24+cloud*cloud*1.42+0.37*thread);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let body=vec3f(0,0.344+0.013*sin(time*2.7),0);
    let a=ro-body;
    let drum=sin(time*2.1);
    let radius=0.206+0.007*drum;
    let closest= -dot(a,rd);
    let tangent=a+closest*rd;
    let r=length(tangent);
    let d=abs(r-radius);
    var limit=5.0;
    let gold=vec3f(1.41,0.49,0.071);
    let ruby=vec3f(1.23,0.094,0.034);
    let normal=tangent/max(0.00001,r);
    let fiery=corona(normal,time);
    var col=studio(rd)+fiery*(0.37*exp(-12.0*d)+0.61*exp(-69.0*d));
    if(r<radius){
        limit=closest-sqrt(max(0.0,radius*radius-r*r));
        let p=(a+rd*limit)/radius;
        let relief=fbm3(p*4.9-vec3f(0.28*time,0,0));
        let crack=abs(fbm3(p*7.31+vec3f(4.63,relief,9.2))-0.473);
        col=vec3f(0.015,0.008,0.022)+vec3f(0.093,0.064,0.136)*relief*relief;
        col+=ruby*(0.073+0.23*exp(-19.0*d))*exp(-131.0*crack);
        col+=fiery*(0.63*exp(-178.0*d)+0.058*exp(-21.0*d));
    }
    col+=vec3f(1.83,1.13,0.53)*exp(-266.0*d);
    // A warped disk of spiralling plasma in the sun's equatorial plane.
    // Integrate it together with radial prominences, using the sun as a depth stop.
    let tilt=0.401+0.21*sin(0.94*time);
    let n=normalize(vec3f(0.298,1,tilt));
    let right=normalize(cross(n,vec3f(0,0,1)));
    let basis=mat3x3f(right,n,cross(right,n));
    let span=boxRange(a,rd,vec3f(-0.45),vec3f(0.45));
    let width=min(span.y,limit)-span.x;
    if(width>0.0&&r<0.46){
        let steps=ceil(min(147.0,width*193.0));
        let dt=width/steps;
        for(var i=0;i<i32(steps);i++){
            let p=(a+rd*(span.x+(f32(i)+0.5)*dt))*basis;
            let radius3=length(p);
            let radial=length(p.xz);
            if(radius3>0.44){continue;}
            let distance=radius3-radius;
            if(distance<0.13){
                let skin=p/radius3;
                let distortion=fbm3(skin*5.2-vec3f(0.43*time,1.57*time,0)+distance*9.0);
                let ray=noise3(skin*vec3f(19.0,22.0,19.0)+vec3f(time*0.3,0,7.0));
                let tongue=smoothstep(0.44,0.79,distortion+0.24*ray-4.3*distance);
                col+=ruby*tongue*exp(-18.0*distance)*dt*mix(5.0,12.0,smoothstep(0.11,0.21,r));
            }
            if(radial<0.207||abs(p.y)>0.078){continue;}
            let angle=atan2(p.x,p.z);
            let phase=3.0*angle+3.3*time+35.0*radial;
            let lane=radial+0.009*sin(phase);
            let light=exp(-16.0*max(0.0,lane-0.229))*(1.0-smoothstep(0.383,0.442,radial));
            let lifted=p.y+0.012*sin(phase+0.03*time);
            let soot=fbm3(vec3f(4.0*cos(phase),54.0*lane,4.0*sin(phase)+lifted*52.0));
            let band=exp(-6340.0*lifted*lifted);
            let ring=(0.50+0.50*sin(242.0*lane+4.4*soot));
            let heat=band*light*(0.16+soot*soot*1.74+0.53*ring);
            col+=dt*heat*mix(ruby,gold,ring)*32.0;
        }
    }
    // Dark satellites take turns eclipsing the emissive parts of the disk.
    for(var j=0;j<4;j++){
        let id=f32(j);
        let angle=1.66*id+time*(0.71+0.17*id);
        let moon=basis*vec3f(cos(angle)*(0.32+0.021*id),0.054*sin(3.53*angle),sin(angle)*0.351);
        let delta=moon-a;
        let t=dot(delta,rd);
        let side=t*rd-delta;
        let size=0.038-0.006*id;
        let gap=size*size-dot(side,side);
        if t<limit {
            col+=gold*0.32*fxGlow(length(side)-size,0.0017);
        }
        if(t<limit&&gap>0){
            limit=t-sqrt(gap);
            let face=(side-rd*sqrt(gap))/size;
            let key=max(0.0,dot(face,-normalize(moon)));
            let lunar=fbm3(face*4.2);
            col=vec3f(0.048,0.032,0.074)+gold*(0.24+0.70*lunar)*key;
            col+=gold*0.35*fxGlow(length(side)-size,0.0013);
            col+=vec3f(0.21,0.17,0.42)*lunar*max(0.0,face.y);
            col+=gold*pow(clamp(1.0+dot(rd,face),0,1),4.2);
        }
    }
    // Arcing prominences of superheated plasma erupt from the poles.
    for(var i=0;i<7;i++){
        let id=f32(i);
        let phase=fract(0.32*time+0.618*id);
        let phi=2.4*id+time*0.29;
        let radial=fxPolar(phi);
        let axis=basis*vec3f(0.84*radial.x,select(0.542,-0.542,i%2==1),0.84*radial.y);
        let tang=basis*vec3f(-radial.y,0,radial.x);
        var prev=axis*radius;
        var flare=vec2f(1.0,0.0);
        for(var j=0;j<=18;j++){
            let u=f32(j)/18.0;
            let crest=sin(3.14159*u);
            let point=axis*(radius-0.015+crest*phase*0.154)+tang*(u-0.5)*0.106;
            if j>0 {
                let trail=fxTrail(a,rd,prev,point);
                if trail.z<limit && trail.x<flare.x { flare=vec2f(trail.x,crest); }
            }
            prev=point;
        }
        col+=mix(ruby,gold,flare.y)*fxGlow(flare.x,0.0021+0.0011*flare.y)*sin(3.14159*phase)*0.62;
    }
    for(var i=0;i<66;i++){
        let id=f32(i);
        let s=hash21(vec2f(2.8,id));
        let age=fract(0.32*time+id*0.61803);
        let a0=id*1.74+2.3*age;
        let orbit=fxPolar(a0)*(0.218+age*0.233);
        let point=basis*vec3f(orbit.x,(s-0.5)*(0.13+age*0.24),orbit.y);
        let delta=point-a;
        if dot(rd,delta)<limit {
            let d0=fxRay(delta,rd);
            col+=mix(ruby,vec3f(1.74,1.01,0.29),s)*fxGlow(d0,0.0012+s*s*0.0022)*sin(3.14159*age);
        }
    }
    return col;
}
