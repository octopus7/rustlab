// The body swims in place. The mountain pass and cloud belt travel with it.
fn ridge(p:vec3f,c:vec2f,h:f32,width:f32)->f32{
    let v=p.xz-c;
    let d=max(max(abs(v.x),abs(v.y)),dot(abs(v),vec2f(0.61,0.83)));
    return (d+(p.y-h)*width)/sqrt(1.0+width*width);
}

fn elder(p:vec3f,t:f32)->vec2f{
    let q=vec3f(p.xy,abs(p.z));
    let hull=q-vec3f(0.041,0.0,0);
    let shell=length(hull*vec3f(0.51,1.0,0.65))-0.133;
    let r=length(hull.xz*vec2f(0.82,1));
    let belt=length(vec2f(r-0.209,hull.y+0.028))-0.014;
    var hit=vec2f(shell,1);
    if belt<hit.x {hit=vec2f(belt,2);}
    let nod=0.022*sin(2.1*t);
    let head=q-vec3f(-0.31,0.031+nod,0);
    let neck=fxRod(q,vec3f(-0.13,-0.032,0),vec3f(-0.308,0.027+nod,0))-0.049;
    let skull=length(head*vec3f(0.78,1.1,0.90))-0.065;
    let beak=length((head-vec3f(-0.048,-0.012,0))*vec3f(0.73,1.0,0.79))-0.042;
    let mouth=abs(head.y+0.021+0.11*head.z)-0.002;
    let face=max(min(skull,beak),min(-mouth,-head.x+0.012));
    if min(face,neck)<hit.x {hit=vec2f(min(face,neck),3);}
    let eye=length(head-vec3f(-0.031,0.015,0.060))-0.014;
    if eye<hit.x {hit=vec2f(eye,4);}

    for(var j=0;j<2;j++){
        let f=f32(j);
        let origin=vec3f(-0.11+0.297*f,-0.054,0.135);
        let wing=q-origin;
        let stroke=0.33+0.57*sin(2.1*t-0.94*f);
        let xyz=vec3f(wing.x,fxRotate(-stroke)*wing.yz);
        let drag=(f-0.43)*0.34+0.19*sin(2.1*t);
        let local=xyz-vec3f(drag*xyz.z,0.17*xyz.z*xyz.z,0.095);
        let paddle=length(local*vec3f(0.54,1.0,0.277))-0.043+0.049*local.z;
        if paddle<hit.x {hit=vec2f(paddle,5);}
    }
    let tail=fxRod(q,vec3f(0.213,-0.047,0),vec3f(0.371,-0.068+0.024*sin(2.1*t),0))
        -max(0.003,0.032-0.16*(q.x-0.22));
    if tail<hit.x {hit=vec2f(tail,3);}
    let range=max(p.y-0.11,0.0);
    let drift=vec3f(0.042*range,0,0.039*range);
    let m=p+drift;
    let peak=min(ridge(m,vec2f(0.046,-0.049),0.38,0.48),
        min(ridge(m,vec2f(-0.086,0.004),0.255,0.51),ridge(m,vec2f(0.156,0.048),0.278,0.48)));
    let limestone=peak+0.017*(noise3(p*27.0)-0.5)+0.006*(noise3(p*58.0)-0.5);
    let land=max(limestone,max(0.065-p.y,r-0.162));
    if land<hit.x {hit=vec2f(land,6);}
    return hit;
}

