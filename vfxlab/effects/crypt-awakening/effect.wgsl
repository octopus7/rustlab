fn unite(a: vec2f, b: vec2f) -> vec2f {
    return select(a,b,b.x<a.x);
}



fn casket(p: vec2f) -> f32 {
    let width=min(0.159-0.42*(p.y-0.129),0.159+0.169*(p.y-0.129));
    return max(abs(p.x)-width,abs(p.y)-0.281);
}

fn openLid(p: vec3f, angle: f32) -> vec3f {
    let hinge=vec2f(-0.157,0.069);
    let q=fxRotate(-angle)*(p.xz-hinge)+hinge;
    return vec3f(q.x,p.y,q.y);
}

fn crypt(p: vec3f, angle: f32, wake: f32) -> vec2f {
    let rim=casket(p.xy);
    let back=max(rim,abs(p.z+0.018)-0.071);
    let recess=max(rim+0.018,-0.062-p.z);
    var hit=vec2f(max(back,-recess)*0.86,1);
    let frame=length(vec2f(rim-0.002,p.z-0.052))-0.009;
    let band=max(abs(rim)-0.008,max(abs(abs(p.y)-0.171)-0.018,abs(p.z+0.018)-0.073));
    hit=unite(hit,vec2f(min(frame,band)*0.84,2));
    let door=openLid(p,angle);
    let edge=casket(door.xy);
    let lid=max(edge,abs(door.z-0.076)-0.014);
    hit=unite(hit,vec2f(lid*0.87,1));
    let trim=length(vec2f(edge,door.z-0.079))-0.016;
    let cross0=min(max(abs(door.x)-0.021,abs(door.y)-0.184),max(abs(door.x)-0.092,abs(door.y-0.081)-0.021));
    let bar=max(cross0,abs(door.z-0.077)-0.021);
    hit=unite(hit,vec2f(min(trim,bar)*0.83,2));
    let ruby=length(door-vec3f(0,0.081,0.09))-0.028;
    hit=unite(hit,vec2f(ruby,5));
    for(var j=0;j<2;j++){
        let s=select(-1.0,1.0,j==1);
        let hinge=fxRod(p,vec3f(-0.156,s*0.111-0.023,0.068),vec3f(-0.156,s*0.111+0.023,0.068))-0.017;
        let link=fxRod(p,vec3f(-0.156,s*0.111,0.068),vec3f(-0.103,s*0.111,0.04))-0.009;
        let plate=fxRod(door,vec3f(-0.156,s*0.111,0.068),vec3f(-0.099,s*0.111,0.064))-0.009;
        hit=unite(hit,vec2f(min(hinge,min(link,plate)),2));
    }
    // The occupant begins to sit up as the seal releases.
    let q=vec3f(abs(p.x),p.y,p.z+0.02-wake*0.19*(p.y+0.245));
    let chest=length((q-vec3f(0,0.009,0))*vec3f(0.59,0.36,1))-0.056;
    let shin=fxRod(q,vec3f(0.038,-0.034,0),vec3f(0.031,-0.235,0.009))-0.039;
    let head=length((q-vec3f(0,0.161,0))*vec3f(1,0.89,1.08))-0.074;
    let shoulder=fxRod(q,vec3f(0.081,0.091,0),vec3f(0.088,-0.019,0.016))-0.029;
    let elbow=fxRod(q,vec3f(0.088,-0.019,0.016),vec3f(0.013,0.07,0.063))-0.022;
    let wrap=min(min(chest,head),min(shin,min(shoulder,elbow)));
    let hollow=max(abs(q.y-0.166)-0.018,0.019-q.z);
    hit=unite(hit,vec2f(max(wrap,-hollow)*0.78,3));
    let socket=length(q-vec3f(0,0.161,0.012))-0.047;
    hit=unite(hit,vec2f(socket,4));
    let eye=length(vec3f(q.x-0.023,(q.y-0.165)*1.47,q.z-0.054))-0.01;
    return unite(hit,vec2f(eye*0.64,5));
}

