const sprout=vec3f(0.15,1.0,0.47);
const sap=vec3f(0.06,0.66,1.0);
const amber=vec3f(1.0,0.68,0.13);

struct Talent {
    color:vec3f,
    depth:f32,
}

fn glyph(state:ptr<function,Talent>,o:vec3f,d:vec3f,center:vec3f,size:f32,tint:vec3f,energy:f32){
    let v=center-o;
    let z=dot(v,d);
    if z>(*state).depth+size || fxRay(v,d)>size*3.8 {return;}
    let interval=fxBall(-v,d,size);
    let strength=energy*(1.0-exp(-energy*2.0))*(1.0-smoothstep(1.7,3.8,fxRay(v,d)/size));
    if interval.y>interval.x && interval.x<(*state).depth {
        let n=normalize(d*interval.x-v);
        let rim=1.0-clamp(-dot(n,d),0.0,1.0);
        let q=normalize(refract(d,n,0.68));
        let gleam=pow(max(0.0,dot(q,normalize(vec3f(0.35,-0.55,-0.78)))),31.0);
        let stone=mix(vec3f(0.12,0.11,0.24),tint,energy);
        var col=fxBrass(n,d,stone)*0.87+stone*(0.16+rim*0.34);
        col+=vec3f(0.64,0.87,1.0)*gleam*0.6;
        col+=amber*fxGlow(n.y,0.073)*0.67;
        col+=tint*strength*0.22;
        (*state).color=col;
        (*state).depth=interval.x;
    }
    if z<(*state).depth+size*1.04 {
        (*state).color+=tint*strength*0.43*fxGlow(fxRay(v,d),size*0.76);
    }
}

fn conduit(state:ptr<function,Talent>,o:vec3f,d:vec3f,a:vec3f,b:vec3f,bow:vec3f,width:f32,tint:vec3f,charge:f32){
    let prog=clamp(charge,0.0,1.0);
    let middle=mix(a,b,0.5)+bow;
    var old=a;
    var best=vec3f(3,0,0);
    for(var i=1;i<=7;i++){
        let f=f32(i)/7.0;
        let joint=mix(mix(a,middle,f),mix(middle,b,f),f);
        let line=fxTrail(o,d,old,joint);
        if line.x<best.x {best=vec3f(line.x,(f32(i-1)+line.y)/7.0,line.z);}
        old=joint;
    }
    if best.z>(*state).depth || best.x>0.053 {return;}
    let u=best.y;
    let on=1.0-smoothstep(prog-0.026,prog+0.026,u);
    let w=width*(1.1-0.31*u);
    let edge=abs(best.x-w);
    if best.x<w {
        let brass=vec3f(0.46,0.27,0.13);
        (*state).color=mix(brass,tint,0.86*on)*(0.53+0.67*best.x/w);
        (*state).depth=best.z;
    }
    let pulse=exp(-56.0*abs(u-charge))*(1.0-smoothstep(0.029,0.053,best.x));
    (*state).color+=amber*(0.28+0.34*on)*fxGlow(edge,w*0.17);
    (*state).color+=tint*on*fxGlow(best.x,w*0.37)*0.67;
    (*state).color+=tint*pulse*fxGlow(best.x,w*1.8);
}

