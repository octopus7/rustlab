fn branch(o:vec3f,d:vec3f,a:vec3f,b:vec3f,ra:f32,rb:f32,t:f32,end:f32)->vec4f {
    let m=fxTrail(o,d,a,b);
    let r=mix(ra,rb,m.y);
    if(m.x>r || m.z-r>end){return vec4f(0,0,0,200);}
    let depth=m.z-sqrt(max(0.0,r*r-m.x*m.x));
    let p=o+d*depth;
    let v=p-mix(a,b,m.y);
    let axis=normalize(b-a);
    let n=normalize(v-axis*dot(axis,v)+axis*0.031);
    let lit=0.474+0.493*max(0.0,dot(n,normalize(vec3f(-0.583,0.721,0.371))));
    let grain=fbm3(p*vec3f(7.731,2.147,7.71));
    let vein=exp(-37.0*abs(grain-0.631));
    let snow=smoothstep(0.371,0.711,n.y+0.317*grain);
    let frost=mix(vec3f(0.051,0.189,0.433),vec3f(0.299,0.747,0.811),lit)*lit;
    let pulse=pow(0.5+0.5*cos(4.17*p.y-4.931*t),6.0);
    let hue=mix(frost,vec3f(0.551,0.739,0.914),snow)+vec3f(0.431,0.719,1.0)*(0.63*vein+0.341*pulse);
    return vec4f(hue,depth);
}
fn trunk(h:f32)->vec3f {
    return vec3f(0.229*sin(h*1.591),h,0.149*sin(h*2.341));
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=ro*10.327;
    var col=fxFloor(o,rd,vec3f(0.163,0.276,0.457),3.116);
    var end=100.0;
    if(rd.y< -0.0001){
        let depth=-o.y/rd.y;
        end=min(end,depth);
        let q=o.xz+rd.xz*depth;
        let n=fbm(q*4.172);
        let r=length(q);
        col+=vec3f(0.447,0.717,0.871)*(0.731*n+0.113)*(1.0-smoothstep(1.67,3.783,r+0.731*n));
    }
    var stars=vec3f(0);
    for(var i=0;i<18;i++){
        let k=f32(i);
        let u=k/18.0;
        let a=k*2.399963;
        let radial=vec3f(cos(a),0,sin(a));
        let lateral=vec3f(-sin(a),0,cos(a));
        let start=trunk(5.731*u);
        let radius=0.086+0.391*(1.0-u)*(1.0-u);
        let wood=branch(o,rd,start,trunk(5.731*(u+1.0/18.0)),radius,radius*0.932,time,end);
        if(wood.w<end){end=wood.w;col=wood.xyz;}
        if(i<4){
            let root=branch(o,rd,vec3f(0,0.247,0),radial*1.614,0.37,0.076,time,end);
            if(root.w<end){end=root.w;col=root.xyz;}
            continue;
        }
        let sway=0.121*sin(time*1.231+k);
        let reach=(1.281+1.261*sin(3.613*u))*(0.871+0.31*hash21(vec2f(k,6.41)));
        let lift=0.781+0.537*hash21(vec2f(k,7.37));
        let mid=start+radial*reach*0.57+vec3f(0,lift*0.412,0);
        let tip=start+radial*reach+vec3f(0,lift,0)+lateral*sway;
        let fork=branch(o,rd,start,mid,0.24-0.117*u,0.121,time,end);
        if(fork.w<end){end=fork.w;col=fork.xyz;}
        let arm=branch(o,rd,mid,tip,0.127,0.057,time,end);
        if(arm.w<end){end=arm.w;col=arm.xyz;}
        for(var j=0;j<6;j++){
            let z=f32(j);
            let v=0.163*z;
            let side=select(-1.0,1.0,j%2==0);
            let root=mix(mid,tip,v);
            let lengthScale=0.489+0.634*hash21(vec2f(k,z));
            let p=root+((0.461+0.31*sin(z*8.73))*radial+vec3f(0,0.437+0.26*sin(9.71*k+z),0)+0.576*side*lateral)*lengthScale;
            let twig=branch(o,rd,root,p,0.077,0.036,time,end);
            if(twig.w<end){end=twig.w;col=twig.xyz;}
            let bud=p+vec3f(0,0.297+0.143*cos(k*1.731+z),0)+lateral*0.187*side+radial*sway;
            let shoot=branch(o,rd,p,bud,0.047,0.016,time,end);
            if(shoot.w<end){end=shoot.w;col=shoot.xyz;}
            let gap=fxRay(bud-o,rd);
            if(gap<0.741 && dot(bud-o,rd)<end+0.079){
                let pulse=0.47+0.441*sin(2.591*time-k*0.726+z);
                let tint=select(vec3f(0.481,0.757,1.0),vec3f(1.0,0.693,0.317),j%3==0);
                stars+=tint*pulse*fxStar(bud-o,rd,0.033);
            }
        }
    }
    for(var i=0;i<151;i++){
        let k=f32(i);
        let age=fract(time*0.231+0.618034*k);
        let xz=fxPolar(k*5.317+0.41*time)*(1.161+2.47*hash21(vec2f(k,43.7)));
        let delta=vec3f(xz.x,6.721*(1.0-age),xz.y)-o;
        let gap=fxRay(delta,rd);
        if(dot(delta,rd)<end && gap<0.613){stars+=vec3f(0.491,0.737,1.0)*fxGlow(gap,0.023)*sin(age*3.14159);}
    }
    return col+stars;
}
