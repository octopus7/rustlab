// Each frond is assembled from arc-length samples. Increasing curvature
// toward the tip makes a true growing spiral rather than a stretched leaf.
fn frond(ro:vec3f,rd:vec3f,t:f32) -> vec3f {
    let grass=vec3f(0.17,0.66,0.34);
    let spore=vec3f(1.0,0.79,0.20);
    var col=fxFloor(ro,rd,grass*0.18,0.31);
    var depth=5.0;
    var glow=vec3f(0);
    for (var j=0;j<5;j++){
        let k=f32(j);
        let seed=hash21(vec2f(k,3.2));
        let dir=fxPolar(select(2.39996*k,0.29,j==0)+0.16*sin(t*1.3+k));
        let tangent=vec3f(dir.x,0,dir.y);
        let normal=vec3f(-dir.y,0,dir.x);
        let lift=0.5+0.5*sin(1.75*t-1.35*k);
        let size=select(0.61+0.095*seed,1.0,j==0);
        let axis=select(0.37+seed*0.23,-0.26,j==0);
        let start=tangent*select(0.018,0.0,j==0);
        var p=start;
        var heading=axis;
        for(var i=0;i<49;i++){
            let f=f32(i);
            let u=f/48.0;
            let bend=smoothstep(0.17+0.33*lift,1.09,u);
            heading+=0.002 + (0.153+0.38*u*u)*bend;
            let unit=fxPolar(heading+0.094*sin(5.24*u-1.95*t));
            let up=vec3f(0,1,0);
            let forward=up*unit.x+tangent*unit.y;
            let side=tangent*unit.x-up*unit.y;
            let next=p+forward*0.016*size;
            let cut=fxTrail(ro,rd,p,next);
            p=next;
            let width=(0.012-0.0077*u)*size;
            let surface=cut.z-sqrt(max(0.0,width*width-cut.x*cut.x));
            if cut.x<width && surface<depth {
                let shine=sqrt(max(0.0,1.0-cut.x*cut.x/(width*width)));
                col=mix(vec3f(0.043,0.22,0.12),grass,shine)+spore*0.62*u*u;
                depth=surface;
            }
            let sweep=sin(3.14159*u)*0.094*size*(0.61+0.39*lift);
            let wave=pow(0.5+0.5*cos(7.2*u-t*3.2-k),10.0);
            if cut.z<depth+0.021 {glow+=spore*wave*fxGlow(cut.x,width)*0.26;}
            if i%2==0 || u<0.09 || u>0.88 || cut.x>0.152 {continue;}
            for(var s=0;s<2;s++){
                let signS=select(1.0,-1.0,s==0);
                let v=side*(0.74+0.13*cos(4.5*u))+normal*0.81;
                let tip=p+sweep*(v*signS+forward*0.63);
                let blade=fxTrail(ro,rd,p,tip);
                let w=sweep*0.173*sin(blade.y*3.14);
                if blade.z<depth && blade.x<w {
                    let uv=blade.x/max(w,0.0001);
                    let healthy=mix(vec3f(0.043,0.29,0.15),vec3f(0.65,0.95,0.18),0.58*blade.y+0.42*lift);
                    let rib=fxGlow(uv,0.061);
                    col=healthy*(0.94-0.38*uv)+spore*(0.31*rib+0.28*wave);
                    depth=blade.z;
                }
                if blade.z<depth+0.02 {
                    glow+=grass*wave*fxGlow(blade.x,0.0036)*0.21;
                }
            }
        }
        let head=p-ro;
        let radius=0.017*size;
        let reach=fxBall(ro-p,rd,radius);
        if reach.x<reach.y && reach.x<depth {
            col=mix(spore,vec3f(1.0),0.54*max(0.0,dot(normalize(ro+rd*reach.x-p),normalize(vec3f(1,1,1)))));
            depth=reach.x;
        }
        if dot(head,rd)<depth+0.043 {glow+=spore*fxGlow(fxRay(head,rd),radius)*0.38;}
        for(var l=0;l<10;l++){
            let offset=f32(l);
            let age=fract(0.52*t+0.618*offset);
            let ray=fxPolar(offset*2.41+t*1.27);
            let point=head+vec3f(0.118*ray.x,0.153*size,0.118*ray.y)*age;
            if dot(point,rd)<depth {glow+=spore*fxStar(point,rd,0.0017)*sin(age*3.14159);}
        }
    }
    let floorDepth=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    if floorDepth>0.0 && floorDepth<depth {
        let pos=ro+floorDepth*rd;
        let q=fxFold(fxRotate(0.22*sin(1.7*t))*pos.xz,14.0);
        let f=clamp(q.x/0.262,0.0,1.0);
        let radius=0.027*sin(f*3.14159);
        let veins=abs(q.y);
        if veins<radius {
            let grain=pow(0.5+0.5*sin(212.0*q.x-239.0*veins),6.0);
            col+=grass*(0.41+0.16*grain)*sin(f*3.14)+spore*fxGlow(veins,0.0018)*0.27;
        }
        col+=grass*fxGlow(length(q.xy)-0.239,0.0023)*(0.44+0.31*sin(3.1*t+q.z));
    }
    return col+glow;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let delta=(dpdx(rd)+dpdy(rd))*0.253;
    return 0.5*(frond(ro,normalize(rd+delta),time)+frond(ro,normalize(rd-delta),time));
}
