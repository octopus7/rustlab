fn netCenter(t: f32) -> vec3f {
    let lift=smoothstep(-0.91,0.84,sin(2.47*t-3.69));
    return vec3f(0.053*sin(3.14*t)*lift,0.201+0.114*lift,0.024*cos(t*2.86));
}

fn netVertex(i: f32,u: f32,hand: f32,t: f32) -> vec3f {
    let lift=smoothstep(-0.91,0.84,sin(2.47*t-3.69));
    let a=i*fxTau/9.0+hand*(2.62*u-0.21)+t*0.44;
    let center=netCenter(t);
    let height=mix(-0.172,0.172+0.113*lift,u);
    let radius=mix(0.311*u,0.182*pow(max(0.0,sin(3.766*u)),0.619)+0.022*u,lift);
    let throat=smoothstep(0.72,0.921,u);
    let size=radius+throat*lift*0.024*sin((u-0.912)*17.0);
    return center+vec3f(fxPolar(a)*size,height).xzy;
}

fn netRay(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let center=netCenter(t);
    let wisp=center+vec3f(0.058*sin(t*5.6),0.017+0.037*cos(t*6.9),0.057*cos(4.19*t));
    let sky=vec3f(0.081,0.729,1.341);
    let red=vec3f(1.261,0.142,0.267);
    let amber=vec3f(1.341,0.611,0.059);
    var rgb=fxFloor(ro,rd,red*0.112+sky*0.049,0.253);
    var block=8.0;
    let ball=fxBall(ro-wisp,rd,0.067);
    if ball.x<ball.y {
        block=ball.x;
        let n=normalize(ro+rd*block-wisp);
        rgb=fxBrass(n,rd,sky)*0.41+sky*0.673;
        let eye=length(vec2f(abs(n.x)-0.36,n.y*0.48-0.061));
        if eye<0.127 && n.z>0.0 {rgb=vec3f(0.008,0.043,0.113);}
    }
    let light=fxRay(wisp-ro,rd);
    rgb+=sky*fxGlow(light-0.067,0.013)*0.53;
    for(var j=0;j<18;j++){
        let hand=select(-1.0,1.0,j>=9);
        let f=f32(j%9);
        var prev=netVertex(f,0.0,hand,t);
        var strand=0.0;
        for(var k=1;k<=24;k++){
            let u=f32(k)/24.0;
            let next=netVertex(f,u,hand,t);
            let hit=fxTrail(ro,rd,prev,next);
            let energy=0.53+0.21*sin(16.0*u-t*4.1+hand*0.81);
            if hit.z<block {strand=max(strand,fxGlow(hit.x,0.0021)*energy);}
            prev=next;
        }
        rgb+=mix(red,amber,0.42+0.39*hand)*strand;
    }
    var rim=netVertex(0.0,1.0,1.0,t);
    for(var j=1;j<=9;j++){
        let end=netVertex(f32(j),1.0,1.0,t);
        let cord=fxTrail(ro,rd,rim,end);
        if cord.z<block {rgb+=amber*fxGlow(cord.x,0.0031)*0.69;}
        if dot(rim-ro,rd)<block {rgb+=amber*fxStar(rim-ro,rd,0.0027)*0.76;}
        rim=end;
    }
    for(var i=0;i<23;i++){
        let f=f32(i);
        let age=fract(t*0.658+hash21(vec2f(f,5.2)));
        let pos=center+vec3f(fxPolar(f*2.39+age*3.2)*(0.169+0.115*age),0.26*age-0.157).xzy;
        if dot(pos-ro,rd)<block {
            rgb+=mix(red,amber,age)*fxStar(pos-ro,rd,0.0023)*sin(age*3.14159);
        }
    }
    return rgb;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let diagonal = 0.235 * (dpdx(rd) + dpdy(rd));
    return 0.5 * (netRay(ro, normalize(rd + diagonal), time)
                + netRay(ro, normalize(rd - diagonal), time));
}
