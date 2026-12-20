// A (2,3) closed curve with a three-lobed orbit. The bright head of each
// ribbon runs in the opposite direction to its partner. For every point on
// the ray we retain the frontmost band so the over-under pattern is real.
fn stitch(a: f32, twist: f32, time: f32) -> vec3f {
    let r = 0.233 + 0.093*cos(3.0*a+time*0.87);
    let q = fxPolar(2.0*a+0.23*time)*r;
    let height = 0.116*sin(3.0*a+time*0.87);
    let wave=fxPolar(twist+5.0*a-2.5*time)*0.021;
    let fold=fxRotate(0.84+0.18*sin(time*0.71))*vec2f(q.y+wave.x,height+wave.y);
    return vec3f(q.x+wave.x,fold.x,fold.y);
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let eye=ro-fxCenter;
    let ex=fxRotate(-time*0.44);
    let u=ex*eye.xz;
    let v=ex*rd.xz;
    let o=vec3f(u.x,eye.y,u.y);
    let d=vec3f(v.x,rd.y,v.y);
    var col=fxFloor(ro,rd,vec3f(0.12,0.045,0.15),0.33);
    var front=20.0;
    let orb=fxBall(o,d,0.084+0.006*sin(3.0*time));
    if orb.x<orb.y {
        front=orb.x;
        let n=normalize(o+d*front);
        let light=max(0.0,dot(n,normalize(vec3f(-0.44,0.51,0.74))));
        let marble=fbm3(n*3.0+vec3f(0.0,time*0.48,0.0));
        let seams=fxGlow(abs(marble-0.51),0.019);
        col=mix(vec3f(0.12,0.22,0.41),vec3f(0.97,0.83,0.88),light);
        col+=vec3f(0.53,1.0,0.94)*pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
        col+=vec3f(1.0,0.56,0.1)*seams*0.61;
    }
    var haze=vec3f(0);
    var nearest=1.2;
    var axisDepth=20.0;
    var strand=-1;
    let solid = front;
    var shade=col;
    for(var j=0;j<2;j++){
        let twist=3.141593*f32(j);
        var a=stitch(0.0,twist,time);
        let ink=select(vec3f(0.78,0.047,0.23),vec3f(0.03,0.44,0.92),j==1);
        let highlight=select(vec3f(1.0,0.74,0.34),vec3f(0.31,1.0,0.93),j==1);
        for(var i=1;i<=116;i++){
            let t=fxTau*f32(i)/116.0;
            let b=stitch(t,twist,time);
            let s=fxTrail(o,d,a,b);
            a=b;
            if s.x>0.10 || s.z>solid+0.01 {continue;}
            let angle=t+(s.y-1.0)*fxTau/116.0;
            let wave=angle*3.0+select(-time*3.8,time*3.8,j==1);
            let intensity=pow(0.5+0.5*cos(wave),5.0);
            let width=0.0036+0.0115*pow(abs(cos(angle*4.0+time*2.0)),1.33);
            let dist=s.x/width;
            let depth=s.z - sqrt(max(0.0,width*width-s.x*s.x));
            haze+=ink*(0.059+0.119*intensity)*exp(-s.x*49.0);
            // Group adjacent segments by depth so rounded segment caps never
            // cut a notch in the middle of a strand that curves towards us.
            let same = strand==j && abs(s.z-axisDepth)<0.081;
            if dist<1.14 && depth<solid && ((same && dist<nearest) || (!same && depth<front && (dist<0.94 || dist<nearest))) {
                axisDepth=s.z;
                strand=j;
                nearest=dist;
                front=depth;
                shade=mix(ink,highlight,0.49*intensity+0.47*pow(max(0.0,1.0-dist),2.0));
                shade+=highlight*pow(max(0.0,1.0-abs(dist-0.66)*3.4),2.0)*0.39;
                shade+=vec3f(0.45,0.54,0.66)*pow(max(0.0,1.0-dist),3.0)*intensity;
            }
        }
    }
    col=mix(shade,col,smoothstep(0.80,1.11,nearest));
    for(var i=0;i<22;i++){
        let f=f32(i);
        let s=stitch(time*0.69+f*2.47,f,time);
        let pos=s*(1.05+0.21*hash21(vec2f(f,0)));
        if dot(pos-o,d)<front {col+=vec3f(1.0,0.73,0.42)*fxStar(pos-o,d,0.0028);}
    }
    return col+min(haze,vec3f(0.91));
}
