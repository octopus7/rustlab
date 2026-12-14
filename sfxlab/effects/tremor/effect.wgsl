// Every broken tile is a convex wedge. Clipping the camera ray against
// the six planes of each piece avoids holes even between lifted courses.
struct Block {
    t:f32,
    n:vec3f,
    uv:vec3f,
    seed:f32,
}

fn course(ro:vec3f,rd:vec3f,time:f32,limit:f32)->Block {
    var result=Block(limit,vec3f(0,1,0),vec3f(0),0.0);
    for(var i=0;i<36;i++) {
        let k=select(select(0.0,1.0,i>=6),2.0,i>=18);
        let count=6.0+6.0*k;
        let width=6.2831853/count;
        let angle=f32(i)*width-0.27*k;
        let radial=vec3f(sin(angle),0,cos(angle));
        let turn=mat3x3f(radial,vec3f(0,1,0),vec3f(cos(angle),0,-sin(angle)));
        let radius=0.099+0.126*k;
        let seed=hash21(vec2f(f32(i),k+6.5));
        let swing=sin(time*2.89-k*0.934+seed*1.38);
        let force=smoothstep(-0.93,0.91,swing);
        let level=0.066+0.024*seed+(0.14+0.113*seed)*force;
        let center=radial*radius+vec3f(0,level,0);
        let near=center-ro;
        if(length(near-rd*dot(near,rd))>0.155){continue;}
        let a=(ro-center)*turn;
        let d=rd*turn;
        let slope=tan(width*0.5);
        let side=radius*slope-0.006;
        let down=vec3f(0.52*swing,1,0.36*(0.5-seed));
        let planes=array<vec4f,6>(
            vec4f(1,0,0,0.055),vec4f(-1,0,0,0.055),
            vec4f(-slope,0,1,side),vec4f(-slope,0,-1,side),
            vec4f(down,0.045),vec4f(-0.29,-1.0,0,0.056+0.04*seed));
        var enter=0.0;
        var exit=result.t;
        var n=vec3f(0);
        for(var j=0;j<6;j++){
            let plane=planes[j];
            let v=dot(plane.xyz,d);
            let t=(plane.w-dot(plane.xyz,a))/select(v,0.00001,abs(v)<0.00001);
            if(v<0.0 && t>enter){enter=t;n=plane.xyz;}
            if(v>=0.0){exit=min(exit,t);}
        }
        if(enter>=exit){continue;}
        let p=a+d*enter;
        let edge=max(abs(p.x)-0.055,abs(p.z)-p.x*slope-side);
        let top=dot(p,down)-0.045;
        result=Block(enter,normalize(turn*n),vec3f(p.x,edge,top),seed);
    }
    return result;
}

fn effect(origin:vec3f,rd:vec3f,clock:f32)->vec3f {
    let time=clock+0.73;
    let ro=(origin-vec3f(0,0.30,0))*1.05+vec3f(0,0.28,0);
    let pulse=fract(0.46*time+0.34);
    let tint=vec3f(0.48,1.26,0.49);
    let inner=vec3f(0.88,1.34,0.47);
    let tFloor=select(12.0,-ro.y/min(-0.0001,rd.y),rd.y<0.0);
    let point=ro+rd*tFloor;
    let r=length(point.xz);
    let ray=atan2(point.x,point.z);
    let shock=exp(-139.0*abs(r-0.57*pulse))*(1.0-pulse);
    let veins=abs(sin(ray*8.0+1.51*noise3(point*31.0)));
    var col=studio(rd)+tint*(0.39*exp(-11.0*r*r)+0.41*exp(-10.0*veins-6.0*r*r)+shock);
    let hit=course(ro,rd,time,tFloor);
    let depth=hit.t;
    if(depth<tFloor){
            let p=ro+depth*rd;
            let d=vec4f(hit.uv,hit.seed);
            let n=hit.n;
            let mat=fbm3(p*vec3f(54,121,54)-vec3f(0,d.z*63.0,0)+vec3f(d.w*9.3));
            let rough=noise3(p*241.0);
            let light=max(0.0,dot(n,normalize(vec3f(-0.59,0.74,0.21))));
            let green=smoothstep(0.46,0.72,mat+0.18*rough)*smoothstep(-0.038,-0.009,d.z);
            let slate=mix(vec3f(0.42,0.45,0.428),vec3f(0.31,0.52,0.119),green);
            let color=slate*(0.34+0.91*mat+0.24*rough)*(0.33+0.83*light+0.11*d.w);
            let heat=pow(max(0.0,-n.y),0.74)+exp(-80.0*abs(d.z+0.064));
            let lines=exp(-326.0*abs(d.z+0.026));
            let bright=exp(-24.0*length(p.xz));
            col=color+tint*(0.25*heat+0.53*lines+0.63*bright);
            col+=vec3f(0.14,0.15,0.106)*exp(415.0*(d.z+d.y));
    }
    // A rising stream of grit. The fast grains streak along their paths.
    for(var i=0;i<103;i++){
        let j=f32(i);
        let b=hash21(vec2f(j,24));
        let a=j*2.39996;
        let u=fract(time*(0.62+0.18*b)+hash21(vec2f(j,5.7)));
        let radial=vec2f(cos(a),sin(a));
        let len=(0.109+0.302*b)*u;
        let y=0.073+u*(1.0-u)*(1.54+0.917*b);
        let delta=vec3f(len*radial.x,y,len*radial.y)-ro;
        let z=dot(delta,rd);
        let part=delta-z*rd;
        if(z>=depth || dot(part,part)>0.002){continue;}
        let v=vec3f(radial.x*0.36,(1.0-2.0*u)*1.54,radial.y*0.36)*(0.011+0.012*b);
        let flow=v-rd*dot(v,rd);
        let d=part-flow*clamp(dot(part,flow)/max(0.0000001,dot(flow,flow)),0.0,1.0);
        let w=length(d);
        let size=0.0011+0.0033*hash21(vec2f(3,j));
        let shape=smoothstep(0.3,0.94,sin(3.14159*u));
        col+=(inner*exp(-w*w*3600.0)*0.086+vec3f(0.85,0.66,0.21)*(1.0-smoothstep(size*0.61,size,w)))*shape;
    }
    let span=boxRange(ro,rd,vec3f(-0.32,0,-0.32),vec3f(0.32,0.78,0.32));
    let stepSize=(min(span.y,depth)-span.x)/44.0;
    if(stepSize>0.0){
        for(var i=0;i<44;i++){
            let p=ro+rd*(span.x+stepSize*(f32(i)+0.5));
            let channel=length(p.xz);
            let breakup=fbm3(p*vec3f(18,7,18)-vec3f(0,time*3.2,0));
            let height=1.0-smoothstep(0.28,0.74,p.y);
            let power=height*exp(-180.0*channel*channel)+exp(-18.0*p.y-channel*channel*9.7);
            col+=inner*pow(breakup,2.2)*power*stepSize*18.0;
        }
    }
    return col;
}
