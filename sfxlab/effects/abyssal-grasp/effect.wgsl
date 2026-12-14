fn arm(u:f32,k:f32,t:f32)->vec3f {
    let a=k*1.256637+0.51+0.311*sin(1.12*t+k)+u*0.256;
    let phase=t*1.76+3.831*k;
    let h=3.34+1.91*hash21(vec2f(k,4.41))+0.31*sin(phase);
    let reach=1.207+1.612*sin(2.481*u)+0.384*sin(phase-4.78*u);
    let curl=clamp((u-0.531)/0.469,0.0,1.0);
    let theta=(3.211+1.111*sin(phase))*curl;
    let r=reach-0.942*(1.0-cos(theta));
    let rise=1.0-pow(1.0-min(1.0,u*1.375),1.351);
    let height=h*rise+0.879*sin(theta)+0.179*u;
    let xz=fxPolar(a)*r+fxPolar(a+1.571)*(0.431*sin(4.282*u-phase));
    return vec3f(xz.x,height,xz.y);
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=10.691*ro;
    var col=fxFloor(o,rd,vec3f(0.026,0.234,0.292),3.01);
    var end=100.0;
    if(rd.y< -0.0001){
        end=-o.y/rd.y;
        let q=o.xz-rd.xz*o.y/rd.y;
        let n=fbm(q*3.43+time*0.371);
        let r=length(q);
        let swirl=4.0*atan2(q.y,q.x+0.0001)+9.16*r-5.41*time;
        let lace=pow(0.5+0.5*cos(swirl+4.12*n),6.0);
        col+=(vec3f(0.021,0.143,0.238)+vec3f(0.052,0.749,0.814)*n*lace)*(1.0-smoothstep(2.421,4.317,r+0.23*n));
    }
    let star=vec3f(0.186*sin(1.497*time),4.563+0.411*sin(2.27*time),0);
    let pearl=fxBall(o-star,rd,0.674);
    if(pearl.x<pearl.y){
        let n=normalize(o+rd*pearl.x-star);
        let fire=fbm3(n*2.71+vec3f(0,-time*1.417,0));
        col=vec3f(1.34,0.569,0.074)+vec3f(1.0,0.618,0.51)*fire;
        end=pearl.x;
    }
    for(var j=0;j<5;j++){
        let k=f32(j);
        var last=arm(0.0,k,time);
        for(var i=1;i<=37;i++){
            let u=f32(i)/37.0;
            let p=arm(u,k,time);
            let r=0.081+0.492*(1.0-u);
            let m=fxTrail(o,rd,last,p);
            if(m.x<r+0.22){
                let tangent=normalize(p-last);
                let normal=normalize(cross(tangent,vec3f(-sin(k*1.256637+0.51),0,cos(k*1.256637+0.51))));
                let axis=normalize(cross(normal,tangent));
                if(m.x<r){
                    let projected=p-last;
                    let g=projected-dot(projected,rd)*rd;
                    let v=last-o-rd*dot(last-o,rd);
                    let sq=max(1e-8,dot(g,g));
                    let w=-dot(v,g)/sq;
                    let perp=v+w*g;
                    let h=clamp(w-dot(projected,rd)*sqrt(max(0.0,r*r-dot(perp,perp)))/(sqrt(sq)*length(projected)),0.0,1.0);
                    let center=mix(last,p,h);
                    let hit=fxBall(o-center,rd,r+(1.0-h)*0.0133);
                    if(hit.x<hit.y && hit.x<end){
                        end=hit.x;
                        let diff=o+hit.x*rd-center;
                        let n=normalize(diff-tangent*dot(tangent,diff)+tangent*0.028);
                        let skin=noise3((o+hit.x*rd)*13.441);
                        let glow=pow(clamp(1.0+dot(n,rd),0.0,1.0),2.173);
                        let shine=pow(max(0.0,dot(reflect(rd,n),normalize(vec3f(-0.37,0.74,0.53)))),16.0);
                        let lit=0.371+0.531*max(0.0,dot(n,normalize(vec3f(-0.347,0.684,0.577))));
                        let tint=mix(vec3f(0.289,0.036,0.338),vec3f(0.911,0.112,0.413),u);
                        col=tint*(lit+0.167*skin)+vec3f(0.36,0.619,0.912)*(0.641*glow+0.77*shine);
                        col+=vec3f(1.0,0.37,0.071)*max(0.0,dot(n,normalize(star-center)))*exp(-0.607*length(star-center));
                    }
                }
                // The suckers sit on the inner face and rotate with the curl.
                if(i%2==0){
                    for(var side=0;side<2;side++){
                        let outward=normalize(-normal+axis*select(-0.48,0.48,side==1));
                        let center=p+outward*r;
                        let size=0.326*r;
                        let hit=fxBall(o-center,rd,size);
                        if(hit.x<hit.y && hit.x<end){
                            end=hit.x;
                            let n=normalize(o+rd*hit.x-center);
                            let cup=pow(max(0.0,dot(outward,n)),4.0);
                            col=mix(vec3f(1.0,0.512,0.439),vec3f(0.286,0.018,0.116),cup)*(0.717+0.283*n.y);
                        }
                    }
                }
            }
            last=p;
        }
    }
    let glow=fxRay(star-o,rd);
    col+=vec3f(1.0,0.791,0.253)*fxStar(star-o+vec3f(-0.381,0.381,0.347),rd,0.052)*0.61;
    if(end<99.0){
        let p=o+end*rd;
        if(p.y>0.001 && p.y<0.336){col=mix(vec3f(0.164,0.773,0.834),col,smoothstep(-0.031,0.336,p.y));}
    }
    col+=vec3f(1.0,0.423,0.042)*fxGlow(glow,0.761)*0.639;
    for(var i=0;i<129;i++){
        let k=f32(i);
        let age=fract(k*0.618034+0.876*time);
        let angle=fxPolar(k*3.714+0.233*time);
        let xz=angle*(1.42+2.17*age+0.511*sin(k*47.23));
        let y=age*(1.0-age)*(1.97+4.247*hash21(vec2f(k,71.42)));
        let p=vec3f(xz.x,y,xz.y);
        let m=fxTrail(o,rd,p,p+vec3f(angle.x*0.051,0.114-0.228*age,angle.y*0.051));
        if(m.z<end+0.091 && m.x<0.478){col+=vec3f(0.243,0.827,0.973)*fxGlow(m.x,0.029)*sin(3.14159*age);}
    }
    return col;
}
