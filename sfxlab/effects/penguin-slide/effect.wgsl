fn oval(p:vec3f,r:vec3f)->f32 {
    return (length(p/r)-1.0)*min(r.x,min(r.y,r.z));
}
fn skater(p:vec3f,t:f32)->vec2f {
    let q=vec3f(abs(p.x),p.yz);
    let torso=oval(p-vec3f(0,1.261,0),vec3f(0.932,1.239,0.791));
    let skull=length(p-vec3f(0,2.537,0.122))-0.961;
    let chest=oval(p-vec3f(0,1.196,0.416),vec3f(0.789,1.073,0.493));
    let mask=oval(q-vec3f(0.349,2.439,0.737),vec3f(0.491,0.64,0.423));
    let eye=length(q-vec3f(0.394,2.614,1.121))-0.126;
    let bill=oval(p-vec3f(0,2.279,1.061),vec3f(0.299,0.137,0.461));
    let foot=oval(q-vec3f(0.463,0.173,0.396),vec3f(0.376,0.152,0.687));
    let a=0.367*sin(t*4.11);
    let wing=oval(vec3f(fxRotate(a)*(q.xy-vec2f(1.171,1.421)),p.z+0.169),vec3f(0.864,0.311,0.236));
    let band=length(vec2f(length(p.xz)-0.782,p.y-1.904-0.14*p.x))-0.194;
    let v=p-vec3f(0.618,1.946,-0.354);
    let scarf=fxBox(vec3f(v.x-0.231*sin(v.z*3.08+3.791*t),v.y+0.111*v.z-0.219*sin(3.47*v.z+3.71*t),v.z+0.987),vec3f(0.091,0.214,1.134))*0.62;
    var m=vec2f(min(torso,min(skull,wing)),1.0);
    if(min(mask,chest)<m.x){m=vec2f(min(mask,chest),2.0);}
    if(eye<m.x){m=vec2f(eye,3.0);}
    if(min(bill,foot)<m.x){m=vec2f(min(bill,foot),4.0);}
    if(min(band,scarf)<m.x){m=vec2f(min(band,scarf),5.0);}
    return m;
}
fn ice(p:vec3f,t:f32)->f32 {
    let x=p.x-0.837*sin(p.z*0.971+t*0.627);
    let y=1.811-0.324*p.z+0.083*p.z*p.z+0.061*x*x;
    let lip=abs(p.z+0.137)-3.38+0.241*x*x+0.13*sin(x*9.37+t*2.97);
    return max(abs(p.y-y)-0.113,max(abs(x)-1.273,lip))*0.443;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let xz=fxRotate(0.681)*ro.xz;
    let v=fxRotate(0.681)*rd.xz;
    let o=vec3f(xz.x,ro.y,xz.y)*10.211;
    let d=vec3f(v.x,rd.y,v.y);
    let origin=vec3f(0.837*sin(0.627*time),1.981+0.117*abs(sin(time*3.47)),0.0);
    let lean=0.183*sin(time*2.071);
    let po=vec3f(fxRotate(lean)*(o-origin).xy,o.z);
    let pd=vec3f(fxRotate(lean)*d.xy,d.z);
    var col=fxFloor(o,d,vec3f(0.081,0.191,0.341),3.124);
    var end=100.0;
    let b=boxRange(po,pd,vec3f(-2.217,-0.1,-2.81),vec3f(2.217,3.689,1.71));
    var s=b.x;
    for(var i=0;i<121 && s<b.y;i++){
        let p=po+pd*s;
        let m=skater(p,time);
        if(m.x<0.0026){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*skater(p+e.xyy,time).x+e.yxy*skater(p+e.yxy,time).x+
                e.yyx*skater(p+e.yyx,time).x+e.xxx*skater(p+e.xxx,time).x);
            let light=0.52+0.491*max(dot(n,normalize(vec3f(-0.421,0.713,0.542))),0.0);
            let rim=pow(clamp(1.0+dot(pd,n),0.0,1.0),2.671);
            let gloss=pow(max(0.0,dot(reflect(pd,n),normalize(vec3f(0.314,0.631,0.783)))),17.0);
            let tint=array<vec3f,5>(vec3f(0.063,0.121,0.223),vec3f(0.961,0.971,1),vec3f(0.017,0.017,0.04),vec3f(1,0.611,0.063),vec3f(0.944,0.064,0.11));
            col=tint[i32(m.y)-1]*light+vec3f(0.249,0.513,0.647)*rim;
            if(m.y==3.0){col+=vec3f(1.0)*gloss;}
            break;
        }
        s+=0.782*m.x;
    }
    let bounds=boxRange(o,d,vec3f(-2.37,1.417,-3.924),vec3f(2.37,5.717,3.721));
    s=bounds.x;
    for(var i=0;i<183 && s<min(end,bounds.y);i++){
        let p=o+d*s;
        let h=ice(p,time);
        if(h<0.0026){
            end=s;
            let x=p.x-0.837*sin(p.z*0.971+time*0.627);
            let frost=fbm3(vec3f(x*3.91,p.y*1.873,p.z*1.76+time*4.781));
            let rim=exp(-23.0*abs(abs(x)-1.234));
            let lane=exp(-47.0*abs(abs(x)-0.461));
            let glint=exp(-51.0*abs(frost-0.617));
            let iceTint=vec3f(0.047,0.438,0.747)*(0.61+0.591*frost)+vec3f(0.519,0.857,1.0)*(rim+0.431*glint+0.723*lane);
            let dissolve=smoothstep(2.69,3.63,abs(p.z+0.137)+0.336*frost);
            col=iceTint*(1.0-0.61*dissolve)+vec3f(0.061,0.417,0.614)*glint*dissolve;
            break;
        }
        s+=h*0.831;
    }
    for(var i=0;i<163;i++){
        let k=f32(i);
        let u=fract(time*0.796+0.618034*k);
        let x=origin.x+sin(k*14.731)*(0.49+1.71*u);
        let y=2.181+u*(2.971+3.941*hash21(vec2f(k,31.7)))-4.1*u*u;
        let p=vec3f(x,y,-3.49*u);
        let delta=p-o;
        let r=fxRay(delta,d);
        if(r<0.617 && dot(delta,d)<end){
            col+=vec3f(0.667,0.876,1.0)*sin(u*3.14159)*select(fxGlow(r,0.031),fxStar(delta,d,0.043),i%11==0);
        }
    }
    for(var i=0;i<104;i++){
        let k=f32(i);
        let age=fract(time*0.481+0.618034*k);
        let z=select(-3.223,2.941,i%2==0)+0.632*sin(k*3.157);
        let x=0.837*sin(z*0.971+time*0.627)+1.517*sin(k*13.411);
        let y=1.811-0.324*z+0.083*z*z-2.361*age*age;
        let delta=vec3f(x,y,z)-o;
        let gap=fxRay(delta,d);
        if(gap<0.471 && y>0.0 && dot(delta,d)<end){
            col+=vec3f(0.279,0.731,1.0)*fxGlow(gap,0.031)*(1.0-age);
        }
    }
    return col;
}
