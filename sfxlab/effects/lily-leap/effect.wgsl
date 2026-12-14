fn oval(p:vec3f,r:vec3f)->f32 {
    return (length(p/r)-1.0)*min(r.x,min(r.y,r.z));
}
fn familiar(p:vec3f,hop:f32)->vec2f {
    let q=vec3f(abs(p.x),p.yz);
    let body=oval(p-vec3f(0,0.576,-0.17),vec3f(0.871,0.721,0.821));
    let chest=oval(p-vec3f(0,0.541,0.261),vec3f(0.747,0.613,0.591));
    let head=oval(p-vec3f(0,1.188,0.268),vec3f(1.067,0.687,0.813));
    let socket=length(q-vec3f(0.581,1.658,0.517))-0.46;
    let eye=length(q-vec3f(0.581,1.698,0.731))-0.339;
    let iris=length(q-vec3f(0.574,1.714,0.936))-0.213;
    let smile=length(vec2f(q.y-0.961-0.274*q.x*q.x,q.z-1.032+0.327*q.x*q.x))-0.039;
    let thigh=oval(q-vec3f(0.881,0.48,-0.436),vec3f(0.397,0.417,0.571));
    let ankle=vec3f(0.971,0.086-0.481*hop,-0.591-0.774*hop);
    let leg=min(fxRod(q,vec3f(0.879,0.427,-0.428),ankle)-0.159,
        oval(q-ankle-vec3f(0.091,-0.013,-0.121),vec3f(0.231,0.114,0.317)));
    let foot=vec3f(1.087+0.239*hop,0.183+0.153*hop,0.74+0.311*hop);
    let arm=fxRod(q,vec3f(0.693,0.83,0.112),foot)-0.164;
    var hit=vec2f(min(min(body,head),min(socket,min(thigh,min(leg,arm)))),1.0);
    if(chest<hit.x){hit=vec2f(chest,2.0);}
    if(eye<hit.x){hit=vec2f(eye,3.0);}
    if(iris<hit.x){hit=vec2f(iris,4.0);}
    if(smile<hit.x && q.x<0.487){hit=vec2f(smile,4.0);}
    for(var j=0;j<3;j++){
        let k=f32(j)-1.0;
        let toe=foot+vec3f(0.171*k,-0.06,0.267-0.057*k*k);
        let finger=min(fxRod(q,foot,toe)-0.06,length(q-toe)-0.093);
        if(finger<hit.x){hit=vec2f(finger,1.0);}
    }
    return hit;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let yaw=0.631+0.217*cos(time*1.691);
    let xz=fxRotate(yaw)*ro.xz;
    let dir=fxRotate(yaw)*rd.xz;
    let o=10.533*vec3f(xz.x,ro.y,xz.y);
    let d=vec3f(dir.x,rd.y,dir.y);
    let phase=1.839*time-2.12;
    let hop=abs(sin(phase));
    let center=vec3f(-1.819*cos(phase),0.37+3.587*hop,0);
    var col=fxFloor(o,d,vec3f(0.033,0.221,0.313),2.961);
    var end=100.0;
    if(d.y< -0.0001){
        end=-o.y/d.y;
        let q=o.xz+d.xz*end;
        let n=fbm(q*3.771+0.381*time);
        let r=length(q);
        let h=length(vec2f(abs(q.x)-1.811,q.y));
        let ripple=pow(0.5+0.5*sin(13.236*h-7.357*time+3.17*n),6.0);
        col+=vec3f(0.043,0.671,0.817)*(n*0.491+0.567*ripple)*(1.0-smoothstep(2.693,4.41,r));
        for(var j=0;j<2;j++){
            let k=f32(j);
            let y=0.186+0.073*cos(time*2.97+k*3.14159);
            let s=(y-o.y)/d.y;
            let p=o.xz+d.xz*s-vec2f((k-0.5)*3.638,0);
            let a=atan2(p.y,p.x+0.00001)+0.477*sin(time*0.31)+2.141*k;
            let radius=1.393+0.043*cos(8.0*a);
            if(length(p)<radius && cos(a)<0.957){
                let vein=exp(-11.13*abs(sin(7.0*a))*length(p));
                let rim=exp(-37.0*abs(length(p)-radius));
                col=vec3f(0.031,0.463,0.261)+vec3f(0.234,0.461,0.067)*(vein+rim);
                end=s;
            }
        }
    }
    for(var j=0;j<4;j++){
        let k=f32(j);
        let q=fxPolar(1.691*k+0.731)*2.874;
        let root=vec3f(q.x,0.241+0.062*sin(k+time*2.1),q.y);
        if(fxRay(root-o,d)>0.61){continue;}
        for(var i=0;i<9;i++){
            let axis=fxPolar(0.785398*f32(i)+0.174*time);
            let core=i==8;
            let tip=root+vec3f(0.314*axis.x,0.179+0.086*sin(time*2.1+k),0.314*axis.y);
            let p=select(tip,root+vec3f(0,0.261,0),core);
            let a=select(root,p,core);
            let m=fxTrail(o,d,a,p);
            let r=select(0.081+0.039*sin(m.y*3.14159),0.131,core);
            if(m.x<r && m.z<end){
                let light=0.53+0.47*sqrt(max(0.0,1.0-m.x*m.x/(r*r)));
                col=select(vec3f(1.0,0.41,0.761),vec3f(1.0,0.837,0.257),core)*light;
                end=m.z;
            }
        }
    }
    let b=boxRange(o-center,d,vec3f(-1.721,-0.831,-1.743),vec3f(1.721,2.291,1.673));
    var s=b.x;
    for(var i=0;i<111 && s<min(end,b.y);i++){
        let p=o+d*s-center;
        let m=familiar(p,hop);
        if(m.x<0.0026){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*familiar(p+e.xyy,hop).x+e.yxy*familiar(p+e.yxy,hop).x+
                e.yyx*familiar(p+e.yyx,hop).x+e.xxx*familiar(p+e.xxx,hop).x);
            let light=0.449+0.551*max(0.0,dot(n,normalize(vec3f(-0.521,0.687,0.613))));
            let shine=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.439,0.681,0.572)))),19.0);
            let tint=array<vec3f,4>(vec3f(0.267,0.861,0.217),vec3f(0.953,0.853,0.356),vec3f(0.921,0.971,1.0),vec3f(0.047,0.056,0.079));
            col=tint[i32(m.y)-1]*light+vec3f(0.733,0.899,0.917)*shine*select(0.217,1.0,m.y>3.5);
            break;
        }
        s+=0.833*m.x;
    }
    for(var i=0;i<143;i++){
        let k=f32(i);
        let u=fract(0.516*time+0.618034*k);
        let a=3.14159*u;
        let p=vec3f(-1.819*cos(a)+0.231*sin(17.41*k),0.427+3.621*sin(a)+0.427*cos(7.41*k),0.941*sin(2.717*k));
        let q=p-o;
        let r=fxRay(q,d);
        if(dot(q,d)<end && r<0.613){
            let sparkle=select(fxGlow(r,0.027),fxStar(q,d,0.031),i%9==0);
            col+=mix(vec3f(0.173,0.824,1.0),vec3f(0.957,1.0,0.184),0.5+0.5*sin(k))*sparkle;
        }
    }
    return col;
}
