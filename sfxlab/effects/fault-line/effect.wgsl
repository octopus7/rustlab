// Place one seed per granite block. Half the difference of the two closest
// distances is a conservative bound for sphere tracing the open seams.
fn slabs(q:vec2f) -> vec4f {
    let p=q*7.8;
    let ip=floor(p);
    let v=fract(p);
    var near=9.0;
    var next=9.0;
    var picked=vec2f(0);
    for(var i=-1;i<=1;i++){
        for(var j=-1;j<=1;j++){
            let cell=vec2f(f32(i),f32(j));
            let seed=ip+cell;
            let pt=cell+0.13+0.74*vec2f(hash21(seed),hash21(seed+vec2f(27.3,4.1)));
            let diff=pt-v;
            let d2=dot(diff,diff);
            if d2<near {next=near;near=d2;picked=pt+ip;}
            else {next=min(next,d2);}
        }
    }
    return vec4f(picked/7.8,(sqrt(next)-sqrt(near))/15.6,hash21(picked));
}

fn surge(z:f32,phase:f32)->f32{
    let progress=0.17+0.44*(z+0.4);
    let life=fract(phase-progress+1.0);
    return smoothstep(0.0,0.09,life)*(1.0-smoothstep(0.13,0.56,life));
}

fn chasm(p:vec3f,phase:f32)->vec3f{
    let block=slabs(p.xz);
    let dist=block.x+0.03*sin(25.0*block.y);
    let ridge=exp(-20.0*dist*dist);
    let activeWave=surge(block.y,phase);
    let depth=0.084+0.059*block.w+activeWave*ridge*(0.060+block.w*0.177);
    let crown=p.y-depth-0.33*dot(p.xz-block.xy,fxPolar(block.w*fxTau));
    let gap=(0.003+ridge*activeWave*0.009)-block.z;
    let rim=length(p.xz)-0.379+0.046*noise3(vec3f(p.xz*15.0,2.0))+0.075*smoothstep(0.0,0.34,p.y);
    let d=max(max(max(gap,crown*0.94),-p.y),rim*0.61);
    // Neighbouring blocks can rise to different heights. Never skip the
    // next cell by marching a large vertical distance past its shared rim.
    let safe=max(p.y-0.416,max(0.0027,block.z));
    return vec3f(d,depth,safe);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let turn=fxRotate(-0.48);
    let st=turn*ro.xz;
    let ray=turn*rd.xz;
    let o=vec3f(st.x,ro.y,st.y);
    let d=vec3f(ray.x,rd.y,ray.y);
    let phase=fract(0.37*time+0.77);
    let hot=vec3f(1.0,0.22,0.029);
    let sun=vec3f(1.0,0.78,0.14);
    var c=fxFloor(o,d,hot*0.10,0.42);
    let start=boxRange(o,d,vec3f(-0.41,0.0,-0.41),vec3f(0.41,0.45,0.41));
    var tr=start.x;
    var depth=12.0;
    let ground=fxPlane(o,d,vec3f(0,1,0),0.0);
    if ground>0.0 {
        let floorPt=(o+d*ground).xz;
        let glimmer=surge(floorPt.y,phase);
        c+=hot*(1.0-smoothstep(0.28,0.37,length(floorPt)))*(0.52+glimmer);
    }
    for(var i=0;i<170 && tr<start.y;i++){
        let p=o+d*tr;
        let sd=chasm(p,phase);
        if sd.x<0.00054 {
            depth=tr;
            let e=vec2f(0.00069,-0.00069);
            let n=normalize(e.xyy*chasm(p+e.xyy,phase).x + e.yyx*chasm(p+e.yyx,phase).x
                    +e.yxy*chasm(p+e.yxy,phase).x + e.xxx*chasm(p+e.xxx,phase).x);
            let rocks=slabs(p.xz);
            let lift=surge(rocks.y,phase);
            let ridged=abs(rocks.x+0.03*sin(25.0*rocks.y));
            let heat=0.135+exp(-19.0*ridged*ridged)*(0.18+1.08*lift);
            let pattern=p*vec3f(21,65,21);
            let band=fbm3(pattern+vec3f(0,rocks.w,0));
            let grain=noise3(p*267.0);
            let ash=vec3f(0.38,0.36,0.43)*(0.15+0.70*band+grain*0.31);
            let light=max(0.0,dot(n,normalize(vec3f(-0.45,0.67,-0.6))));
            let cliff=smoothstep(0.0,0.03,sd.y-p.y);
            let inner=1.0-smoothstep(0.30,0.35,length(p.xz));
            let vein=1.0-smoothstep(0.002,0.029,abs(fbm3(p*32.0)-0.51+0.03*grain));
            let leak=exp(-112.0*max(0.0,rocks.z-0.002))+1.18*cliff;
            let glow=heat*(0.38*leak+vein*0.67+0.05+0.26*grain*leak)*(0.27+0.73*inner);
            c=ash*(0.33+0.91*light)*(0.49+0.51*inner)+mix(hot,sun,0.52*vein)*glow;
            break;
        }
        let step=max(0.00051,min(sd.z,sd.x*0.82));
        tr+=step;
    }
    for(var j=0;j<9;j++) {
        let z=f32(j)*0.073-0.292;
        let plume=surge(z,phase);
        let center=vec3f(0.04*sin(z*21.0),0.19+0.08*plume,z);
        let orb=center-o;
        let dist=fxRay(orb,d);
        let visible=smoothstep(-0.13,0.16,depth-dot(orb,d));
        c+=hot*0.30*plume*exp(-64.0*dist*dist)*visible;
    }
    for(var i=0;i<218;i++){
        let k=f32(i);
        let seed=hash21(vec2f(k,9.1));
        let z=0.51*(hash21(vec2f(k,1.3))-0.5);
        let age=fract(phase-0.19-0.44*(z+0.4)-0.146*seed+1.0)*2.70;
        if age>0.89 {continue;}
        let drift=fxPolar(k*2.393)*(0.22+0.32*seed);
        let speed=1.43+1.46*hash21(vec2f(k,5.0));
        let h=0.188+age*(speed-4.7*age);
        if h<0.065 {continue;}
        let pos=vec3f(age*drift.x-0.04*sin(22.0*z),h,z+age*drift.y);
        let tangent=vec3f(drift.x,speed-9.4*age,drift.y);
        let spark=fxTrail(o,d,pos,pos-tangent*(0.011+0.024*seed));
        if spark.z>depth || spark.x>0.077 {continue;}
        let fire=(1.0-0.66*spark.y)*(1.0-smoothstep(0.24,0.77,age))*smoothstep(0.0,0.055,age)*(1.0-smoothstep(0.045,0.075,spark.x));
        c+=mix(hot,sun,0.51*seed+0.21)*fxGlow(spark.x,0.0014+0.0038*seed)*fire;
    }
    return c;
}
