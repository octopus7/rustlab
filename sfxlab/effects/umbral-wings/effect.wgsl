struct Quill {
    depth:f32,
    color:vec3f,
}

fn feather(ro:vec3f,rd:vec3f,root:vec3f,tip:vec3f,across:vec3f,width:f32,seed:f32,time:f32,h:Quill)->Quill{
    let span=length(tip-root);
    if span<0.0001 {return h;}
    let u=(tip-root)/span;
    let n=normalize(cross(across,u));
    let v=cross(u,n);
    let denom=dot(rd,n);
    if(abs(denom)<0.0001){return h;}
    let t=dot(root-ro,n)/denom;
    if(t<0.0||t>h.depth){return h;}
    let p=ro+rd*t-root;
    let s=dot(p,u)/span;
    if(s<0.0||s>=1.0){return h;}
    let x=dot(p,v)/width-0.38*sin(3.14159*s);
    let end=pow(max(0.0,sin(s*3.14159)),0.62)*(1.0-0.34*s);
    if(abs(x)>end){return h;}
    let offset=x/max(0.01,end);
    let barb=sin((s-abs(x)*0.066)*133.0+seed*9.2);
    let cuts=pow(max(0.0,barb),7.0)*smoothstep(0.59,0.92,abs(offset));
    if(cuts>0.47){return h;}
    let face=normalize(n+0.31*v*offset);
    let key=abs(dot(face,normalize(vec3f(-0.31,0.57,0.82))));
    let spec=pow(abs(dot(reflect(rd,face),normalize(vec3f(0.21,0.29,0.86)))),9.0);
    let shaft=exp(-24.0*abs(x))*(1.0-s);
    let edge=exp(-12.0*abs(abs(offset)-1.0));
    let hue=0.5+0.5*cos(3.71*seed+s*4.1-time*2.7);
    let iridescence=mix(vec3f(0.177,0.207,0.649),vec3f(0.58,0.104,0.74),hue);
    let opacity=0.21+0.44*key+0.083*barb+0.11*x;
    let dark=vec3f(0.018,0.011,0.061)+iridescence*(opacity+0.46*spec)*s;
    let mark=fxGlow(s-0.82+0.055*abs(x),0.011)*smoothstep(0.04,0.61,abs(offset));
    let pulse=0.56+0.44*sin(2.1*time-3.2*seed);
    let silk=vec3f(0.64,0.66,1.15)*shaft+iridescence*(0.54+0.44*hue)*edge
        +vec3f(0.18,0.58,0.95)*(0.5*mark+pulse*pow(s,7.0));
    return Quill(t,dark+silk);
}

