fn coat(s: Skin) -> vec4f {
    if s.k <= 0.0 { return vec4f(s.lit, 1.0); }

    // Keep the strata on each moving piece. Distinct cuts of timber expose
    // different parts of the same rock when the stone reaches them.
    let cut = s.paint.w * vec3f(1.37, 2.43, 3.89);
    let q = s.local * 1.62 + vec3f(0.57, 0.38, 0.26) + cut;
    let nx = tile(q.zy);
    let ny = tile(q.xz);
    let nz = tile(q.xy);
    let n2 = s.n * s.n;
    let w = n2 * n2 / dot(n2, n2);
    let rock = nx.rg * w.x + ny.rg * w.y + nz.rg * w.z;
    let crack = smoothstep(0.06, 0.84, rock.g);

    // The blue and alpha channels store signed relief slopes in each plane.
    let dx = nx.ba * 2.0 - 1.0;
    let dy = ny.ba * 2.0 - 1.0;
    let dz = nz.ba * 2.0 - 1.0;
    let slope = vec3f(0.0, dx.y, dx.x) * w.x + vec3f(dy.x, 0.0, dy.y) * w.y
              + vec3f(dz.x, dz.y, 0.0) * w.z;
    let n = normalize(s.n + (slope - s.n * dot(s.n, slope)) * 0.94);

    // Cool slate, pale sediment and small, bright lips on broken grain.
    let strata = smoothstep(0.25, 0.78, rock.r);
    var albedo = mix(vec3f(0.15, 0.19, 0.23), vec3f(0.57, 0.59, 0.57), strata);
    albedo += vec3f(0.27, 0.24, 0.18) * smoothstep(0.69, 0.88, rock.r);
    let key = normalize(vec3f(-0.641, 0.904, 0.351));
    let back = normalize(vec3f(0.24, 0.44, -0.92));
    let rim = pow(1.0 - saturate(dot(s.n, s.v)), 3.0);
    let ambient = mix(vec3f(0.095, 0.087, 0.085), vec3f(0.29, 0.36, 0.46), n.y * 0.5 + 0.5);
    let light = ambient + vec3f(0.95, 0.87, 0.73) * saturate(dot(n, key))
              + vec3f(0.20, 0.33, 0.46) * saturate(dot(n, back));
    let sheen = pow(saturate(dot(reflect(-key, n), s.v)), 12.0);
    let rimLight = vec3f(0.11, 0.17, 0.25) * rim * (0.25 + saturate(dot(n, back)));
    var slate = albedo * light + sheen * vec3f(0.057, 0.060, 0.067) + rimLight;
    slate *= 1.0 - 0.91 * crack;

    // The advancing mineral front runs into the capillaries before the bulk.
    // Past the crown the whole surface settles into unlit, recessed fissures.
    let crown = max(1.97, joint(3).y + 0.38);
    let height = mix(-0.18, crown, s.k);
    let fold = sin(dot(s.p, vec3f(16.0, 5.0, 8.0))) + 0.55 * sin(dot(s.p, vec3f(27.0, -7.0, -41.0)));
    let depth = height - s.p.y + 0.045 * fold + 0.135 * (rock.r - 0.5);
    let seam = depth + 0.047 * crack;
    let coverage = max(smoothstep(-0.017, 0.024, seam), smoothstep(0.96, 1.0, s.k));
    let line = 1.0 - smoothstep(0.002, 0.023, abs(seam));
    let veins = crack * (1.0 - smoothstep(0.015, 0.155, abs(depth)));
    let aura = 1.0 - smoothstep(0.0, 0.11, abs(depth));
    let pulse = smoothstep(0.0, 0.085, s.k) * (1.0 - smoothstep(0.905, 1.0, s.k));
    let gold = vec3f(2.7, 1.19, 0.31) * (line + 0.85 * veins) + vec3f(0.46, 0.14, 0.028) * aura;
    return vec4f(mix(s.lit, slate, coverage) + gold * pulse, 1.0);
}
