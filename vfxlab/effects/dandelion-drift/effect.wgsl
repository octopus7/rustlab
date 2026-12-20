// Fibonacci directions keep the attached fruit evenly distributed over
// the seed head. Every fifth fruit can slip free and coast downwind.
fn stalkAt(u: f32, t: f32) -> vec3f {
    return vec3f(-0.067-0.041*sin(4.3*u)+0.034*u*u*sin(2.23*t),0.385*u,
                 0.051*u*cos(1.71*t+2.5*u));
}

fn thistle(p: vec3f, c: vec3f, t: f32) -> vec2f {
    let h=clamp(p.y/0.385,0.0,1.0);
    let root=stalkAt(h,t);
    let bud=length((p-c)*vec3f(1.0,0.94,1.0))-0.049;
    let stem=max(length(p.xz-root.xz)-0.015+0.007*h,max(-p.y,p.y-0.386));
    let q=p-stalkAt(0.0,t);
    let turn=fxFold(q.xz,8.0);
    let size=0.236+0.057*sin(turn.z*2.71);
    let f=turn.x/size;
    let ridge=0.005+(0.074+0.043*cos(turn.z*6.9))*sin(f*2.7)+0.024*f*sin(t*2.23+turn.z+f);
    let fold=abs(turn.y)*0.45;
    let width=0.049*sin(clamp(f,0.0,1.0)*3.14159);
    let edge=abs(turn.y)-width*(0.83+0.19*sin(34.0*f+30.0*abs(turn.y)));
    let leaf=max(max(-f,f-1.0)*size,max(edge,abs(q.y-ridge-fold)-0.004));
    var hit=vec2f(stem,1);
    if bud<hit.x {hit=vec2f(bud,2);}
    if leaf<hit.x {hit=vec2f(leaf,3);}
    return hit;
}

fn seedHead(ro: vec3f,rd: vec3f,t:f32) -> vec3f {
    let c=stalkAt(1.0,t);
    var color=fxFloor(ro,rd,vec3f(0.084,0.090,0.027),0.272);
    var depth=5.0;
    let bounds=boxRange(ro,rd,vec3f(-0.41,0,-0.32),vec3f(0.27,0.471,0.32));
    var distance=bounds.x;
    for(var i=0;i<106 && distance<bounds.y;i++){
        let p=ro+rd*distance;
        let m=thistle(p,c,t);
        if m.x<0.00051 {
            depth=distance;
            let e=vec2f(0.00077,-0.00077);
            let n=normalize(e.xyy*thistle(p+e.xyy,c,t).x+e.yyx*thistle(p+e.yyx,c,t).x
                  +e.yxy*thistle(p+e.yxy,c,t).x+e.xxx*thistle(p+e.xxx,c,t).x);
            let lambert=0.21+0.57*max(0.0,dot(n,normalize(vec3f(-0.6,0.89,0.46))));
            let sheen=pow(max(0.0,1.0+dot(n,rd)),2.0);
            let green=vec3f(0.46,0.68,0.105);
            color=green*lambert+vec3f(0.28,0.57,0.21)*sheen;
            if m.y==2.0 {
                color=vec3f(1.0,0.56,0.047)*(0.37+noise3(p*211.0))*lambert;
            }
            if m.y==3.0 {
                let q=fxFold(p.xz-stalkAt(0.0,t).xz,8.0);
                let veins=pow(0.5+0.5*cos(q.x*269.0-207.0*abs(q.y)),12.0);
                color+=vec3f(0.69,0.81,0.23)*(fxGlow(q.y,0.00127)*0.52+veins*0.086);
            }
            break;
        }
        distance+=m.x*0.44;
    }
    let sunlight=vec3f(1.0,0.70,0.29);
    let ivory=vec3f(0.84,0.94,1.0);
    let wind=sin(2.23*t);
    for(var i=0;i<106;i++){
        let k=f32(i);
        let h=1.0-1.94*(k+0.5)/106.0;
        let angle=2.399963*k+t*0.086;
        let dir=fxPolar(angle)*sqrt(max(0.0,1.0-h*h));
        let ray=vec3f(dir.x,h,dir.y);
        let seed=hash21(vec2f(1.87,k));
        let age=fract(t*0.316+seed);
        let flight=select(0.0,age,i%6==0);
        let fade=(1.0-smoothstep(0.58,1.0,flight))*select(1.0,smoothstep(0.0,0.07,age),i%6==0);
        let drift=vec3f(0.43*flight,0.115*flight+0.13*sin(5.0*flight+k)*flight,0.19*sin(angle+3.0*flight)*flight);
        let body=c+ray*0.048+drift+vec3f(0.022*flight,0,0);
        let prop=smoothstep(0.0,0.30,flight);
        let seedRay=normalize(mix(ray,vec3f(0.32+0.54*sin(angle+t),1,0.5*cos(k+t)),prop));
        let dst=body+seedRay*(0.118+0.018*seed);
        let hair=fxTrail(ro,rd,body,dst);
        if hair.x>0.079 {continue;}
        if hair.z<depth {
            let tint=mix(sunlight,ivory,hair.y);
            let thickness=select(0.0010,0.0031,hair.y<0.19);
            color+=tint*fade*(0.18+0.48*prop)*fxGlow(hair.x,thickness);
        }
        let tip=dst-ro;
        let radius=fxRay(tip,rd);
        if radius>0.071 || dot(tip,rd)>depth {continue;}
        let v=normalize(cross(seedRay,vec3f(0.04,1.0,0.03)));
        let w=cross(v,seedRay);
        for(var j=0;j<9;j++){
            let polar=fxPolar(f32(j)*fxTau/9.0+k+0.26*wind);
            let edge=dst+0.032*(polar.x*v+polar.y*w)+seedRay*0.021;
            let fiber=fxTrail(ro,rd,dst,edge);
            color+=ivory*fade*fxGlow(fiber.x,0.00107)*(0.23-0.11*fiber.y);
        }
        color+=fade*ivory*fxGlow(radius,0.008)*0.146;
        color+=fade*sunlight*fxStar(tip,rd,0.0026)*(0.073+0.34*prop);
    }
    color+=sunlight*exp(-49.0*pow(fxRay(ro-c,rd),2.0))*0.21;
    return color;
}

fn effect(ro: vec3f,rd: vec3f,t:f32) -> vec3f {
    let j=0.25*(dpdx(rd)+dpdy(rd));
    return 0.5*(seedHead(ro,normalize(rd+j),t)+seedHead(ro,normalize(rd-j),t));
}
