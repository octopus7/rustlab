fn hedgehog(p:vec3f,fold:f32,t:f32)->vec3f {
    let r=length(p);
    let body=length(vec3f(p.x,p.y*1.19,p.z*0.91))-0.157;
    var m=vec3f(body*0.84,1,0);
    let q=vec3f(abs(p.x),p.y,p.z);
    let extend=1.0-fold;
    let head=q-vec3f(0,0.021+0.003*fold,-0.069+0.213*extend);
    let face=length(head*vec3f(0.78,1.03,1.0))-0.093;
    let muzzle=0.57*(length((head-vec3f(0,-0.017,0.078))*vec3f(1,1.24,0.57))-0.054);
    if min(face,muzzle)<m.x {m=vec3f(min(face,muzzle),2,head.y);}
    let nose=length(head-vec3f(0,-0.003,0.166))-0.024;
    if nose<m.x {m=vec3f(nose,3,0);}
    let eye=head-vec3f(0.063,0.021,0.073);
    let blink=0.193+0.807*smoothstep(-0.99,-0.79,sin(4.871*t));
    let lens=length(vec3f(eye.x,eye.y/blink,eye.z))-0.0159;
    if lens*blink<m.x {m=vec3f(lens*blink,3,1);}
    let ear=head-vec3f(0.093,0.064,0);
    let disk=length(vec3f(ear.xy,ear.z*2.01))-0.037;
    if 0.49*disk<m.x {m=vec3f(0.49*disk,4,length(ear.xy));}
    let paw=vec3f(q.x-0.088,q.y+0.067+0.083*extend,abs(q.z)-0.092);
    let shin=fxRod(vec3f(q.x,q.y,abs(q.z)),vec3f(0.058,-0.047,0.078),vec3f(0.088,-0.089-0.061*extend,0.092))-0.021;
    let toes=min(length(paw*vec3f(0.94,0.83,0.709))-0.034,shin);
    if 0.69*toes<m.x {m=vec3f(0.69*toes,5,0);}
    // Stagger successive rings of leafy spines to form a closed husk.
    let shell=r-(0.124+0.058*fold);
    if fold>0.09 && shell<m.x {m=vec3f(shell,6,0.14);}
    let latitude=atan2(p.z,length(p.xy));
    let row=clamp(round(latitude/0.294),-5.0,5.0);
    let polar=0.294*row;
    let count=max(4.0,round(20.0*cos(polar)));
    let sector=fxFold(fxRotate(row*0.16)*p.xy,count);
    let dirAngle=fxTau*sector.z/count-row*0.16;
    let axis=vec3f(fxPolar(dirAngle)*cos(polar),sin(polar));
    let align=mix(clamp(0.64+0.83*axis.y-1.12*axis.z,0.0,1.0),1.0,smoothstep(0.48,0.93,fold));
    let u=clamp((dot(p,axis)-0.116)/0.137,0.0,1.0);
    let tip=0.137+0.098*align+0.011*sin(3.71*row+2.53*sector.z+t*3.21);
    let taper=clamp((tip-dot(p,axis))/0.102,0.0,1.0);
    let fiber=max(length(p-axis*dot(p,axis))-0.028*taper,max(dot(p,axis)-tip,0.113-dot(p,axis)));
    if align>0.04 && fiber<m.x {m=vec3f(fiber,6,u);}
    return m;
}
fn tumble(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let cycle=fract(t*0.43+0.118);
    let flight=smoothstep(0.14,0.86,cycle);
    let fold=smoothstep(0.061,0.281,cycle)*(1.0-smoothstep(0.719,0.941,cycle));
    let h=sin(flight*3.14159);
    let center=vec3f(-0.075*cos(t*1.3509),0.196+0.053*fold+0.203*h,0);
    let yaw=fxRotate(0.412*cos(2.124*t+0.21));
    let roll=fxRotate(fxTau*flight);
    let d=vec3f(yaw*rd.xz,rd.y).xzy;
    let p=vec3f(yaw*(ro-center).xz,ro.y-center.y).xzy;
    let org=vec3f(p.x,roll*p.yz);
    let ray=vec3f(d.x,roll*d.yz);
    let span=fxBall(org,ray,0.359);
    let moss=vec3f(0.187,0.651,0.149);
    let lemon=vec3f(1.0,0.764,0.173);
    var rgb=fxFloor(ro,rd,moss*0.21,0.289);
    var z=span.x;
    var stop=4.0;
    for(var i=0;i<156 && z<span.y;i++){
        let q=org+ray*z;
        let m=hedgehog(q,fold,t);
        if m.x<0.00046 {
            let e=vec2f(0.00058,-0.00058);
            let n=normalize(e.xyy*hedgehog(q+e.xyy,fold,t).x+e.yyx*hedgehog(q+e.yyx,fold,t).x+
                            e.yxy*hedgehog(q+e.yxy,fold,t).x+e.xxx*hedgehog(q+e.xxx,fold,t).x);
            let normal=vec3f(n.x,transpose(roll)*n.yz);
            let key=normalize(vec3f(-0.46,0.86,0.62));
            let light=0.421+0.62*max(0.0,dot(normal,key));
            let rim=pow(clamp(dot(n,ray)+1.0,0.0,1.0),2.0);
            let fur=fbm3(q*157.0);
            let brown=vec3f(0.559,0.274,0.114);
            rgb=brown*(0.61+0.73*fur)*light;
            if m.y==2.0 {
                rgb=mix(vec3f(0.99,0.853,0.624),brown,smoothstep(0.023,0.079,m.z))*light;
                let cheek=vec2f(abs(q.x)-0.086,m.z+0.01);
                rgb=mix(rgb,vec3f(0.97,0.317,0.32),0.73*exp(-2888.0*dot(cheek,cheek)));
            }
            if m.y==3.0 {
                rgb=vec3f(0.039,0.028,0.034)+0.78*pow(max(0.0,dot(reflect(d,normal),key)),13.0);
            }
            if m.y==4.0 {rgb=mix(vec3f(0.926,0.463,0.373),brown,smoothstep(0.021,0.026,m.z))*light;}
            if m.y==6.0 {
                rgb=mix(moss*0.62,lemon,m.z*m.z)*light+lemon*0.14*rim;
                rgb+=lemon*0.57*fold*fxGlow(m.z-0.61,0.068);
            }
            stop=z;
            break;
        }
        z+=0.48*m.x;
    }
    for(var j=0;j<63;j++){
        let f=f32(j);
        let seed=hash21(vec2f(f,5.22));
        let age=fract(cycle+0.189-0.162*seed);
        let radius=0.132+(0.106+0.122*seed)*sqrt(age);
        let v=fxPolar(2.39996*f+1.76*age);
        let offset=vec3f(v*radius,0.017+sin(3.14159*age)*(0.164+0.37*seed)).xzy-ro;
        if dot(offset,rd)<stop {
            let power=sin(3.14159*age);
            rgb+=mix(moss,lemon,seed)*power*fxGlow(fxRay(offset,rd),0.0037);
        }
    }
    return rgb;
}
fn effect(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let dx=0.24*(dpdx(rd)-dpdy(rd));
    return 0.5*(tumble(ro,normalize(rd-dx),t)+tumble(ro,normalize(rd+dx),t));
}