fn wakeDead(ro: vec3f,rd: vec3f,time: f32) -> vec3f {
    let turn=fxRotate(-0.058+0.27*cos(time*1.43));
    let a=turn*ro.xz;
    let b=turn*rd.xz;
    let o=vec3f(a.x,ro.y-0.337-0.023*sin(2.67*time),a.y+0.056);
    let d=vec3f(b.x,rd.y,b.y);
    let wake=smoothstep(0.0,0.94,0.5-0.5*cos(time*2.09));
    let angle=1.954*wake;
    let ruby=vec3f(1.18,0.037,0.083);
    let gilt=vec3f(0.913,0.496,0.154);
    let purple=vec3f(0.421,0.093,0.92);
    var color=fxFloor(ro,rd,ruby*0.173,0.257);
    let span=boxRange(o,d,vec3f(-0.364,-0.316,-0.136),vec3f(0.242,0.316,0.476));
    var t=span.x;
    var depth=9.0;
    for(var i=0;i<158 && t<span.y;i++){
        let p=o+d*t;
        let h=crypt(p,angle,wake);
        if h.x<0.00039 {
            depth=t;
            let e=vec2f(0.00063,-0.00063);
            let n=normalize(e.xyy*crypt(p+e.xyy,angle,wake).x+e.yyx*crypt(p+e.yyx,angle,wake).x
                +e.yxy*crypt(p+e.yxy,angle,wake).x+e.xxx*crypt(p+e.xxx,angle,wake).x);
            let key=max(0.0,dot(n,normalize(vec3f(0.54,0.76,0.63))));
            let rim=pow(clamp(1.0+dot(d,n),0,1),2.48);
            let door=openLid(p,angle);
            let grain=fbm3(p*vec3f(94,18,35));
            let crack=fxGlow(grain-0.513,0.024);
            color=vec3f(0.262,0.066,0.056)*(0.28+0.62*grain+0.43*key-0.17*crack);
            if h.y==1 {
                let edge=min(abs(casket(door.xy)+0.029)+max(0.0,abs(door.z-0.077)-0.016),abs(casket(p.xy)+0.029));
                color+=gilt*fxGlow(edge,0.0021);
                let braid=abs(abs(p.y)-0.17);
                if abs(p.y)<0.137 && p.z< -0.078 {
                    let r=length(vec2f(p.x*0.67,p.y));
                    let q=fxFold(p.xy,6.0);
                    let crest=abs(q.x*0.5+abs(q.y)*0.866-0.048);
                    color+=ruby*(0.81*fxGlow(crest,0.0017)+0.54*fxGlow(r-0.101,0.0014));
                }
                color+=ruby*fxGlow(braid-0.012,0.0016)*0.36;
            }
            if h.y==2 {color=fxBrass(n,d,gilt)*(0.72+0.36*grain);}
            if h.y==3 {
                let t0=p.y+0.23*p.x+0.008*sin(41.0*p.x+11.0*p.y)+0.031*sin(31.0*p.y)*p.x+0.17*p.z;
                let gauze=noise3(p*vec3f(266,89,100));
                let band=abs(fract(36.0*t0)-0.5);
                let light=0.69+0.31*gauze-0.44*smoothstep(0.33,0.49,band);
                color=vec3f(0.86,0.729,0.498)*(0.37+0.59*key)*light*(0.64+0.48*grain);
                color+=purple*0.27*rim;
            }
            if h.y==4 {color=vec3f(0.031,0.008,0.027);}
            if h.y==5 {
                let spec=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(-0.53,0.6,0.41)))),11.0);
                color=ruby*(0.48+0.73*rim+0.48*key)+vec3f(1,0.67,0.41)*spec;
            }
            break;
        }
        t+=h.x*0.83;
    }
    for(var j=0;j<2;j++){
        let eye=vec3f(select(-0.023,0.023,j==1),0.165,0.034+wake*0.078)-o;
        if dot(eye,d)<depth+0.014 {color+=ruby*fxStar(eye,d,0.0067);}
    }
    // Loose strips of cloth unfurl from the torso in the updraft.
    for(var j=0;j<2;j++){
        let signX=select(-1.0,1.0,j==1);
        var prev=vec3f(0);
        for(var i=0;i<=27;i++){
            let u=f32(i)/27.0;
            let a=4.71*time-8.38*u+signX*1.26;
            let v=vec3f(signX*(0.091+0.236*u*wake),
                0.048+0.151*u*signX+u*0.059*sin(a),0.065+u*0.086*cos(a));
            if i>0 && wake>0.38 {
                let trail=fxTrail(o,d,prev,v);
                if trail.z<depth && trail.x<0.03 {
                    let width=0.014*(1.0-0.47*u)*(0.69+0.31*cos(a));
                    let alpha=(1.0-smoothstep(width-0.002,width,trail.x))*smoothstep(0.41,0.81,wake);
                    let cloth=vec3f(0.67,0.49,0.31)*(0.54+0.31*sin(a));
                    color=mix(color,cloth,alpha);
                }
            }
            prev=v;
        }
    }
    for(var i=0;i<72;i++){
        let id=f32(i);
        let u=fract(time*0.27+id*0.618);
        let radius=0.234+0.131*hash21(vec2f(4.76,id));
        let q=fxPolar(id*1.89+3.67*u)*radius;
        let delta=vec3f(q.x,-0.303+0.611*u,q.y)-o;
        if dot(delta,d)<depth {
            color+=mix(ruby,purple,u)*fxGlow(fxRay(delta,d),0.0036)*sin(u*3.14159);
        }
    }
    return color;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e=0.24*(dpdx(rd)-dpdy(rd));
    let origin=fxCenter+(ro-fxCenter)/0.937;
    return 0.5*(wakeDead(origin,normalize(rd+e),time)+wakeDead(origin,normalize(rd-e),time));
}
