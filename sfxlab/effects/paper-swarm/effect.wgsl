// Flat paper triangles share vertices at the joints. A ray is transformed
// into each bird's moving frame once, then tested against all its folds.
fn paperFacet(ro: vec3f, rd: vec3f, a: vec3f,b: vec3f,c: vec3f, base: vec3f, previous: vec4f) -> vec4f {
    let e=b-a;
    let f=c-a;
    let n=cross(e,f);
    let m=dot(n,rd);
    if abs(m)<1e-8 {return previous;}
    let t=dot(n,a-ro)/m;
    if t<=0.0 || t>previous.w {return previous;}
    let q=ro+rd*t-a;
    let u=dot(cross(q,f),n)/dot(n,n);
    let v=dot(cross(e,q),n)/dot(n,n);
    let seam=min(min(u,v),1.0-u-v);
    if seam<0.0 {return previous;}
    let face=normalize(n)*select(1.0,-1.0,m>0.0);
    let key=max(0.0,dot(face,normalize(vec3f(0.61,0.97,0.42))));
    let grain=0.94+0.081*noise3(224.0*q);
    let gold=vec3f(1.0,0.75,0.37);
    let crease=0.35*(1.0-smoothstep(0.0,0.061,seam));
    var col=base*(0.54+0.36*key+0.27*abs(face.x))*grain+gold*crease;
    if length(e)>0.18 {
        let along=normalize(e);
        let across=normalize(cross(face,along));
        let offset=q-e*0.39-f*0.31;
        let petal=fxFold(vec2f(dot(offset,along),dot(offset,across)),5.0);
        let stamp=length(vec2f(petal.x-0.011,1.61*petal.y))-0.0072;
        let dye=select(vec3f(0.97,0.75,0.27),vec3f(0.86,0.068,0.17),base.y>0.82);
        col=mix(col,dye,1.0-smoothstep(0.0,0.0015,stamp));
    }
    return vec4f(col,t);
}

fn crane(ro: vec3f, rd: vec3f, a: f32, paper: vec3f, limit: f32) -> vec4f {
    let rise=0.29+0.63*sin(a);
    let back=vec3f(-0.076,0.005,0);
    let chest=vec3f(0.045,0.019,0);
    let crown=vec3f(0.104,0.143,0);
    let keel=vec3f(0,-0.032,0);
    let side=vec3f(-0.178,0.094,0);
    let mid=vec3f(0.0,0.079,0);
    var hit=vec4f(0,0,0,limit);
    for(var i=0;i<2;i++) {
        let s=select(-1.0,1.0,i==0);
        let hinge=vec3f(0,0.017,0.042*s);
        let reach=vec3f(-0.062,0.031+0.202*sin(rise),s*(0.042+0.202*cos(rise)));
        let joint=vec3f(-0.087,0.060+0.068*sin(rise),s*(0.062+0.068*cos(rise)));
        let face=vec3f(0.108,0.123,0.014*s);
        hit=paperFacet(ro,rd,back,keel,hinge,paper*0.72,hit);
        hit=paperFacet(ro,rd,chest,hinge,keel,paper*0.93,hit);
        hit=paperFacet(ro,rd,back,hinge,mid,paper*0.87,hit);
        hit=paperFacet(ro,rd,mid,hinge,chest,paper,hit);
        hit=paperFacet(ro,rd,back,hinge,side,paper*0.81,hit);
        hit=paperFacet(ro,rd,side,mid,hinge,paper,hit);
        hit=paperFacet(ro,rd,chest,crown,face,paper*1.12,hit);
        hit=paperFacet(ro,rd,hinge,chest,face,paper,hit);
        hit=paperFacet(ro,rd,face,crown,vec3f(0.165,0.111,0),vec3f(0.97,0.54,0.26),hit);
        hit=paperFacet(ro,rd,hinge,reach,chest,paper,hit);
        hit=paperFacet(ro,rd,reach,joint,hinge,paper*0.73,hit);
        hit=paperFacet(ro,rd,hinge,joint,back,paper*0.84,hit);
    }
    return hit;
}

fn glide(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let o=ro-fxCenter;
    let coral=vec3f(0.98,0.19,0.29);
    let blue=vec3f(0.21,0.75,0.95);
    let pearl=vec3f(1.0,0.88,0.69);
    var color=fxFloor(ro,rd,vec3f(0.12,0.06,0.08),0.38);
    var limit=9.0;
    for(var i=0;i<5;i++) {
        let f=f32(i);
        let a=time*0.64+f*1.571;
        let pos=fxPolar(a)*0.299;
        let swoop=vec3f(pos.x,0.186*sin(a*1.41+f)+0.022,pos.y);
        let center=select(swoop,vec3f(0.02*cos(time),0.025*sin(3.0*time),0.0),i==4);
        let heading=select(-a-1.5708,-0.53-0.27*sin(1.27*time),i==4);
        let scale=select(0.45+0.065*cos(f),1.13,i==4);
        let turn=fxRotate(heading);
        let u=turn*(o-center).xz;
        let v=turn*rd.xz;
        let ox=vec3f(u.x,o.y-center.y,u.y)/scale;
        let dx=vec3f(v.x,rd.y,v.y);
        let paper=select(select(coral,blue,i%2==0),pearl,i==4);
        let span=fxBall(ox,dx,0.285);
        if span.x>span.y || span.x*scale>limit {continue;}
        let hit=crane(ox,dx,4.18*time+f*0.29-select(0.0,1.54,i==4),paper,limit/scale);
        if hit.w*scale<limit-0.0001 {
            color=hit.xyz;
            limit=hit.w*scale;
        }
    }
    for(var i=0;i<4;i++) {
        let f=f32(i);
        let tint=select(coral,blue,i%2==0);
        var start=vec3f(0);
        for(var j=0;j<21;j++){
            let age=f32(j)/20.0;
            let a=time*0.64+1.571*f-age*1.12;
            let q=fxPolar(a)*0.299;
            let p=vec3f(q.x,0.186*sin(a*1.41+f)+0.022,q.y);
            let trail=fxTrail(o,rd,start,p);
            if j>0 && trail.z<limit {
                color+=tint*fxGlow(trail.x,0.0016+0.002*(1.0-age))*(1.0-age)*0.72;
                if j%4==0 { color+=pearl*fxStar(p-o,rd,0.0029)*(1.0-age); }
            }
            start=p;
        }
    }
    return color;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let offset = (dpdx(rd) + dpdy(rd))*0.231;
    return 0.5*(glide(ro, normalize(rd+offset), time) + glide(ro, normalize(rd-offset), time));
}
