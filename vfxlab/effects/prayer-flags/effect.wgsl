const sun=vec3f(1.0,0.62,0.15);
const scarlet=vec3f(0.83,0.044,0.022);

fn lineAt(u:f32,f:f32,t:f32)->vec3f {
    let sag=4.0*u*(1.0-u);
    return vec3f(-0.314+0.628*u,0.573-0.146*f-0.073*sag,sag*0.057*(f-1.0)+0.036*sag*sin(1.9*t+f));
}
fn prayer(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let spin=fxRotate(0.38*cos(t*0.93));
    let a=spin*ro.xz;
    let b=spin*rd.xz;
    let o=vec3f(a.x,ro.y,a.y);
    let d=vec3f(b.x,rd.y,b.y);
    var col=fxFloor(ro,rd,scarlet*0.11,0.337);
    var depth=7.0;
    for(var j=0;j<2;j++){
        let x=select(0.314,-0.314,j==0);
        let base=vec3f(x,0,0);
        let peak=base+vec3f(0,0.61,0);
        let line=fxTrail(o,d,base,peak);
        let shaft=select(0.011,0.021,line.y<0.097);
        if line.x<shaft {
            depth=line.z;
            col=scarlet*(0.73-0.47*line.x/shaft);
            if abs(line.y-0.09)<0.016 || abs(line.y-0.932)<0.021 {col=sun;}
        }
        let bead=fxBall(o-peak,d,0.029);
        if bead.y>bead.x && bead.x<depth {
            depth=bead.x;
            col=fxBrass(normalize(o+d*depth-peak),d,sun);
        }
        if dot(peak-o,d)<depth+0.032 {col+=sun*fxStar(peak-o,d,0.0028);}
    }
    for(var j=0;j<3;j++){
        let row=f32(j);
        let pulse=fract(0.39*t+row*0.263);
        for(var i=0;i<9;i++){
            let f=f32(i);
            let u=(f+0.5)/9.0;
            let a=lineAt(f/9.0,row,t);
            let b=lineAt((f+1.0)/9.0,row,t);
            let origin=0.5*(a+b);
            let cord=fxTrail(o,d,a,b);
            if cord.z<depth && cord.x<0.0017 {col=sun;depth=cord.z;}
            let axis=normalize(b-a);
            let glow=exp(-21.0*abs(pulse-u));
            let shade=(i+j*2)%5;
            var hue=scarlet;
            if shade==1 {hue=vec3f(0.063,0.31,0.95);}
            if shade==2 {hue=vec3f(0.91,0.81,0.58);}
            if shade==3 {hue=vec3f(0.035,0.68,0.34);}
            if shade==4 {hue=sun;}
            var last=origin;
            for(var m=0;m<5;m++){
                let angle=0.28+0.56*sin(4.1*t-f*0.76-row+0.85*f32(m));
                let down=normalize(vec3f(0,-cos(angle),sin(angle)));
                let n=normalize(cross(axis,down));
                let k=fxPlane(o-last,d,n,0.0);
                if k>0 && k<depth {
                    let p=o+d*k-last;
                    let side=dot(axis,down);
                    let uv=vec2f(dot(p,axis)-side*dot(p,down),dot(p,down)-side*dot(p,axis))/(1.0-side*side);
                    if uv.y>=0.0 && uv.y<0.021 && abs(uv.x)<0.031 {
                        depth=k;
                        let y=0.021*f32(m)+uv.y;
                        let x=abs(uv.x);
                        let v=fxFold(vec2f(uv.x,y-0.046),6.0);
                        let mark=abs(abs(v.x-0.013)*0.53+abs(v.y)-0.005);
                        let hem=abs(abs(y-0.052)-0.043);
                        col=hue*(0.63+0.26*n.y+0.23*glow);
                        if mark<0.0016 || hem<0.0016 || abs(x-0.025)<0.0014 {col=sun*(0.61+glow);}
                        col+=sun*glow*0.29;
                    }
                }
                last+=down*0.021;
            }
        }
        let light=lineAt(pulse,row,t);
        if dot(light-o,d)<depth+0.008 {col+=sun*fxStar(light-o,d,0.0059);}
    }
    for(var j=0;j<43;j++){
        let f=f32(j);
        let u=fract(t*0.46+f*0.618);
        let p=vec3f(0.701*u-0.351,0.073+0.497*fract(f*0.36),0.168*sin(f*2.13+u*3.1));
        if dot(p-o,d)<depth {col+=sun*fxGlow(fxRay(p-o,d),0.0023)*sin(3.14159*u);}
    }
    return col;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let v=(dpdx(rd)-dpdy(rd))*0.25;
    return 0.5*(prayer(ro,normalize(rd+v),time)+prayer(ro,normalize(rd-v),time));
}
