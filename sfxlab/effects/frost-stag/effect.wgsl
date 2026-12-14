fn pod(p:vec3f,r:vec3f)->f32 {
    return (length(p/r)-1.0)*min(r.x,min(r.y,r.z));
}
fn bone(p:vec3f,a:vec3f,b:vec3f,r:f32,s:f32)->f32 {
    let h=clamp(dot(p-a,b-a)/dot(b-a,b-a),0.0,1.0);
    return length(p-mix(a,b,h))-mix(r,s,h);
}
fn blend(a:f32,b:f32)->f32 {
    let f=max(0.0,0.17-abs(a-b));
    return min(a,b)-f*f*1.471;
}
fn stag(p:vec3f,t:f32)->vec2f {
    let q=vec3f(p.xy,abs(p.z));
    let trunk=pod(p-vec3f(-0.224,2.52,0),vec3f(1.633,0.694,0.579));
    let chest=pod(p-vec3f(0.843,2.624,0),vec3f(0.721,0.812,0.618));
    let hip=pod(p-vec3f(-1.338,2.488,0),vec3f(0.747,0.863,0.612));
    let neck=bone(p,vec3f(0.814,2.856,0),vec3f(1.519,4.24,0),0.575,0.293);
    let skull=pod(p-vec3f(1.714,4.358,0),vec3f(0.573,0.469,0.412));
    let snout=bone(p,vec3f(1.792,4.29,0),vec3f(2.351,4.026,0),0.378,0.201);
    let tail=bone(p,vec3f(-1.843,2.683,0.0),vec3f(-2.463,2.933+0.191*sin(4.17*t),0.0),0.211,0.061);
    let ear=bone(q,vec3f(1.497,4.54,0.31),vec3f(1.121,4.873,0.733),0.153,0.035);
    var d=blend(blend(blend(trunk,chest),blend(hip,tail)),blend(neck,blend(skull,snout)));
    d=min(d,ear);
    let phase=3.48*t+select(3.14159,0.0,p.z>0.0);
    var gold=10.0;
    for(var i=0;i<2;i++){
        let fore=i==0;
        let a=phase+3.14159*f32(i);
        let lift=max(0.0,sin(a));
        let x=select(-1.351,0.892,fore);
        let hipJoint=vec3f(x,2.524,0.394);
        let knee=vec3f(x+select(0.271,-0.13,fore)+0.31*cos(a),1.346+0.379*lift,0.428);
        let ankle=vec3f(x+select(-0.264,0.127,fore)+0.701*cos(a),0.382+0.618*lift,0.437);
        let hoof=ankle+vec3f(0.096,-0.251,0);
        d=blend(d,bone(q,hipJoint,knee,select(0.378,0.269,fore),0.137));
        d=blend(d,bone(q,knee,ankle,0.117,0.081));
        gold=min(gold,bone(q,ankle,hoof,0.081,0.133));
    }
    let eye=length(q-vec3f(1.949,4.433,0.359))-0.089;
    let nose=pod(p-vec3f(2.486,4.078,0),vec3f(0.132,0.112,0.183));
    let root=vec3f(1.63,4.623,0.179);
    let fork=vec3f(0.933,5.336,0.74);
    let branch=vec3f(-0.061,5.68,1.253);
    gold=min(gold,bone(q,root,fork,0.132,0.091));
    gold=min(gold,bone(q,fork,branch,0.091,0.057));
    gold=min(gold,bone(q,branch,vec3f(-0.289,6.303,1.51),0.073,0.029));
    gold=min(gold,bone(q,fork,vec3f(1.051,6.237,0.919),0.097,0.029));
    gold=min(gold,bone(q,mix(fork,branch,0.55),vec3f(0.511,6.596,1.218),0.087,0.029));
    gold=min(gold,bone(q,mix(root,fork,0.55),vec3f(1.543,5.791,0.624),0.083,0.029));
    var hit=vec2f(d,1.0);
    if(gold<hit.x){hit=vec2f(gold,2.0);}
    if(min(eye,nose)<hit.x){hit=vec2f(min(eye,nose),3.0);}
    return hit;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let a=-0.511+0.218*cos(time*1.14);
    let xz=fxRotate(a)*ro.xz;
    let dir=fxRotate(a)*rd.xz;
    let o=vec3f(xz.x,ro.y,xz.y)*10.218;
    let d=vec3f(dir.x,rd.y,dir.y);
    var col=fxFloor(o,d,vec3f(0.059,0.179,0.362),3.31);
    if(d.y< -0.0001){
        let p=o.xz-d.xz*o.y/d.y;
        let q=fxFold(fxRotate(time*0.27)*p,12.0);
        let r=length(p);
        let run=fxGlow(r-2.974,0.021)+fxGlow(r-2.641,0.018);
        let diamond=abs(q.x-2.802)+abs(q.y);
        let flake=fxGlow(diamond-0.231,0.019);
        col+=vec3f(0.181,0.698,0.936)*(0.64*run+flake+0.177*exp(-0.33*r*r));
    }
    let box=boxRange(o,d,vec3f(-2.74,0,-1.641),vec3f(2.774,6.826,1.641));
    var s=box.x;
    var end=99.0;
    for(var i=0;i<127 && s<box.y;i++){
        let p=o+d*s;
        let h=stag(p,time);
        if(h.x<0.0026){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*stag(p+e.xyy,time).x+e.yxy*stag(p+e.yxy,time).x+
                e.yyx*stag(p+e.yyx,time).x+e.xxx*stag(p+e.xxx,time).x);
            let rim=pow(clamp(1.0+dot(d,n),0.0,1.0),1.876);
            let light=max(0.0,dot(n,normalize(vec3f(0.52,0.68,0.418))));
            let ice=fbm3(p*vec3f(3.27,1.37,3.9)+vec3f(0,0.417*time,0));
            let veins=exp(-44.0*abs(ice-0.616));
            col=mix(vec3f(0.043,0.117,0.363),vec3f(0.278,0.773,0.897),0.537*light+0.7*ice);
            col+=vec3f(0.497,0.958,1.0)*(rim+0.43*veins+0.463*exp(-21.0*abs(reflect(d,n).y-0.354)));
            if(h.y>1.5){col=fxBrass(n,d,vec3f(1.0,0.723,0.312));}
            if(h.y>2.5){
                let shine=pow(max(0.0,dot(reflect(d,n),normalize(vec3f(0.63,0.713,0.44)))),9.0);
                col=vec3f(0.019,0.032,0.062)+vec3f(0.72,0.944,1.0)*(shine+0.31*pow(light,9.0));
            }
            break;
        }
        s+=0.79*h.x;
    }
    for(var i=0;i<145;i++){
        let k=f32(i);
        let age=fract(k*0.618034+time*0.276);
        let side=select(-1.0,1.0,i%2==0);
        let p=vec3f(1.19-4.611*age+0.681*sin(13.87*k),6.161-4.54*age*age+0.326*sin(13.71*k),side*(1.11+0.691*cos(3.127*k)));
        let delta=p-o;
        let gap=fxRay(delta,d);
        if(gap<0.724 && dot(delta,d)<end){
            let shine=select(fxGlow(gap,0.022),fxStar(delta,d,0.029),i%8==0);
            col+=mix(vec3f(1.0,0.704,0.343),vec3f(0.347,0.817,1.0),age)*sin(age*3.14159)*shine;
        }
    }
    let tips=array<vec3f,4>(vec3f(-0.289,6.303,1.51),vec3f(1.051,6.237,0.919),vec3f(0.511,6.596,1.218),vec3f(1.543,5.791,0.624));
    for(var j=0;j<8;j++){
        let v=tips[j%4]*vec3f(1,1,select(-1.0,1.0,j<4));
        let pulse=0.47+0.27*sin(time*3.18+f32(j));
        col+=vec3f(1.0,0.737,0.327)*pulse*fxStar(v-o,d,0.033);
    }
    return col;
}
