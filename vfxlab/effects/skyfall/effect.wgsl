fn lensNode(p:vec3f,r:vec3f,center:vec3f,axis:vec3f,energy:f32,angle:f32)->vec3f {
    let offset=p-center;
    let u=normalize(cross(axis,vec3f(0,1,0)));
    let v=cross(u,axis);
    let d=fxRay(offset,r);
    if d>0.18 {return vec3f(0);}
    let cyan=vec3f(0.043,0.66,0.95);
    var color=cyan*fxGlow(d,0.018)*(0.49+energy*0.51);
    let plane=fxPlane(offset,r,axis,0.0);
    if plane>0 {
        let pt=offset+plane*r;
        let q=vec2f(dot(pt,u),dot(pt,v));
        let s=fxFold(fxRotate(angle)*q,4.0);
        let cut=abs(abs(s.x-0.044)+abs(s.y)*0.53-0.011);
        color+=vec3f(1.0,0.62,0.24)*fxGlow(cut,0.0019);
        color+=cyan*fxGlow(length(q)-0.045,0.0025);
    }
    color+=cyan*0.33*fxGlow(d-0.022,0.002);
    return color*(1.0-smoothstep(0.087,0.176,d));
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let phase=fract(time/3.62)*3.62;
    let charge=smoothstep(0.1,1.68,phase)*(1.0-smoothstep(2.23,3.58,phase));
    let fire=smoothstep(1.62,1.84,phase)*(1.0-smoothstep(2.12,2.74,phase));
    let rebound=max(phase-1.84,0.0);
    let ripple=1.0-exp(-2.73*rebound);
    let impact=exp(-4.6*rebound)*smoothstep(1.76,1.87,phase);
    let focus=vec3f(0,0.483+0.032*cos(time*3.2)+0.081*impact,0);
    let gold=vec3f(1.0,0.54,0.14);
    let blue=vec3f(0.11,0.47,1.0);
    let white=vec3f(0.81,0.97,1.0);
    var c=fxFloor(ro,rd,mix(vec3f(0.10,0.02,0.11),blue*0.41,charge),0.41);
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if floorT>0.0 {
        let q=(ro+floorT*rd).xz;
        let r=length(q);
        let u=fxFold(fxRotate(time*0.93)*q,12.0);
        let arrow=abs(abs(u.y)*0.71-u.x+0.235+0.091*charge);
        let sight=fxGlow(arrow,0.0021)*(1.0-smoothstep(0.02,0.067,abs(u.y)));
        let warn=fxGlow(r-0.327,0.002)+0.47*fxGlow(r-0.313,0.002);
        let disc=0.5*fxGlow(r-0.087-0.312*ripple,0.013);
        c+=mix(vec3f(1.0,0.084,0.05),gold,charge)*(sight+0.81*warn)*(1.0-ripple*(1.0-smoothstep(2.96,3.61,phase)))*0.81;
        c+=blue*disc*exp(-rebound*1.7)*fire;
        c+=gold*(0.13+1.9*fire)*exp(-r*r*71.0);
    }
    for(var j=0;j<4;j++){
        let a=f32(j)*1.5707963+1.23*time+charge*0.9;
        let arm=fxPolar(a)*(0.311-0.048*charge+0.071*impact);
        let origin=vec3f(arm.x,0.342+0.057*sin(a*3.0+time*1.6)+charge*0.10,arm.y);
        let axis=normalize(focus-origin+vec3f(0.0,0.054,0.039));
        c+=lensNode(ro,rd,origin,axis,charge,a+time);
        let s=fxTrail(ro,rd,origin,focus);
        c+=blue*fxGlow(s.x,0.0027+0.0036*fire)*(0.13+0.97*charge);
        let bead=mix(origin,focus,fract(time*2.84+f32(j)*0.25));
        c+=white*fxStar(bead-ro,rd,0.0032)*charge;
    }
    c+=gold*fxStar(focus-ro,rd,0.004+0.007*charge);
    c+=blue*fxGlow(fxRay(focus-ro,rd),0.048)*(0.05+charge*0.52);
    let bottom=vec3f(0,mix(focus.y,0.014,smoothstep(1.62,1.84,phase)),0);
    if fire>0.0 {
        let core=fxTrail(ro,rd,focus,bottom);
        let twist=sin(21.7*core.y-12.0*time);
        c+=blue*fire*fxGlow(core.x,0.020+0.004*twist);
        c+=white*fire*fxGlow(core.x,0.006+0.008*impact);
        for(var j=0;j<3;j++){
            var prev=focus;
            for(var k=1;k<=29;k++){
                let age=f32(k)/29.0;
                let radial=fxPolar(11.6*age+f32(j)*2.094+time*7.0)*sin(3.14159*age)*0.074;
                let point=mix(focus,bottom,age)+vec3f(radial.x,0.0,radial.y);
                let beam=fxTrail(ro,rd,prev,point);
                c+=gold*fxGlow(beam.x,0.0024)*fire*0.67;
                prev=point;
            }
        }
        c+=white*fxStar(bottom-ro,rd,0.018)*impact;
    }
    if rebound>0.0 {
        for(var i=0;i<64;i++){
            let f=f32(i);
            let seed=hash21(vec2f(f,2.3));
            let u=fxPolar(f*2.39996)*(0.42+seed*0.43);
            let v=vec3f(u.x,0.46+1.11*hash21(vec2f(1,f)),u.y);
            let tip=v*rebound-vec3f(0.0,2.21*rebound*rebound,0.0);
            if tip.y<0.0 || length(tip.xz)>0.46 {continue;}
            let tail=tip-min(0.065,rebound)*(v-vec3f(0,4.42*rebound,0));
            let s=fxTrail(ro,rd,tail,tip);
            let fade=smoothstep(0.0,0.024,tip.y)*(1.0-smoothstep(0.29,0.45,length(tip.xz)));
            c+=mix(blue,gold,seed)*fxGlow(s.x,0.0028)*fade*(0.13+s.y);
        }
    }
    // Shoulder on the brightest values keeps detail in the focused column.
    return c/(vec3f(0.89)+0.43*c);
}
