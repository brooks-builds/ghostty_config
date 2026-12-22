vec3 black = vec3(0.);
vec3 purple = vec3(0.5, 0.2, 0.7);
vec3 red = vec3(0.9, 0.2, 0.5);

void apply(out vec4 fragColor, inout vec3 pixel, vec2 fragCoord) {
    vec3 originalColor = texture(iChannel0, fragCoord.xy / iResolution.xy).rgb;
    float threshold = 0.2;
    float smoothness = 0.2;
    pixel = mix(pixel, originalColor, smoothstep(threshold - smoothness, threshold + smoothness, length(originalColor)));
    fragColor = vec4(pixel, 1);
}

vec2 normalizeCoord(vec2 fragCoord) {
    vec2 st = fragCoord.xy / iResolution.xy;
    st.y = abs(1.0 - st.y);

    return st;
}

vec2 normalizeFullCoord(vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);
    st.x *= iResolution.x / iResolution.y;
    st = st * 2.0 - 1.0;
    st.x -= 0.5;
    return st;
}

vec2 mod289(vec2 x) {return x - floor(x * (1.0 / 289.0)) * 289.0;}
vec3 mod289(vec3 x) {return x - floor(x * (1.0 / 289.0)) * 289.0;}
vec3 permute(vec3 x) {return mod289(((x * 34.) + 1.) * x);}

//
// Description : GLSL 2D simplex noise function
//      Author : Ian McEwan, Ashima Arts
//  Maintainer : ijm
//     Lastmod : 20110822 (ijm)
//     License :
//  Copyright (C) 2011 Ashima Arts. All rights reserved.
//  Distributed under the MIT License. See LICENSE file.
//  https://github.com/ashima/webgl-noise
//
float simplexNoise(vec2 v) {

    // Precompute values for skewed triangular grid
    const vec4 C = vec4(0.211324865405187,
                        // (3.0-sqrt(3.0))/6.0
                        0.366025403784439,
                        // 0.5*(sqrt(3.0)-1.0)
                        -0.577350269189626,
                        // -1.0 + 2.0 * C.x
                        0.024390243902439);
                        // 1.0 / 41.0

    // First corner (x0)
    vec2 i  = floor(v + dot(v, C.yy));
    vec2 x0 = v - i + dot(i, C.xx);

    // Other two corners (x1, x2)
    vec2 i1 = vec2(0.0);
    i1 = (x0.x > x0.y)? vec2(1.0, 0.0):vec2(0.0, 1.0);
    vec2 x1 = x0.xy + C.xx - i1;
    vec2 x2 = x0.xy + C.zz;

    // Do some permutations to avoid
    // truncation effects in permutation
    i = mod289(i);
    vec3 p = permute(
            permute( i.y + vec3(0.0, i1.y, 1.0))
                + i.x + vec3(0.0, i1.x, 1.0 ));

    vec3 m = max(0.5 - vec3(
                        dot(x0,x0),
                        dot(x1,x1),
                        dot(x2,x2)
                        ), 0.0);

    m = m*m ;
    m = m*m ;

    // Gradients:
    //  41 pts uniformly over a line, mapped onto a diamond
    //  The ring size 17*17 = 289 is close to a multiple
    //      of 41 (41*7 = 287)

    vec3 x = 2.0 * fract(p * C.www) - 1.0;
    vec3 h = abs(x) - 0.5;
    vec3 ox = floor(x + 0.5);
    vec3 a0 = x - ox;

    // Normalise gradients implicitly by scaling m
    // Approximation of: m *= inversesqrt(a0*a0 + h*h);
    m *= 1.79284291400159 - 0.85373472095314 * (a0*a0+h*h);

    // Compute final noise value at P
    vec3 g = vec3(0.0);
    g.x  = a0.x  * x0.x  + h.x  * x0.y;
    g.yz = a0.yz * vec2(x1.x,x2.x) + h.yz * vec2(x1.y,x2.y);
    return 130.0 * dot(m, g);
}

void mainImage(out vec4 fragColor, vec2 fragCoord) {
    vec3 pixel = black;

    vec2 st = normalizeCoord(fragCoord);
    st.x *= iResolution.x / iResolution.y;

    vec2 cursor = normalizeCoord(iCurrentCursor.xy);

    const int cellCount = 5;
    vec2 cellPositions[cellCount];
    cellPositions[0] = vec2(sin(simplexNoise(st) * 50. + iTime), cos(simplexNoise(st + 10.) * 10. + iTime));
    cellPositions[1] = vec2(sin(simplexNoise(st) + 100. + iTime), cos(simplexNoise(st + 15.) + 10. + iTime));
    cellPositions[2] = vec2(sin(simplexNoise(st) * 90. + iTime), cos(simplexNoise(st + 20.) * 50. + iTime));
    cellPositions[3] = vec2(sin(simplexNoise(st) / 90. + iTime), cos(simplexNoise(st + 25.) / 10. + iTime));
    cellPositions[4] = cursor;

    float minimumDistance = 1.0;
    float maximumDistance = 0.0;
    for(int i = 0; i < cellCount; i++) {
        float distance = distance(st, cellPositions[i]);
        minimumDistance = min(minimumDistance, distance);
        maximumDistance = max(maximumDistance, distance);
    }

    pixel = mix(pixel, purple, minimumDistance + maximumDistance / 2.);
    pixel = mix(pixel, red, minimumDistance / maximumDistance);

    apply(fragColor, pixel, fragCoord); 
}
