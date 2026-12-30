// Power Mode shader
//
// Inspired by https://marketplace.visualstudio.com/items?itemName=hoovercj.vscode-power-mode
// Learned how to do motion from https://api.arcade.academy/en/latest/tutorials/shader_toy_particles/index.html#
//
// Meant to be used with Ghostty
//
// When the cursor moves, display an explosion where the cursor was over the existing text
//
// TODO:
// - [ ] Learn how to make an explosion

// constants

// constants
#define PI 3.14159265359
#define TWO_PI 6.28318530718
const vec3 black = vec3(0.);
const vec3 purple = vec3(0.5, 0.2, 0.7);
const vec3 red = vec3(0.9, 0.2, 0.5);
const float MAX_BRIGHTNESS = 0.005;

// helper functions
vec3 keepOriginal(vec3 pixel, vec2 fragCoord) {
    vec3 originalColor = texture(iChannel0, fragCoord.xy / iResolution.xy).rgb;
    float threshold = 0.2;
    float smoothness = 0.2;
    float howSimilar = smoothstep(threshold - smoothness, threshold + smoothness, length(originalColor));
    pixel = mix(pixel, originalColor, howSimilar);

    return pixel;
}

vec2 normalizeCoord(vec2 fragCoord) {
    vec2 st = fragCoord.xy / iResolution.xy;
    st.y = abs(1.0 - st.y);

    return st;
}

vec2 normalizeFullCoord(vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);
    st = st * 2.0 - 1.0;
    st.x -= 0.5;
    return st;
}

float cubicHermineCurve(float x) {
    return 3. * pow(x, 2.) - 2. * pow(x, 3.);
}

// color functions

vec3 rgb2hsv(vec3 color) {
    vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
    vec4 p = mix(vec4(color.bg, k.wz), vec4(color.gb, k.xy), step(color.b, color.g));
    vec4 q = mix(vec4(p.xyw, color.r), vec4(color.r, p.yzx), step(p.x, color.r));
    float d = q.x - min(q.w, q.y);
    float e = 1.0e-10;

    return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 color) {
    vec3 rgb = clamp(abs(mod(color.x * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
    rgb = rgb * rgb * (3.0 - 2.0 * rgb);

    return color.z * mix(vec3(1.0), rgb, color.y);
}
   
// random functions
float rand(float x) {
    return fract(sin(x) * 100000.0);
}

vec2 rand2(vec2 st) {
    return fract(sin(vec2(dot(st, vec2(127.1,311.7)), dot(st, vec2(269.5,183.3)))) * 43758.5453);
}

float rand2d(vec2 st) {
    return fract(sin(dot(st, vec2(12.9898, 78.233))) * 43758.5453123);
}

vec2 randCircular(float x) {
    float randomAngle = fract(sin(x * 674.3) * 453.2) * TWO_PI;
    float randomDistance = fract(sin((x + randomAngle) * 724.3) * 341.2);
    return vec2(sin(randomAngle), cos(randomAngle)) * randomDistance;
}

vec3 randHsv(vec2 x) {
    vec2 random = rand2(x);
    vec3 hsv = vec3(random, 1.0);
    return hsv;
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

float noise(float x) {
    float i = floor(x);
    float f = fract(x);
    return mix(rand(i), rand(i + 1.), pow(f, 2.0) * (3.0 - 2.0 * f));
}

// 
// Based on Morgan McGuire @morgan3d
// https://www.shadertoy.com/view/4dS3Wd
float noise2d (in vec2 st) {
    vec2 i = floor(st);
    vec2 f = fract(st);

    // Four corners in 2D of a tile
    float a = rand2d(i);
    float b = rand2d(i + vec2(1.0, 0.0));
    float c = rand2d(i + vec2(0.0, 1.0));
    float d = rand2d(i + vec2(1.0, 1.0));

    vec2 u = f * f * (3.0 - 2.0 * f);

    return mix(a, b, u.x) +
            (c - a)* u.y * (1.0 - u.x) +
            (d - b) * u.x * u.y;
}

// plot function
float plot(float y, float pct) {
    float smoothness = 0.01;
    return smoothstep(pct - smoothness, pct, y)
        - smoothstep(pct, pct + smoothness, y);
}

float grid_lines(vec2 st, float width) {
    return step(-width, st.y) - step(width, st.y) +
           step(-width, st.x) - step(width, st.x);
}

// fractal brownian motion
float fbm(vec2 st) {
    const int octaves = 6;
    float value = 0.0;
    float amplitude = 0.5;
    float lacunarity = 2.;
    float gain = 0.5;

    for(int i = 0; i < octaves; i++) {
        value += amplitude * noise2d(st); // normal
        st *= lacunarity;
        amplitude *= gain;
    }

    return value;
}

float fbmWithTurbulence(vec2 st) {
    const int octaves = 6;
    float value = 0.0;
    float amplitude = 0.5;
    float lacunarity = 2.;
    float gain = 0.5;

    for(int i = 0; i < octaves; i++) {
        value += amplitude * abs(simplexNoise(st));
        st *= lacunarity;
        amplitude *= gain;
    }

    return value;
}

float ridge(float n, float offset) {
    n = abs(n);
    n = offset - n;
    n = pow(n, 2.);

    return n;
}

float fbmWithRidges(vec2 st) {
    const int octaves = 6;
    float value = 0.0;
    float amplitude = 0.5;
    float lacunarity = 4.;
    float gain = 0.5;
    float offset = 0.9;
    float frequency = 1.;
    float previousOctave = 1.0;

    for(int i = 0; i < octaves; i++) {
        float noise = simplexNoise(st * frequency);
        float octave = ridge(noise, offset);
        value += octave * amplitude;
        value += octave * amplitude * previousOctave;
        previousOctave = octave;
        frequency *= lacunarity;
        amplitude *= gain;
    }

    return value;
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
    vec2 st = normalizeCoord(fragCoord);
    // st.x *= iResolution.x / iResolution.y;
    float scale = 1.;
    st *= scale;
    vec2 ist = floor(st);
    vec2 fst = fract(st);
    vec2 cursor = normalizeCoord(iCurrentCursor.xy);
    float time = iTime - iTimeCursorChange;

    pixel = keepOriginal(pixel, fragCoord);

    if(time < 0.2) {
        vec2 startingPosition = cursor;
        vec2 stPos = st - startingPosition;
        const int particleCount = 50;
        float maxParticleDistance = 0.2;
        float particleSize = 0.002;

        for (int i = 0; i < particleCount; i++) {
            vec2 direction = randCircular(i);
            vec2 currentPosition = direction * maxParticleDistance * time;
            float dist = length(stPos - currentPosition);
            float smoothness = 0.001;

            if (dist < maxParticleDistance) {
                vec3 hsv = randHsv(direction);
                hsv[2] = 1. - smoothstep(0.0, 0.3, time);
                float inCircle = circle(stPos, currentPosition, particleSize, smoothness);
                pixel = mix(pixel, hsv2rgb(hsv), inCircle);
            }
        }
    }

    fragColor = vec4(pixel, 1.0);
}

