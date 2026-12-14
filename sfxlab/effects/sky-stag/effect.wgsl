fn oval(p: vec3f, r: vec3f) -> f32 {
    let q=p/r;
    let l=length(q);
    return l*(l-1.0)/max(0.00001,length(q/r));
}

fn nearer(hit: vec2f, d: f32, material: f32) -> vec2f {
    return select(hit,vec2f(d,material),d<hit.x);
}

fn jointedLeg(p:vec3f,phase:f32,hind:bool)->vec2f {
    let z=select(0.086,-0.127,hind);
    let root=vec3f(0.048,-0.055,z);
    let s=sin(phase);
    let c=cos(phase);
    let knee=root+vec3f(0.008,-0.109+0.025*c,0.103*s+select(0.039,-0.01,hind));
    let ankle=knee+vec3f(0.007,-0.063,select(-0.011,-0.056,hind)+0.041*sin(phase+1.53));
    let hoof=ankle+vec3f(0,-0.037+0.012*c,select(0.042,-0.021,hind)+0.041*sin(phase+0.81));
    let bone=fxRod(p,root,knee)-0.023-0.073*(p.y+0.094);
    let shin=fxRod(p,knee,ankle)-0.013;
    let foot=fxRod(p,ankle,hoof)-0.011;
    var h=vec2f(min(bone,min(shin,foot)),1);
    h=nearer(h,oval(p-hoof,vec3f(0.014,0.016,0.023)),3);
    return h;
}

fn shape(p:vec3f,t:f32)->vec2f {
    let phase=t*4.2-0.84;
    let q=vec3f(abs(p.x),p.yz);
    var hit=vec2f(oval(p-vec3f(0,-0.032,-0.015),vec3f(0.079,0.084,0.206)),1);
    let brisket=oval(p-vec3f(0.0,-0.013,0.096),vec3f(0.074,0.103,0.091));
    hit=nearer(hit,brisket,1);
    let hip=oval(q-vec3f(0.039,-0.055,-0.119),vec3f(0.053,0.081,0.076));
    hit=nearer(hit,hip,1);
    let neck=fxRod(p,vec3f(0,0.025,0.121),vec3f(0,0.163,0.173))-0.065+0.158*p.y;
    hit=nearer(hit,neck,1);
    let head=p-vec3f(0,0.168,0.182);
    hit=nearer(hit,oval(head,vec3f(0.057,0.057,0.071)),1);
    let muzzle=vec3f(head.x,fxRotate(-0.34)*(head.yz-vec2f(-0.021,0.059)));
    hit=nearer(hit,oval(muzzle,vec3f(0.033,0.032,0.065)),1);
    hit=nearer(hit,oval(head-vec3f(0,-0.036,0.114),vec3f(0.028,0.02,0.016)),2);
    let ear=vec3f(fxRotate(-0.65)*(q.xy-vec2f(0.061,0.197)),q.z-0.142);
    hit=nearer(hit,oval(ear,vec3f(0.061,0.016,0.026)),1);
    let eye=oval(q-vec3f(0.043,0.177,0.225),vec3f(0.012,0.009,0.012));
    hit=nearer(hit,eye,2);
    let tail=fxRotate(-0.26-0.27*sin(phase))*(p.yz-vec2f(0.005,-0.227));
    hit=nearer(hit,oval(vec3f(p.x,tail),vec3f(0.029,0.021,0.1)),4);
    let offset=select(0.0,1.13,p.x>0);
    let front=jointedLeg(q,phase+offset,false);
    let rear=jointedLeg(q,phase+offset+2.6,true);
    hit=nearer(hit,front.x,front.y);
    hit=nearer(hit,rear.x,rear.y);
    return hit;
}
fn surfaceNormal(p: vec3f, t: f32) -> vec3f {
    let e=vec2f(0.00047,-0.00047);
    return normalize(e.xyy*shape(p+e.xyy,t).x+e.yyx*shape(p+e.yyx,t).x+
        e.yxy*shape(p+e.yxy,t).x+e.xxx*shape(p+e.xxx,t).x);
}

fn horns(o:vec3f,d:vec3f,t:f32,dep:f32)->vec3f {
    let points=array<vec3f,10>(vec3f(0.03,0.202,0.172),vec3f(0.063,0.246,0.152),
        vec3f(0.146,0.25,0.136),vec3f(0.198,0.281,0.084),vec3f(0.207,0.318,0.063),
        vec3f(0.173,0.343,0.104),vec3f(0.091,0.309,0.217),vec3f(0.167,0.316,0.181),
        vec3f(0.256,0.291,0.043),vec3f(0.263,0.341,0.031));
    let parent=array<i32,10>(0,0,1,2,3,4,1,2,3,4);
    var out=vec3f(0);
    for(var i=1;i<10;i++){
        let r=fxTrail(o,d,points[parent[i]],points[i]);
        if r.z>dep+0.012 {continue;}
        let radius=select(0.011-0.0013*f32(i),0.006-0.004*r.y,i>=5);
        let bright=fxGlow(r.x,radius)*0.87;
        out=max(out,mix(vec3f(0.05,1.17,0.83),vec3f(0.92,0.47,1.27),f32(i)/10.0)*bright);
        if i>=5 {
            let delta=points[i]-o;
            let flash=0.68+0.44*sin(3.0*t+f32(i)*3.81);
            out+=vec3f(0.72,0.91,1.0)*fxStar(delta,d,0.0048)*flash;
        }
    }
    return out;
}

