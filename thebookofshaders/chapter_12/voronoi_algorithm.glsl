// Colors
#define PI 3.14159265359
#define TWO_PI 6.28318530718
const vec3 black = vec3(0.);
const vec3 purple = vec3(0.5, 0.2, 0.7);
const vec3 red = vec3(0.9, 0.2, 0.5);

// helper functions
void apply(out vec4 fragColor, inout vec3 pixel, vec2 fragCoord) {
    vec3 originalColor = texture(iChannel0, fragCoord.xy / iResolution.xy).rgb;
    float threshold = 0.1;
    float smoothness = 0.4;
    pixel = mix(pixel, originalColor, smoothstep(threshold - smoothness, threshold + smoothness, length(originalColor)));
    fragColor = vec4(pixel, 1);
}

vec2 normalizeCoord(vec2 fragCoord) {
    vec2 st = fragCoord / iResolution.yy;
    st.y = abs(1.0 - st.y);

    return st;
}

vec2 normalizeFullCoord(vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);
    st = st * 2.0 - 1.0;
    st.x -= 0.5;
    return st;
}

// random functions
vec2 rand2(vec2 st) {
    return fract(sin(vec2(dot(st, vec2(127.1,311.7)), dot(st, vec2(269.5,183.3)))) * 43758.5453);
}

float rand2d(vec2 st) {
    return fract(sin(dot(st, vec2(12.9898, 78.233))) * 43758.5453123);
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
float plot(vec2 st, float pct, vec2 smoothness) {
    return smoothstep(pct - smoothness[0], pct, st.y)
        - smoothstep(pct, pct + smoothness[1], st.y);
}

// main code
void mainImage1(out vec4 fragColor, vec2 fragCoord) {
    vec3 pixel = black;
    vec2 st = normalizeCoord(fragCoord);
    st.x *= iResolution.x / iResolution.y;
    float scale = 20.;
    st = st * scale + vec2(iTime, 0.0) * 0.1;
    vec2 ist = floor(st);
    vec2 fst = fract(st);

    float minDistance = 1.;
    vec2 minPosition = vec2(0.0);
    for (int y = -1; y <= 1; y++) {
        for(int x = -1; x <= 1; x++) {
            vec2 neighbor = vec2(float(x), float(y));
            vec2 neighborPoint = rand2(neighbor + ist);
            float dist = length(neighbor + neighborPoint - fst);

            if (dist < minDistance) {
                minDistance = dist;
                minPosition = neighborPoint;
            }
            
        }
    }

    pixel += smoothstep(1.9, -3.8,minDistance) * 3.9;
    // pixel += 1. - step(0.02, minDistance);

    apply(fragColor, pixel, fragCoord); 
}

void mainImage(out vec4 fragColor, vec2 fragCoord) {
    vec3 pixel = black;
    vec2 st = normalizeCoord(fragCoord);
    float scale = 80.;
    st *= scale;
    vec2 ist = floor(st);
    vec2 fst = fract(st);
    float time = iTime - iTimeFocus;

    float minDistance = scale;
    vec2 minDelta;
    vec2 oneDirection;
    for(int y = -1; y <= 1; y++) {
        for(int x = -1; x <= 1; x++) {
            vec2 direction = vec2(float(x), float(y)); // up up-right, right, down-right, etc
            vec2 position = rand2(ist + direction); // ours or neighbors position
            position = sin(position * TWO_PI + time) * 0.5 + 0.5;
            vec2 delta = position + direction - fst;
            float dist = dot(delta, delta); // equivalent to length(delta)

            if (dist < minDistance) {
                minDistance = dist;
                minDelta= delta;
                oneDirection = direction;
            }
        }
    }

    for(int y = -2; y <= 2; y++) {
        for(int x = -2; x <= 2; x++) {
            vec2 distance = vec2(float(x), float(y)) + oneDirection;
            vec2 position = rand2(ist + distance);
            position = sin(position * TWO_PI + time) * 0.5 + 0.5;
            vec2 delta = position + distance - fst;
            vec2 deltaDiff = minDelta - delta;
            float dist = dot(deltaDiff, deltaDiff);
            if (dist > 0.00001) {
                minDistance = min(minDistance, dot((minDelta + delta) * 0.5, normalize(delta - minDelta)));
            }
        }
    }

    // circles / targets inside each cell
    float isolines = (sin(minDistance * (scale * 8.)) * 0.5 + 0.5) * minDistance;
    pixel = vec3(isolines);

    // dot in the center of each cell
    float centerSize = 0.02;
    float smoothness = 0.001;
    pixel = mix(purple, pixel, smoothstep(centerSize - smoothness, centerSize + smoothness, minDistance));
    float minDeltaDistance = length(minDelta);
    float borderSize = 0.12;
    pixel = mix(red, pixel, smoothstep(0.0, borderSize, minDeltaDistance));
    pixel += red * (1. - smoothstep(0., borderSize / 12., minDeltaDistance));
    // pixel += 1. - step(0.02, minDistance);
    // pixel.r += step(0.99, fst.x) - step(fst.x, 0.01);
    // pixel.r += step(0.99, fst.y) - step(fst.y, 0.01);


    apply(fragColor, pixel, fragCoord); 
}