fn pinions(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let flap=sin(time*2.89);
    let center=vec3f(0,0.256+0.032*flap,0);
    let pulse=0.5+0.5*sin(time*4.38);
    let purple=vec3f(0.63,0.18,1.15);
    var hit=Quill(7.0,fxFloor(ro,rd,vec3f(0.1,0.018,0.17),0.28));
    var aura=vec3f(0);
    for(var side=0;side<2;side++){
        let signX=select(-1.0,1.0,side==1);
        let tilt=0.07+0.44*sin(2.89*time+0.25);
        let wing=vec3f(signX*cos(tilt),0,sin(tilt));
        let up=vec3f(0,1,0);
        let front=vec3f(-signX*sin(tilt),0,cos(tilt));
        for(var i=0;i<32;i++){
            let layer=select(select(0.0,1.0,i>=15),2.0,i>=25);
            let u=select(select(f32(i)/14.0,f32(i-15)/9.0,i>=15),f32(i-25)/6.0,i>=25);
            let shorten=1.0-layer*0.23;
            let rise=(0.373-0.512*u+0.046*flap)*shorten;
            let reach=(0.39-0.14*u*u+0.040*sin(4.2*u))*shorten;
            let lift=0.075*sin(2.89*time-1.6*u);
            let start=center+wing*(0.061+0.126*(1.0-u))*shorten
                +up*(0.139-0.164*u+0.021*flap)*shorten
                +front*(0.012+layer*0.026);
            let end=center+wing*reach+up*rise
                +front*(0.068*cos(3.95*u)+lift+0.048*layer);
            if layer==0.0 {
                let ray=fxRay(end-ro,rd);
                aura+=vec3f(0.15,0.22,0.71)*(0.1*exp(-501.0*ray*ray)+0.26*fxGlow(ray,0.0028));
            }
            let axis=up+front*(0.53*sin(6.2*u+1.1*layer)+0.17);
            hit=feather(ro,rd,start,end,axis,0.046-0.005*layer,f32(i),time,hit);
        }
        for(var i=0;i<6;i++){
            let u=f32(i)*0.2;
            let end=center+wing*(0.156+0.103*u)+up*(0.129-0.18*u)+front*0.14;
            hit=feather(ro,rd,center+front*0.067,end,up+front*(0.84*u),0.042,u,time,hit);
        }
    }
    // Broken quills tumble clear of the pinions.
    for(var i=0;i<10;i++){
        let id=f32(i);
        let age=fract(0.29*time+0.382*id);
        let spin=age*6.9+2.15*id;
        let x=select(-1.0,1.0,i%2==0)*(0.18+0.17*hash21(vec2f(id,3.5))+0.061*cos(spin));
        let pos=vec3f(x,0.407-0.404*age,0.21*cos(id)+0.084*age);
        let dir=vec3f(cos(spin),sin(spin),0.54*sin(1.2*spin));
        let fade=sin(3.14159*age);
        hit=feather(ro,rd,pos,pos+dir*0.091*fade,vec3f(-dir.y,dir.x,0.83),0.016*fade,id,time,hit);
    }
    let c=center+vec3f(0,0,0.127);
    let delta=c-ro;
    let t=dot(delta,rd);
    let p=t*rd-delta;
    let dist=length(p);
    var col=hit.color;
    let radius=0.067+0.005*pulse;
    if(dist<radius && t-sqrt(max(0.0,radius*radius-dist*dist))<hit.depth){
        let n=(p-rd*sqrt(radius*radius-dist*dist))/radius;
        let rim=pow(clamp(1.0+dot(rd,n),0.0,1.0),0.87);
        let wisp=fbm3(n*3.1-vec3f(0,time*1.8,0));
        let spec=pow(max(dot(reflect(rd,n),normalize(vec3f(-0.7,0.7,0.35))),0),16);
        hit.depth=t-sqrt(radius*radius-dist*dist);
        let facet=fxFold(n.xy,6.0);
        let band=fxGlow(facet.x+abs(facet.y)*0.67-0.72,0.023);
        let star=fxGlow(length(n.xy*vec2f(1.95,0.97)),0.23);
        col=purple*(0.15+1.15*wisp*wisp+rim)+vec3f(1.13,0.78,1.14)*spec;
        col+=vec3f(1.4,0.71,0.21)*(0.87*band+star*(0.87+0.52*pulse));
    }
    col+=aura+purple*(0.16+pulse*0.12)*exp(-64.0*dist*dist);
    for(var j=0;j<49;j++){
        let id=f32(j);
        let u=fract(time*0.27+hash21(vec2f(4,id)));
        let x=0.147+0.24*hash21(vec2f(id,0.29))+0.054*cos(u*6.7+id);
        let spark=vec3f(x*select(-1.0,1.0,j%2==0),0.43-0.48*u,0.08*sin(id)+0.14*u);
        let v=spark-ro;
        let d=v-rd*dot(v,rd);
        if(dot(v,rd)<hit.depth){
            let q=d*vec3f(1.0,0.53,1.0);
            let size=dot(q,q);
            col+=vec3f(0.78,0.54,1.23)*sin(3.14159*u)*(exp(-size*115000.0)+0.22*exp(-size*5300.0));
        }
    }
    // Slim filigree loops gather the two wings into the same clasp.
    for(var i=0;i<2;i++){
        let n=normalize(vec3f(0.27*cos(time),select(-0.35,0.35,i==0),1.0));
        let z=fxPlane(ro-c,rd,n,0.0);
        if z>0.0 && z<hit.depth {
            let point=ro-c+rd*z;
            let ring=length(point)-0.079;
            let gem=fxFold(fxRotate(time*select(-0.65,0.65,i==0))*point.xy,8.0);
            let tick=abs(gem.y)+abs(ring)*0.61-0.0034;
            col+=vec3f(1.05,0.49,0.16)*(fxGlow(max(tick,0.0),0.0016)+0.62*fxGlow(ring,0.00125));
        }
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    // Two samples preserve the cutouts between barbs as the feathers turn.
    let offset=0.24*(dpdx(rd)+dpdy(rd));
    return 0.5*(pinions(ro,normalize(rd+offset),time)+pinions(ro,normalize(rd-offset),time));
}
