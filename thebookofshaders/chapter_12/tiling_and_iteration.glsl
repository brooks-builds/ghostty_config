//Constants
#define PI 3.14159265359
#define TWO_PI 6.28318530718
const vec3 black = vec3(0.);
const vec3 purple = vec3(0.5, 0.2, 0.7);
const vec3 red = vec3(0.9, 0.2, 0.5);

// helper functions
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

// random functions
vec2 rand2(vec2 st) {
    return fract(sin(vec2(dot(st, vec2(127.1,311.7)), dot(st, vec2(269.5,183.3)))) * 43758.5453);
}

// noise functions
// Description : GLSL 2D simplex noise function
//      Author : Ian McEwan, Ashima Arts
//  Maintainer : ijm
//     Lastmod : 20110822 (ijm)
//     License :
//  Copyright (C) 2011 Ashima Arts. All rights reserved.
//  Distributed under the MIT License. See LICENSE file.
//  https://github.com/ashima/webgl-noise
//
vec2 mod289(vec2 x) {return x - floor(x * (1.0 / 289.0)) * 289.0;}
vec3 mod289(vec3 x) {return x - floor(x * (1.0 / 289.0)) * 289.0;}
vec3 permute(vec3 x) {return mod289(((x * 34.) + 1.) * x);}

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

// shapes
float circle(vec2 st, vec2 location, float radius, float smoothness) {
    vec2 translation = st - location;
    float distance = length(translation);
    float outside = smoothstep(radius - smoothness, radius + smoothness, distance);
    float inside = 1.0 - outside;
    return inside;
}

// main code
void mainImage(out vec4 fragColor, vec2 fragCoord) {
    vec3 pixel = black;

    vec2 cursor = normalizeCoord(iCurrentCursor.xy);

    vec2 st = normalizeCoord(fragCoord);
    st.x *= iResolution.x / iResolution.y;
    float scale = 5.;
    st *= scale;
    vec2 ist = floor(st);
    vec2 fst = fract(st);

    float minDistance = 1.;
    for(int y = -1; y <= 1; y++) {
        for(int x = -1; x <= 1; x++) {
            vec2 neighborIndex = vec2(float(x), float(y));
            vec2 neighborPoint = rand2(ist + neighborIndex);
            // neighborPoint = (cos(neighborPoint * TWO_PI + iTime) * 0.5 + 0.5);
            float dist = length(neighborIndex + neighborPoint - fst);
            minDistance = min(minDistance, dist);
        }
    }

    pixel += minDistance;
    pixel += 1. - step(0.02, minDistance);
    // pixel.r += step(0.98, fst.x) + step(0.98, fst.y);
    // pixel -= step(0.7, abs(sin(minDistance * 27.)));


    apply(fragColor, pixel, fragCoord); 
}