fn world(o:vec3f,d:vec3f,t:f32)->vec3f{
    let turn=fxRotate(-0.31+0.25*cos(0.81*t));
    let a=turn*o.xz;
    let b=turn*d.xz;
    let ro=vec3f(a.x,o.y-0.266-0.024*cos(2.1*t),a.y);
    let rd=vec3f(b.x,d.y,b.y);
    let range=boxRange(ro,rd,vec3f(-0.433,-0.309,-0.47),vec3f(0.417,0.416,0.47));
    let gold=vec3f(1.0,0.63,0.14);
    let aqua=vec3f(0.059,0.88,0.94);
    var col=fxFloor(o,d,aqua*0.056,0.32);
    var tr=range.x;
    var depth=6.0;
    for(var i=0;i<144 && tr<range.y;i++){
        let p=ro+tr*rd;
        let hit=elder(p,t);
        if hit.x<0.00038 {
            let e=vec2f(0.00068,-0.00068);
            let n=normalize(e.xyy*elder(p+e.xyy,t).x+e.yyx*elder(p+e.yyx,t).x
                +e.yxy*elder(p+e.yxy,t).x+e.xxx*elder(p+e.xxx,t).x);
            let sunlight=0.31+0.71*max(0.0,dot(normalize(vec3f(-0.61,0.79,0.51)),n));
            let rim=pow(1.0-abs(dot(n,rd)),2.4);
            let grain=fbm3(p*72.0);
            let skin=vec3f(0.29,0.46,0.52)*(0.68+0.54*grain);
            let crack=abs(fbm3(31.0*p)-0.54);
            col=skin*sunlight+aqua*fxGlow(crack,0.017)*0.34+0.41*rim*aqua;
            if hit.y==1.0 {
                let angle=atan2(p.z,p.x-0.041);
                let shield=abs(fract(angle*14.0/fxTau)-0.5);
                let stepLine=abs(abs(p.y-0.034)-0.038+0.031*shield);
                let seam=min(stepLine,0.094*shield);
                let base=mix(vec3f(0.16,0.26,0.25),vec3f(0.24,0.66,0.37),smoothstep(-0.035,0.16,p.y));
                col=base*sunlight*(0.51+grain)+gold*0.68*fxGlow(seam,0.00186);
            }
            if hit.y==2.0 {col=fxBrass(n,rd,gold);}
            if hit.y==4.0 {
                let gaze=length(p.xy-vec2f(-0.345,0.046+0.022*sin(2.1*t)));
                col=(gold*(0.7+0.66*sunlight)+0.33*rim)*smoothstep(0.004,0.008,gaze);
            }
            if hit.y==6.0 {
                let peak=p.y+0.12*grain+0.05*n.y;
                let moraine=mix(vec3f(0.19,0.49,0.29),vec3f(0.45,0.38,0.34),smoothstep(0.14,0.24,peak));
                col=mix(moraine,vec3f(0.90,0.949,1.0),smoothstep(0.272,0.315,peak));
                col*=sunlight*(0.56+0.89*grain);
                col+=vec3f(0.07,0.13,0.19)*rim;
            }
            depth=tr;
            break;
        }
        tr+=hit.x*0.68;
    }

    for(var j=0;j<22;j++){
        let k=f32(j);
        let u=fract(t*0.134+0.618*k);
        let q=vec3f((u-0.5)*0.84,0.153+0.075*hash21(vec2f(k,2.7)),0.28*(2.0*hash21(vec2f(9.4,k))-1.0));
        let v=q-ro;
        let dims=vec3f(0.42,1.27,0.69);
        let ray=rd*dims;
        let param=dot(v*dims,ray)/dot(ray,ray);
        let fade=smoothstep(-0.035,0.040,depth-param);
        let offset=v-rd*param;
        let fog=length(offset*dims);
        let soft=noise3(51.0*offset+vec3f(k,t*0.24,2.6));
        let alpha=0.47*exp(-2011.0*fog*fog)*sin(3.14159*u)*fade*(0.69+0.63*soft);
        col=mix(col,vec3f(0.79,0.83,0.94),alpha);
    }
    // A flight of tiny birds establishes the scale of the mountain range.
    for(var i=0; i<7; i++){
        let k=f32(i);
        let a=0.85*t+0.31*k;
        let r=0.181+0.041*hash21(vec2f(k,3));
        let bird=vec3f(r*cos(a),0.297+0.069*sin(2.0*a+k),r*sin(a));
        if dot(bird-ro,rd)>depth {continue;}
        let wing=vec3f(0.013*cos(a),0.0,0.013*sin(a));
        let flap=vec3f(0,0.008*sin(8.0*t-k),0);
        let line=min(fxTrail(ro,rd,bird,bird+wing+flap).x,fxTrail(ro,rd,bird,bird-wing+flap).x);
        col+=vec3f(1.0,0.82,0.51)*fxGlow(line,0.00113);
    }
    return col;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let px=0.236*(dpdx(rd)+dpdy(rd));
    return 0.5*(world(ro,normalize(rd+px),time)+world(ro,normalize(rd-px),time));
}
