const gilt=vec3f(1.0,0.57,0.14);
const jade=vec3f(0.09,0.84,0.57);
const silk=vec3f(0.95,0.044,0.023);

fn stringPoint(a:f32,t:f32)->vec3f {
    let wide=0.237+0.014*cos(t*2.6);
    let twist=0.063*sin(3.0*a+1.8*t);
    let sway=0.023*sin(2.1*t);
    let v=vec2f(sin(a)*(wide-0.036*cos(a))-sway*cos(a),twist);
    let h=0.399-0.222*cos(a)+0.014*cos(2.1*t);
    return vec3f(v.x,h,v.y);
}

fn pendant(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let rot=fxRotate(0.85*sin(t*0.83));
    let x=rot*ro.xz;
    let y=rot*rd.xz;
    let o=vec3f(x.x,ro.y,x.y);
    let d=vec3f(y.x,rd.y,y.y);
    var depth=5.0;
    var radiance=vec3f(0);
    var col=fxFloor(ro,rd,vec3f(0.039,0.10,0.05),0.24);
    let pulse=0.5+0.5*cos(2.35*t);
    let start=stringPoint(0.0,t);
    var a=start;
    for(var i=0;i<32;i++){
        let angle=f32(i)*fxTau/32.0;
        let b=stringPoint(angle+fxTau/32.0,t);
        let hot=pow(0.5+0.5*cos(angle-t*2.35),11.0);
        let r=select(select(0.0187,0.0235,i%4==0),0.032,i==0);
        let h=fxBall(o-a,d,r);
        if h.y>h.x && h.x<depth {
            depth=h.x;
            let n=normalize(o+d*depth-a);
            let up=normalize(b-stringPoint(angle-fxTau/32.0,t));
            let lat=dot(n,up);
            let rim=pow(1.0-abs(dot(n,d)),2.0);
            let refraction=fxBrass(n,d,jade);
            let cloud=fbm3(n*3.7+vec3f(f32(i)*11.0));
            let stripe=abs(abs(lat)-0.63);
            col=jade*(0.26+0.47*cloud+0.49*rim+0.31*hot)+refraction*0.67;
            if i%4==0 {
                col=fxBrass(n,d,gilt)+gilt*0.052;
                let rose=fxFold(vec2f(dot(n,up),dot(n,cross(up,vec3f(0,0,1)))),6.0);
                let star=abs(rose.x-0.53)+abs(rose.y)*1.47;
                if star<0.26 || stripe<0.08 {col=jade*(0.4+hot)+refraction*0.49;}
            }else if stripe<0.068 {col=fxBrass(n,d,gilt);}
            col+=hot*vec3f(0.42,0.27,0.15);
        }
        let cord=fxTrail(o,d,a,b);
        if cord.z<depth && cord.x<0.0033 {
            col=silk*(0.45+0.6*sin(cord.y*18.0))+gilt*hot;
            depth=cord.z;
        }
        if dot(a-o,d)<depth+0.039 {
            radiance+=0.51*hot*jade*fxGlow(fxRay(a-o,d),0.014);
            radiance+=gilt*(hot+select(0.03,0.27,i%4==0))*fxStar(a-o+vec3f(-0.006,r*0.57,0.013),d,0.0024);
        }
        a=b;
    }
    let core=vec3f(0.0,0.397+0.014*cos(2.1*t),0.0);
    let head=stringPoint(t*2.35,t);
    let left=normalize(cross(vec3f(0,0,1),head-core));
    var last=head;
    for(var j=1;j<=30;j++){
        let u=f32(j)/30.0;
        let v=fxPolar(u*8.0-t*4.0);
        let p=mix(head,core,u)+sin(u*3.14159)*0.048*(v.x*left+vec3f(0,0,v.y));
        let line=fxTrail(o,d,last,p);
        if line.z<depth {
            radiance+=mix(jade,gilt,u)*fxGlow(line.x,0.0016)*(0.12+0.28*u);
        }
        last=p;
    }
    if dot(core-o,d)<depth {
        radiance+=gilt*fxStar(core-o,d,0.0037+0.003*pulse);
        let v=vec3f(0,0,1);
        let k=fxPlane(o-core,d,v,0.0);
        if k>0.0 {
            let p=(o+d*k-core).xy;
            let petal=fxFold(fxRotate(-0.66*t)*p,6.0);
            let mark=abs(abs(petal.x-0.048)*0.44+abs(petal.y)-0.013);
            radiance+=gilt*fxGlow(mark,0.0014)*0.48;
        }
    }
    let knot=start-vec3f(0,0.051,0);
    let cap=fxTrail(o,d,start,knot);
    if cap.z<depth && cap.x<0.011 {
        col=gilt*(0.42+0.47*cos(cap.y*31.0)+0.4*pulse);
        depth=cap.z;
    }
    for(var j=0;j<19;j++){
        let f=f32(j);
        let v=fxPolar(f*2.395);
        let off=vec3f(v.x,0,v.y);
        var b=knot+0.007*off;
        for(var k=1;k<=5;k++){
            let u=f32(k)/5.0;
            let sway=vec3f(sin(2.1*t-1.6*u),0,cos(2.6*t-u));
            let c=knot-vec3f(0,u*(0.086+0.011*v.x),0)+off*(0.006+0.018*u)+0.034*sway*u*u;
            let l=fxTrail(o,d,b,c);
            if l.z<depth && l.x<0.0022 {
                depth=l.z;
                col=select(silk,gilt,j%5==0)*(0.54+0.44*v.x+0.3*pulse);
            }
            b=c;
        }
        radiance+=gilt*fxGlow(fxRay(b-o,d),0.002)*pow(pulse,6.0);
    }
    for(var i=0;i<32;i++){
        let f=f32(i);
        let u=fract(0.28*t+0.618034*f);
        let p=stringPoint(f*2.31+t*1.1,t)+u*vec3f(0.11*cos(f),0.14,0.17*sin(f));
        if dot(p-o,d)<depth {radiance+=mix(jade,gilt,u)*fxGlow(fxRay(p-o,d),0.002)*sin(u*3.1416);}
    }
    return col+radiance;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let dx=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(pendant(ro,normalize(rd+dx),time)+pendant(ro,normalize(rd-dx),time));
}
