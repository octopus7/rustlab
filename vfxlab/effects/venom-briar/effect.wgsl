fn brambles(p: vec3f,t: f32) -> vec2f {
    let arc=fxFold(p.xz,9.0);
    let age=0.5+0.5*cos(t*2.63-5.29+0.49*sin(arc.z*7.9));
    let h=0.153+0.31*age+0.061*cos(arc.z*2.41);
    let u=clamp((p.y-0.028)/h,0.0,1.0);
    let bend=0.24+(0.059*sin(u*3.73)-0.117*u*u)*smoothstep(0.0,0.29,h);
    let q=vec2f(arc.x-bend,arc.y-0.053*u*(1.0-u));
    let facet=fxFold(q,5.0);
    let w=0.049*pow(1.0-u,0.87)+0.0038;
    let blade=max(facet.x-w,abs(p.y-0.028-h*0.5)-0.5*h);
    let stem=length(vec2f(length(p.xz)-0.238,p.y-0.037))-0.026;
    let root=length(vec3f(arc.x-0.24,(p.y-0.046)*1.36,arc.y))-0.071;
    let edge=length(vec2f(length(p.xz)-0.311,p.y-0.024))-0.008;
    let base=min(min(stem,root),edge);
    return select(vec2f(blade,u),vec2f(base,-1),base<blade);
}

fn snare(ro: vec3f,rd: vec3f,t: f32) -> vec3f {
    let jade=vec3f(0.031,0.948,0.49);
    let pea=vec3f(0.69,1.0,0.084);
    let ink=vec3f(0.15,0.079,0.29);
    var c=fxFloor(ro,rd,jade*0.164,0.41);
    let range=boxRange(ro,rd,vec3f(-0.381,-0.014,-0.381),vec3f(0.381,0.603,0.381));
    var depth=range.x;
    var cut=7.0;
    for(var i=0;i<161 && depth<range.y;i++){
        let p=ro+rd*depth;
        let h=brambles(p,t);
        if h.x<0.00042 {
            cut=depth;
            let e=vec2f(0.00079,-0.00079);
            let n=normalize(e.xyy*brambles(p+e.xyy,t).x+e.yyx*brambles(p+e.yyx,t).x
                            +e.yxy*brambles(p+e.yxy,t).x+e.xxx*brambles(p+e.xxx,t).x);
            let rim=pow(1.0-clamp(-dot(n,rd),0.0,1.0),2.08);
            let k=fbm3(p*26.2-vec3f(0,2.71*t,0));
            let veins=fxGlow(k-0.51,0.011);
            let tip=smoothstep(0.51,0.98,h.y);
            c=fxBrass(n,rd,ink)*0.71+ink*0.23+jade*(0.48*rim+0.47*veins);
            c+=mix(jade,pea,tip)*tip;
            if h.y<0.0 && length(p.xz)>0.305 {c+=jade*0.63;}
            break;
        }
        depth+=h.x*0.359;
    }
    let plane=fxPlane(ro,rd,vec3f(0,1,0),0.031);
    if plane>0.0 && plane<cut {
        let q=ro.xz+rd.xz*plane;
        let arc=fxFold(fxRotate(t*0.56)*q,3.0);
        let r=length(q);
        let g=fxGlow(r-0.167,0.0019)+fxGlow(r-0.147,0.0034);
        c+=jade*g*0.71+pea*fxGlow(arc.x-0.081,0.0024)*(1.0-smoothstep(0.121,0.152,r));
    }
    for(var j=0;j<63;j++){
        let f=f32(j);
        let seed=hash21(vec2f(f*12.21,1.43));
        let age=fract(t*(0.61+0.41*seed)+f*0.613);
        let side=fxPolar(f*4.83)*(0.025+0.133*seed);
        let p=vec3f(side.x,0.039+(0.277+0.224*seed)*(1.0-age*age),side.y);
        if dot(p-ro,rd)>cut {continue;}
        let h=fxTrail(ro,rd,p,p+vec3f(0,0.05*age,0));
        c+=mix(jade,pea,seed)*fxGlow(h.x,0.0024)*(1.0-h.y)*sin(3.14159*age);
        if j%5==0 {c+=pea*fxStar(p-ro,rd,0.0024)*sin(3.14159*age);}
    }
    return c;
}

fn effect(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let delta=(dpdx(rd)+dpdy(rd))*0.223;
    return 0.5*(snare(ro,normalize(rd+delta),time)+snare(ro,normalize(rd-delta),time));
}
