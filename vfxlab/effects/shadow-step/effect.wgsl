fn cloakDistance(p:vec3f)->vec2f{
    let q=p-vec3f(0.039,0.123,0);
    let hood=length(q*vec3f(1.05,0.95,1.0))-0.086;
    let face=length((q-vec3f(0.042,-0.011,0.047))*vec3f(1.09,1.0,0.95))-0.07;
    let mask=max(hood,-face);
    let eye=q-vec3f(0.061,-0.010,0.046);
    let c=dot(eye,vec3f(0.731,0,-0.683));
    let b=dot(eye,vec3f(0.683,0,0.731));
    let holes=length(vec3f(abs(c)-0.021,(eye.y-0.24*abs(c))*3.1,(b+0.015)*1.41))-0.014;
    let veil=length((q-vec3f(0.014,-0.017,0.015))*vec3f(1.08,1.0,1.08))-0.046;
    var m=vec2f(mask*0.89,0);
    if(veil*0.92<m.x){m=vec2f(veil*0.92,1);}
    if(holes*0.31<m.x){m=vec2f(holes*0.31,2);}
    // Fluted folds sweep away from the sprint.
    let drop=clamp(0.094-p.y,0.0,0.296);
    let cloth=p.xz+vec2f(0.015+drop*drop*1.89,0);
    let angle=atan2(cloth.x,cloth.y);
    let rad=length(cloth*vec2f(0.697,1));
    let width=0.061+0.19*drop+0.009*cos(7.0*angle+drop*5.6);
    let bottom= -0.152-0.02*sin(angle*5.0)-0.017*cos(angle*8.0);
    let skirt=max((bottom-p.y)*0.39,-0.189-p.y);
    let d=max(rad-width,max(skirt,p.y-0.075+0.26*rad));
    if(d*0.49<m.x){m=vec2f(d*0.49,3);}
    let collar=length(vec2f(length(vec2f(p.x+0.005,p.z)*vec2f(0.93,1))-0.080,p.y-0.067+0.21*p.x))-0.011;
    if(collar<m.x){m=vec2f(collar*0.8,4);}
    let clasp=length(p-vec3f(0.049,0.05,0.065))-0.018;
    if(clasp<m.x){m=vec2f(clasp,5);}
    return m;
}
fn path(u:f32)->vec3f{
    return vec3f(-0.264+0.566*u,0.271+0.115*sin(3.14159*u),0.084*cos(4.6*u)+0.082*u);
}
fn traveller(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let age=fract(time*0.39+0.067);
    let ice=vec3f(0.09,0.711,1.33);
    let blue=vec3f(0.167,0.25,1.05);
    let tPlane=select(8.0,-ro.y/min(-0.0001,rd.y),rd.y<0.0);
    let ground=ro+tPlane*rd;
    var col=fxFloor(ro,rd,vec3f(0.018,0.028,0.092),0.34);
    var nearest=tPlane;
    for(var j=0;j<4;j++){
        let k=3.0-f32(j);
        let u=fract(age-0.212*k+1.0);
        let fade=smoothstep(0.0,0.092,u)*(1.0-smoothstep(0.923,1.0,u));
        let pos=path(u);
        // The cloak unfurls during the first strides so the full train clears the frame.
        let size=(1.0-0.113*k)*(0.45+0.55*smoothstep(0.0,0.43,u));
        let origin=(ro-pos)/size;
        let width=length((ground-pos).xz);
        let haze=fxRay(pos-ro,rd);
        col+=blue*fade*exp(-23.0*haze*haze)*0.12;
        col+=blue*exp(-93.0*width*width)*fade*(0.21-0.048*k);
        let span=boxRange(origin,rd,vec3f(-0.411,-0.237,-0.156),vec3f(0.167,0.235,0.148));
        var t=span.x;
        for(var i=0;i<110&&t<span.y;i++){
            let p=origin+rd*t;
            let d=cloakDistance(p);
            if(d.x>0.00065){t+=d.x;continue;}
            let e=vec2f(0.0012,-0.0012);
            let n=normalize(e.xyy*cloakDistance(p+e.xyy).x+e.yyx*cloakDistance(p+e.yyx).x
                +e.yxy*cloakDistance(p+e.yxy).x+e.xxx*cloakDistance(p+e.xxx).x);
            let rim=pow(clamp(1.0+dot(n,rd),0,1),1.62);
            let key=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.44))));
            let smoke=fbm3(p*26.0+vec3f(time*2.6,0,0));
            let fabric=vec3f(0.027,0.031,0.085)+vec3f(0.13,0.154,0.341)*key;
            let bronze=fxBrass(n,rd,vec3f(0.86,0.45,0.16));
            var cloth=fabric+ice*(0.12+0.25*smoke+0.18*k)*rim;
            if(d.y==0.0){
                let q=p-vec3f(0.039,0.123,0);
                let brim=length((q-vec3f(0.042,-0.011,0.047))*vec3f(1.09,1.0,0.95))-0.07;
                cloth+=vec3f(0.57,0.27,0.13)*fxGlow(brim-0.012,0.0019);
                cloth+=ice*0.41*fxGlow(brim-0.005,0.0027);
            }
            if(d.y==1.0){cloth=vec3f(0.009,0.008,0.026);}
            if(d.y==2.0){cloth=vec3f(0.61,1.78,1.89);}
            if(d.y==3.0){
                let drop=clamp(0.094-p.y,0.0,0.296);
                let v=p.xz+vec2f(0.015+drop*drop*1.89,0);
                let angle=atan2(v.x,v.y);
                let hem=p.y+0.152+0.02*sin(angle*5.0)+0.017*cos(angle*8.0);
                cloth+=blue*(0.16+smoke*0.38)*smoothstep(0.069,0.205,-p.y);
                cloth+=ice*(0.28+smoke*0.52)*(0.56*fxGlow(hem-0.031,0.0021)+fxGlow(hem-0.016,0.0037));
                cloth+=vec3f(0.31,0.14,0.05)*fxGlow(hem-0.024,0.0014);
            }
            if(d.y==4.0){cloth=bronze+ice*0.13;}
            if(d.y==5.0){cloth=ice*(0.58+rim+0.34*key)+vec3f(0.052,0.12,0.28)+pow(max(0.0,dot(n,normalize(vec3f(0.53,0.38,0.81)))),21.0);}
            let w=exp(-0.43*k);
            let ghost=cloth+ice*(0.13*k+0.23*smoke*(1.0-w));
            col=mix(col,ghost,fade*w);
            if(k==0.0&&fade>0.5){nearest=t*size;}
            break;
        }
        for(var eye=0;eye<2;eye++){
            let e=select(-0.021,0.021,eye==1);
            let delta=vec3f(0.089+0.731*e,0.118,0.036-0.683*e)-origin;
            let face=max(0.0,dot(-rd,vec3f(0.683,0,0.731)));
            col+=ice*fade*exp(-0.51*k)*face*fxStar(delta,rd,0.0057)*0.72;
        }
    }
    // Long, tapered strands trace the previous positions along the dash.
    for(var j=0;j<67;j++){
        let id=f32(j);
        let hot=hash21(vec2f(id,7.47));
        let lag=fract(0.41*time+hash21(vec2f(id,3.9)));
        let u=fract(age-lag+1.0);
        let phase=time*5.71+id;
        let v=path(u)+vec3f(-0.031,0.32*(hot-0.57),0.099*cos(phase))-ro;
        let z=dot(v,rd);
        let offset=v-rd*z;
        if(z>nearest||dot(offset,offset)>0.016){continue;}
        let tail=vec3f(0.039+0.087*hot,0.021*sin(phase),0.019*cos(phase));
        let projected=tail-dot(tail,rd)*rd;
        let along=clamp(dot(offset,projected)/max(0.000001,dot(projected,projected)),0,1);
        let d=offset-along*projected;
        let speed=(1.0-along)*(1.0-lag)*sin(u*3.14159);
        col+=mix(blue,ice,hot)*speed*(0.55*exp(-dot(d,d)*55000.0)+0.13*exp(-dot(d,d)*2500.0));
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let e=0.25*(dpdx(rd)-dpdy(rd));
    return 0.5*(traveller(ro,normalize(rd+e),time)+traveller(ro,normalize(rd-e),time));
}