fn talent(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let turn=fxRotate(0.37*time-0.48);
    let u=turn*ro.xz;
    let v=turn*rd.xz;
    let o=vec3f(u.x,ro.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    let phase=fract(0.197*time);
    let grow=smoothstep(0.015,0.441,phase)*(1.0-smoothstep(0.694,0.982,phase));
    let crown=smoothstep(0.68,1.0,grow);
    var state=Talent(fxFloor(ro,rd,sap*0.19+sprout*0.15*crown,0.32),9.0);
    let floorT=fxPlane(o,d,vec3f(0,1,0),0.009);
    if floorT>0 {
        let q=(o+d*floorT).xz;
        let r=length(q);
        let buds=fxFold(q,10.0);
        let inset=abs(buds.x-0.174)*0.69+abs(buds.y)-0.027;
        state.color+=sap*(fxGlow(r-0.235,0.0026)+fxGlow(r-0.111,0.002))*0.79;
        state.color+=amber*fxGlow(inset,0.0021)*(0.37+0.49*grow);
        if inset<0.0 {state.color+=sap*0.29*grow;}
        state.depth=floorT;
    }
    let base=vec3f(0,0.081,0);
    let hub=vec3f(0.017,0.244,-0.011);
    let stem=vec3f(-0.014,0.415,0.026);
    let tip=vec3f(0.011,0.596+0.023*sin(time*2.54),0.0);
    for(var j=0;j<5;j++){
        let k=f32(j);
        let xz=fxPolar(1.25664*k+0.096);
        let anchor=vec3f(xz.x*0.171,0.018,xz.y*0.171);
        let bow=vec3f(xz.x*0.022,0.027,xz.y*0.022);
        conduit(&state,o,d,anchor,base,bow,0.0063,sap,grow*6.0);
    }
    conduit(&state,o,d,base,hub,vec3f(0.071,0,0.029),0.014,sap,(grow-0.081)*4.0);
    conduit(&state,o,d,hub,stem,vec3f(-0.06,0.0,-0.031),0.011,sprout,(grow-0.34)*4.0);
    conduit(&state,o,d,stem,tip,vec3f(0.042,0.0,0.015),0.0087,amber,(grow-0.61)*3.1);
    for(var i=0;i<6;i++){
        let k=f32(i);
        let upper=i%2==0;
        let home=select(hub,stem,upper);
        let angle=1.047198*k+0.12;
        let xz=fxPolar(angle+0.21);
        let jitter=0.021*sin(time*1.72+k*3.72);
        let node=vec3f(0.169*xz.x,home.y+0.066+jitter,0.169*xz.y);
        let power=grow-select(0.28,0.49,upper);
        let tint=mix(sap,sprout,select(0.33,0.91,upper));
        conduit(&state,o,d,home,node,vec3f(0,-0.049,0),0.008,tint,power*4.0);
        for(var j=0;j<2;j++){
            let side=f32(j)*2.0-1.0;
            let dir=fxPolar(angle+side*0.35);
            let extent=select(0.286,0.317,j==1);
            let bud=vec3f(extent*dir.x,node.y+0.059+side*0.046,extent*dir.y);
            let bow=vec3f(dir.x*0.034,-0.081,dir.y*0.034);
            let color=mix(tint,amber,0.16+0.31*f32(j));
            conduit(&state,o,d,node,bud,bow,0.0054,color,(power-0.23)*4.1);
            glyph(&state,o,d,bud,0.023+0.108*jitter,color,smoothstep(0.38,0.481,power));
        }
        glyph(&state,o,d,node,0.034,tint,smoothstep(0.163,0.276,power));
    }
    glyph(&state,o,d,base,0.054,sap,0.43+0.57*grow);
    glyph(&state,o,d,hub,0.047,sap,smoothstep(0.25,0.318,grow));
    glyph(&state,o,d,stem,0.044,sprout,smoothstep(0.534,0.602,grow));
    glyph(&state,o,d,tip,0.048,amber,crown);
    if dot(tip-o,d)<state.depth+0.061 {state.color+=amber*fxStar(tip-o,d,0.012)*crown*0.71;}
    for(var j=0;j<49;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,3.44));
        let age=fract(time*0.41+seed);
        let dir=fxPolar(k*2.39996+age*3.48);
        let q=dir*(0.069+0.284*seed);
        let delta=vec3f(q.x,0.09+0.58*age,q.y)-o;
        if dot(delta,d)<state.depth {
            state.color+=mix(sprout,amber,age)*fxStar(delta,d,0.0027)*sin(3.14159*age)*grow;
        }
    }
    return state.color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(talent(ro,normalize(rd+footprint),time) + talent(ro,normalize(rd-footprint),time));
}