fn aurora(o:vec3f,d:vec3f,t:f32,dep:f32)->vec3f {
    var veil=vec3f(0);
    for(var j=0;j<9;j++){
        let f=f32(j);
        let lane=fract(f*0.694);
        let wide=j>=5;
        let y=select(0.058+0.097*lane,-0.014+0.048*lane,wide);
        let z=select(0.141,-0.213,wide);
        let side=mix(-1.0,1.0,lane);
        let speed=3.28*t+lane*1.29;
        let base=select(0.025*sign(side),0.012*side,wide);
        var a=vec3f(base,y,z);
        var ink=vec3f(0);
        for(var i=1;i<=27;i++){
            let u=f32(i)/27.0;
            let flutter=sin(speed-u*7.89);
            let rise=select(0.087,0.136,wide)*sin(2.87*u);
            let x=base+u*(side*0.087+0.042*cos(speed-5.0*u));
            let py=y+rise+u*(flutter*0.051+lane*0.083-0.074);
            let b=vec3f(x,py,z-u*select(0.482,0.261,wide));
            let tr=fxTrail(o,d,a,b);
            if tr.z<dep {
                let thickness=0.006+0.019*(1.0-u);
                let edge=fxGlow(tr.x,0.0027);
                let broad=fxGlow(tr.x,thickness);
                let color=mix(vec3f(0.066,0.93,0.62),vec3f(0.916,0.127,0.84),0.5+0.47*sin(4.94*u-lane*3.1-t));
                ink=max(ink,color*(1.0-u*u)*(edge*0.61+broad*0.19));
            }
            a=b;
        }
        veil+=ink;
    }
    return veil;
}

fn scene(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let rot=fxRotate(-1.08+0.26*sin(1.29*time));
    let y=0.303+0.027*cos(4.2*time+0.6);
    let orig=ro-vec3f(0,y,0);
    let a=rot*orig.xz;
    let b=rot*rd.xz;
    let tilt=fxRotate(0.174+0.089*sin(4.2*time));
    let o=vec3f(a.x,tilt*vec2f(orig.y,a.y));
    let d=vec3f(b.x,tilt*vec2f(rd.y,b.y));
    var col=fxFloor(ro,rd,vec3f(0.097,0.032,0.19),0.32);
    var dep=10.0;
    let interval=boxRange(o,d,vec3f(-0.141,-0.363,-0.421),vec3f(0.141,0.265,0.39));
    var depth=interval.x;
    for(var i=0;i<110 && depth<interval.y;i++){
        let p=o+d*depth;
        let m=shape(p,time);
        if m.x<0.00037 {
            let n=surfaceNormal(p,time);
            let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),2);
            let shade=0.68+0.3*dot(n,normalize(vec3f(-0.47,0.83,0.51)));
            let field=fbm3(24.0*p+vec3f(0,-1,2)*time);
            col=mix(vec3f(0.079,0.032,0.227),vec3f(0.63,0.16,0.71),smoothstep(0.24,0.83,field))*shade;
            col+=vec3f(0.81,0.39,1.13)*edge;
            if p.z>0.051 && p.y>0.051 && p.y<0.149 {
                let strap=p.y+0.37*(p.z-0.143)-0.096;
                if abs(strap)<0.009 {col=fxBrass(n,d,vec3f(0.14,0.88,0.77))+vec3f(0.03,0.213,0.14);}
            }
            if abs(p.z+0.043)<0.119 && abs(p.y-0.009)<0.038 && abs(p.x)>0.044 {
                let g=p.yz/vec2f(0.024,0.036);
                let cell=vec2f(g.x,g.y+0.5*floor(g.x));
                let seed=hash21(floor(cell));
                let taper=(1.0-smoothstep(0.092,0.119,abs(p.z+0.043)))
                    *(1.0-smoothstep(0.022,0.038,abs(p.y-0.009)))
                    *smoothstep(0.044,0.054,abs(p.x));
                let spot=length(fract(cell)-vec2f(0.26+0.47*seed,0.38+0.22*cos(seed*12.2)));
                col+=mix(vec3f(0.35,1.0,0.83),vec3f(1,0.71,0.99),seed)*fxGlow(spot,0.071+0.087*seed)*taper*(1.0-smoothstep(0.19,0.31,spot));
            }
            if m.y==2 {
                col=fxBrass(n,d,vec3f(0.036,0.022,0.067));
                if p.z<0.25 {col+=vec3f(0.118,1.08,0.86);}
            }
            if m.y==3 {col=vec3f(0.04,1.05,0.84)*(shade+0.35);}
            if m.y==4 {col+=vec3f(0.21,0.051,0.36);}
            dep=depth;
            break;
        }
        depth+=m.x*0.63;
    }
    let mirror=vec3f(-1,1,1);
    col+=horns(o,d,time,dep)+horns(o*mirror,d*mirror,time,dep);
    col+=aurora(o,d,time,dep);
    for(var i=0;i<57;i++){
        let f=f32(i);
        let life=fract(time*0.57+0.9138*f);
        let lane=fract(f*0.5);
        let pos=vec3f(0.086*sin(8.0*f+3.0*life),-0.255+0.094*lane+0.096*sin(life*4.2+f)*life,
            0.173-0.605*life);
        if dot(pos-o,d)>dep {continue;}
        let trail=fxTrail(o,d,pos,pos-vec3f(0,0,0.055));
        let w=0.0027+0.0017*sin(f*18.124);
        col+=mix(vec3f(0.93,0.15,0.83),vec3f(0.16,0.89,0.78),lane*2.0)
            *(fxStar(pos-o,d,w)*0.87+fxGlow(trail.x,w*0.64)*0.31*(1.0-trail.y))*sin(3.14159*life);
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let delta=0.23*(dpdx(rd)-dpdy(rd));
    return 0.5*(scene(ro,normalize(rd+delta),time)+scene(ro,normalize(rd-delta),time));
}
