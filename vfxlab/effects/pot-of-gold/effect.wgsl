var<private> shower:f32;
var<private> raining:f32;

fn potPoint(p:vec3f)->vec3f {
    return p-vec3f(-0.105,0.164,0.019);
}

fn coinPoint(p:vec3f,i:f32)->vec3f {
    let age=fract(raining*0.79+i/9.0);
    let a=2.39996*i;
    let dir=fxPolar(a);
    let xz=dir*(0.148-0.058*age);
    let q=potPoint(p)-vec3f(xz.x+0.288*(1.0-age),0.063+0.359*(1.0-age*age),xz.y);
    let v=fxRotate(a+age*6.3)*q.xy;
    return vec3f(v.x,fxRotate(0.77*cos(age*12.5+a))*vec2f(v.y,q.z));
}

fn rainGoldSurface(p:vec3f)->vec2f {
    let q=potPoint(p);
    let r=length(q.xz);
    let y=q.y;
    let body=max(length(vec3f(q.x,1.19*y,q.z))-0.174,y-0.091)*0.82;
    let lip=length(vec2f(r-0.139,y-0.091))-0.019;
    let belt=length(vec2f(r-0.154,y+0.067))-0.007;
    let leg=fxFold(q.xz,3.0);
    let foot=length(vec3f(leg.x-0.107,y+0.123,leg.y))-0.036;
    let handle=length(vec2f(length(vec2f(abs(q.x)-0.169,y-0.046))-0.042,q.z))-0.012;
    var hit=vec2f(min(min(body,handle),foot),1);
    if min(lip,belt)<hit.x {hit=vec2f(min(lip,belt),2);}
    let xz=fxRotate(0.176)*q.xz;
    let u=floor(xz/0.045+0.5);
    let id=hash21(u+vec2f(1.07,1.31));
    let k=xz-u*0.045;
    let h=0.171-0.61*length(u)*0.045+id*0.022;
    let pile=max(max(length(k)-0.021,y-h),max(0.081-y,r-0.128));
    if pile<hit.x {hit=vec2f(pile,3);}
    if shower>0.004 {
        for(var i=0;i<9;i++){
            let f=f32(i);
            let v=coinPoint(p,f);
            let age=fract(raining*0.79+f/9.0);
            let size=shower*smoothstep(0.0,0.124,age);
            let coin=max(length(v.xy)-0.037*size,abs(v.z)-0.007*size);
            if coin<hit.x {hit=vec2f(coin,4.0+f);}
        }
    }
    return hit;
}

fn rainGold(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(time*0.217);
    shower=smoothstep(0.067,0.319,phase)*(1.0-smoothstep(0.759,0.98,phase));
    raining=time;
    let iron=vec3f(0.126,0.137,0.182);
    let mint=vec3f(0.013,0.77,0.35);
    let turn=fxRotate(0.32*sin(time*1.68));
    let eye=ro-vec3f(0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,mix(mint,gold,shower*0.62)*0.19,0.341);

    let span=boxRange(o,d,vec3f(-0.354,0,-0.21),vec3f(0.414,0.684,0.231));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<97 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=rainGoldSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*rainGoldSurface(p+e.xyy).x+e.yyx*rainGoldSurface(p+e.yyx).x+
                            e.yxy*rainGoldSurface(p+e.yxy).x+e.xxx*rainGoldSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            let q=potPoint(p);
            if mat==1 {
                col=fxBrass(n,d,iron)+iron*(0.23+0.19*light+0.26*noise3(q*126.0));
                let face=fxFold(q.xz,4.0);
                let v=vec2f(face.y,q.y);
                let seal=length(v)-0.069;
                let leaf=fxFold(fxRotate(0.785)*v,4.0);
                let clover=length(leaf.xy-vec2f(0.027,0.0))-0.023;
                if clover<0 && length(q.xz)<0.18 {col=mint*(0.71+0.39*light);}
                col+=gold*0.71*fxGlow(seal,0.0021);
                col+=gold*shower*0.27*exp(-46.0*abs(q.y-0.086));
            }
            if mat==3 {
                col*=0.86+0.16*cos(541.0*q.y);
                col+=gold*0.19;
            }
            if mat>=4 {
                let v=coinPoint(p,f32(mat-4));
                let diamond=abs(v.x)+abs(v.y)*0.72;
                col*=1.0-0.63*fxGlow(diamond-0.016,0.0014);
                col+=gold*(0.15+0.61*fxGlow(length(v.xy)-0.031,0.0013));
            }
            break;
        }
        depth+=hit.x*0.82;
    }
    for(var i=0;i<8;i++){
        let f=f32(i)/7.0;
        let r=0.271+0.083*f;
        let tint=0.51+0.49*cos(vec3f(0,2.094,4.189)+1.098+4.81*f);
        var previous=vec3f(r,0.236,-0.144);
        var edge=0.0;
        for(var j=1;j<=30;j++){
            let u=f32(j)/30.0;
            let q=fxPolar(u*3.14159)*r;
            let next=vec3f(q.x,0.236+q.y,-0.144+0.071*sin(u*5.93));
            let span=fxTrail(o,d,previous,next);
            let a=(f32(j-1)+span.y)/30.0;
            let fade=smoothstep(0.0,0.154,a)*(1.0-smoothstep(0.841,1.0,a));
            let draw=1.0-smoothstep(1.23*shower-0.17,1.23*shower,a);
            if span.z<last {edge=max(edge,fxGlow(span.x,0.006)*fade*draw);}
            previous=next;
        }
        col+=tint*edge*shower*0.58;
    }
    for(var j=0;j<45;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,7.31));
        let age=fract(time*0.64+seed);
        let dir=fxPolar(k*2.4+age);
        let pos=vec3f(-0.105,0.235+age*0.289,0.019)+vec3f(dir.x,0,dir.y)*(0.113+age*0.128);
        let delta=pos-o;
        if dot(delta,d)<last {col+=gold*fxStar(delta,d,0.0021+0.0037*seed)*shower*sin(3.14159*age);}
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(rainGold(ro,normalize(rd+footprint),time) + rainGold(ro,normalize(rd-footprint),time));
}
