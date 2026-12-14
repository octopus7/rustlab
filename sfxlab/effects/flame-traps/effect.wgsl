fn sectorAge(index:f32,time:f32)->f32{
    return fract(time*0.54-0.2*index);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let red=vec3f(1.0,0.082,0.013);
    let gold=vec3f(1.0,0.584,0.081);
    let fire=vec3f(1.0,0.79,0.396);
    var col=fxFloor(ro,rd,red*0.139,0.331);
    let floorT=fxPlane(ro,rd,vec3f(0,1,0),0);
    if floorT>0.0 {
        let q=(ro+floorT*rd).xz;
        let k=fxFold(q,5.0);
        let v=vec2f(k.x-0.238,k.y);
        let r=length(v);
        let age=sectorAge(k.z,time);
        let warn=smoothstep(0.0,0.16,age)*(1.0-smoothstep(0.32,0.81,age));
        let alarm=smoothstep(0.036,0.17,age)*(1.0-smoothstep(0.17,0.19,age));
        let seal=fxFold(fxRotate(time*0.63)*v,6.0);
        let symbol=abs(abs(seal.x-0.063)+1.19*abs(seal.y)-0.039);
        let ring=fxGlow(abs(r-0.118)-0.007,0.0028)+fxGlow(symbol,0.0019);
        let soot=noise3(vec3f(v*68.0,3.82));
        let cracked=fxGlow(fbm3(vec3f(v*27.7,1.2))-0.49,0.023);
        let source=red*(0.24+0.52*soot+0.44*cracked)*exp(-r*r*69.0)*(1.0-smoothstep(0.084,0.138,r));
        col+=red*ring*0.39+warn*(source+ring*gold)+alarm*fire*ring;
        col+=gold*fxGlow(length(q)-0.376,0.0014)*0.56;
    }
    let domain=boxRange(ro,rd,vec3f(-0.409,0,-0.409),vec3f(0.409,0.756,0.409));
    let len=domain.y-domain.x;
    var depth=9.0;
    if len>0.0 {
        let count=ceil(len/0.0054);
        let ds=len/count;
        var light=vec3f(0);
        var trans=1.0;
        for(var j=0;j<i32(count);j++){
            let t=domain.x+(f32(j)+0.5)*ds;
            let p=ro+t*rd;
            let k=fxFold(p.xz,5.0);
            let age=sectorAge(k.z,time);
            let rise=smoothstep(0.149,0.292,age);
            let vanish=smoothstep(0.371,0.693,age);
            let strength=rise*(1.0-vanish);
            if strength<0.002 {continue;}
            let h=p.y;
            let q=vec2f(k.x-0.238,k.y)+0.036*h*fxPolar(14.2*h-8.5*time+k.z);
            let flow=vec3f(q*26.4+vec2f(k.z),h*7.7-time*9.1);
            let noise=fbm3(flow)-0.5;
            let fine=noise3(flow*3.1+2.7*noise)-0.5;
            let r=length(q);
            let u=h/max(0.04,0.664*strength);
            let w=(0.123-0.095*u)*strength;
            let pulse=w-r+0.101*noise+0.048*fine;
            let burn=smoothstep(-0.009,0.061,pulse)*(1.0-smoothstep(0.58,1.11,u));
            let density=burn*(1.0-smoothstep(0.095,0.132,r));
            let a=1.0-exp(-ds*density*28.0);
            let tint=mix(red*1.37,fire*1.47,burn*burn);
            light+=trans*a*tint;
            trans*=1.0-a;
            if trans<0.52 {depth=min(depth,t);}
        }
        col=col*trans+light;
    }
    for(var j=0;j<139;j++){
        let f=f32(j);
        let index=f32(j%5);
        let age=sectorAge(index,time)-0.136;
        if age<0.0 || age>0.53 {continue;}
        let u=age/0.53;
        let seed=hash21(vec2f(f,8.01));
        let y=4.0*u*(1.0-u)*(0.112+0.521*seed);
        let v=fxPolar(index*fxTau/5.0)*0.238+fxPolar(2.39*f)*(0.031+0.131*u);
        let p=vec3f(v.x,y,v.y);
        let dash=fxTrail(ro,rd,p,p-vec3f(0,0.053*(1.0-2.0*u),0));
        if dash.z<depth && dash.x<0.046 {
            col+=gold*fxGlow(dash.x,0.0031)*(1.0-0.71*dash.y)*sin(u*3.14);
        }
    }
    return col;
}
