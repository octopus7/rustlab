// A thin, curling sheet joins the pool to the scalloped edge. The phase
// delay along each tooth makes alternate jets rise and break apart.
fn crown(p:vec3f,t:f32)->f32 {
    let r=length(p.xz);
    let a=atan2(p.z,p.x+0.00001);
    let f=0.5+0.5*cos(11.0*a+0.69*sin(3.0*a+1.227*t));
    let wave=0.5+0.5*sin(2.74*t);
    let bias=0.36*sin(4.0*a+2.74*t);
    let top=1.14+1.027*wave+bias+pow(f,3.41)*(1.191+0.317*sin(a*5.0-t));
    let y=p.y;
    let center=1.393+0.532*y+0.73*exp(-3.69*y)+0.231*(1.0-wave);
    let wrinkle=0.173*f+0.047*sin(21.0*a-1.317*y+1.78*t);
    let profile=abs(r-center-wrinkle)-0.063-0.271*exp(-2.341*y);
    let sheet=max(profile,y-top);
    let rim=length(vec2f(r-center-wrinkle,y-top))-0.129;
    return min(sheet*0.511,rim*0.251);
}
fn water(p:vec3f,n:vec3f,d:vec3f,t:f32)->vec3f {
    let r=reflect(d,n);
    let edge=pow(clamp(1.0+dot(n,d),0.0,1.0),1.893);
    let shine=pow(max(dot(r,normalize(vec3f(-0.79,0.581,0.413))),0.0),16.0);
    let sky=exp(-17.0*abs(r.y-0.183));
    let q=(p+0.47*refract(d,n,0.746))*vec3f(2.14,1.274,2.14)+vec3f(0,1.73*t,0);
    let n0=fbm3(q);
    let line=exp(-29.0*abs(n0-0.531));
    let tear=mix(vec3f(0.012,0.117,0.394),vec3f(0.019,0.684,0.791),clamp(0.37+0.371*r.y+0.271*n0,0.0,1.0));
    return tear+vec3f(0.671,0.949,1.0)*(edge+1.137*shine+0.69*sky+0.361*line);
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=ro*11.121;
    let wave=0.5+0.5*sin(2.74*time);
    var col=studio(rd);
    var end=100.0;
    if(rd.y< -0.0001){
        end=-o.y/rd.y;
        let p=o.xz+rd.xz*end;
        let r=length(p);
        let n=fbm(p*4.376+time*0.271);
        let pattern=pow(0.5+0.5*sin(13.12*r-6.917*time+2.391*n),4.0);
        col+=(vec3f(0.019,0.186,0.369)+vec3f(0.076,0.684,0.867)*(n*pattern+0.186*n))*(1.0-smoothstep(3.231,4.611,r));
    }
    let b=boxRange(o,rd,vec3f(-4.163,0.017,-4.163),vec3f(4.163,4.023,4.163));
    var s=b.x;
    for(var i=0;i<147 && s<min(b.y,end);i++){
        let p=o+rd*s;
        let h=crown(p,time);
        if(h<0.0026){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*crown(p+e.xyy,time)+e.yxy*crown(p+e.yxy,time)+e.yyx*crown(p+e.yyx,time)+e.xxx*crown(p+e.xxx,time));
            col=water(p,n,rd,time);
            break;
        }
        s+=0.741*h;
    }
    let height=5.74-2.29*wave*wave;
    for(var i=0;i<4;i++){
        let k=f32(i);
        let p=vec3f(0.077*k*sin(time*2.61+k),height-1.129*k,0);
        let rad=select(0.193+0.061*cos(time*3.17+k),0.899,i==0);
        let ball=fxBall(o-p,rd,rad);
        if(ball.x<ball.y && ball.x<end){
            end=ball.x;
            let q=o+rd*ball.x;
            col=water(q,normalize(q-p),rd,time);
        }
    }
    for(var i=0;i<146;i++){
        let k=f32(i);
        let u=fract(time*0.781+0.618034*k);
        let a=6.283185*f32(i%11)/11.0;
        let theta=a-0.06272*sin(3.0*a+1.227*time)+0.241*u*sin(38.17*k);
        let h=1.91+1.092*wave+0.36*sin(4.0*theta+2.74*time);
        let y=h+u*(3.07+4.73*hash21(vec2f(k,0.47)))-8.417*u*u;
        let q=fxPolar(theta)*(1.491+0.51*h+1.361*u);
        let p=vec3f(q.x,y,q.y);
        let rad=0.021+0.083*pow(hash21(vec2f(k,3.11)),3.0);
        let ball=fxBall(o-p,rd,rad);
        if(y>0.0 && dot(p-o,rd)<end){
            let gap=fxRay(p-o,rd);
            if(gap<1.389){
                col+=vec3f(0.167,0.537,0.817)*fxGlow(gap,rad*1.127)*0.397*(1.0-smoothstep(0.28,1.134,gap));
                if(i%16==0){col+=vec3f(0.714,0.949,1.0)*fxStar(p-o,rd,0.027);}
            }
        }
        if(ball.x<ball.y && ball.x<end && y>0.0){
            end=ball.x;
            let v=o+rd*end;
            col=water(v,normalize(v-p),rd,time)+vec3f(0.193,0.313,0.231);
        }
    }
    let focus=vec3f(0,height,0);
    if(dot(focus-o,rd)<end+1.0){
        col+=vec3f(0.061,0.379,0.601)*fxGlow(fxRay(focus-o,rd),1.023)*0.27;
        let star=focus+vec3f(-0.307,0.544,0.63);
        col+=vec3f(0.711,0.938,1.0)*fxStar(star-o,rd,0.043)*(0.51+0.311*wave);
    }
    return col;
}
