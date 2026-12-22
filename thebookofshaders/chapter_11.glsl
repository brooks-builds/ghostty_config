#define PI 3.14159265359
#define TWO_PI 6.28318530718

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
float bookSimplexNoise(vec2 v) {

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

vec2 rand2(vec2 st) {
    st.x = dot(st, vec2(127.1, 311.7));
    st.y = dot(st, vec2(269.5, 183.3));

    return -1.0 + 2.0 * fract(sin(st) * 43758.5453123);
}

// Use this as better than smoothstep if we're working with normalized x
vec2 cubicHermineCurve(vec2 x) {
    return x * x * (3.0 - 2.0 * x);
}

float cubicHermineCurve(float x) {
    return 3. * pow(x, 2.) - 2. * pow(x, 3.);
}

float quinticInterpolationCurve(float x) {
    return 6. * pow(x, 5.) - 15. * pow(x, 4.) + 10. * pow(x, 3.);
}

float gradientNoise(vec2 st) {
    vec2 i = floor(st);
    vec2 f = fract(st);
    vec2 u = cubicHermineCurve(f);

    return mix( mix( dot( rand2(i + vec2(0.0)      ), f - vec2(0.0)      ),
                     dot( rand2(i + vec2(1.0, 0.0) ), f - vec2(1.0, 0.0) ), u.x),
                mix( dot( rand2(i + vec2(0.0, 1.0) ), f - vec2(0.0, 1.0) ),
                     dot( rand2(i + vec2(1.0)      ), f - vec2(1.)       ), u.x), u.y);
}

void apply(out vec4 fragColor, inout vec3 pixel, vec2 fragCoord) {
    vec3 originalColor = texture(iChannel0, fragCoord.xy / iResolution.xy).rgb;
    float threshold = 0.2;
    float smoothness = 0.2;
    pixel = mix(pixel, originalColor, smoothstep(threshold - smoothness, threshold + smoothness, length(originalColor)));
    fragColor = vec4(pixel, 1);
}

float plot(vec2 st, float pct, vec2 smoothness) {
    return smoothstep(pct - smoothness[0], pct, st.y)
        - smoothstep(pct, pct + smoothness[1], st.y);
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

float rand(float x) {
    return abs(fract(sin(x) * 100000.0));
}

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

float noise(float x) {
    float i = floor(x);
    float f = fract(x);
    return mix(rand(i), rand(i + 1.), pow(f, 2.0) * (3.0 - 2.0 * f));
}

// !5 -> 5 * 4 * 3 * 2
float factorial(int x) {
    x = clamp(x, 0, 34);
    float result = x;
    for(int i = x - 1; i > 1; i--) {
        result *= i;
    }

    return float(x);
}

float rand2d(vec2 st) {
    return fract(sin(dot(st, vec2(12.9898, 78.233))) * 43758.5453123);
}

float noise2d(vec2 st) {
    vec2 i = floor(st);
    vec2 f = fract(st);
    vec2 u = cubicHermineCurve(f);

    return mix( mix( rand2d(i + vec2(0.0, 0.0) ),
                     rand2d(i + vec2(1.0, 0.0) ), u.x),
                mix( rand2d(i + vec2(0.0, 1.0) ),
                     rand2d(i + vec2(1.0, 1.0) ), u.x), u.y);
}

float bookNoise(in vec2 st) {
    vec2 i = floor(st);
    vec2 f = fract(st);

    // Four corners in 2D of a tile
    float a = rand2d(i);
    float b = rand2d(i + vec2(1.0, 0.0));
    float c = rand2d(i + vec2(0.0, 1.0));
    float d = rand2d(i + vec2(1.0, 1.0));

    // Smooth Interpolation

    // Cubic Hermine Curve.  Same as SmoothStep()
    vec2 u = f*f*(3.-2.0*f);
    // u = smoothstep(0.,1.,f);

    // Mix 4 coorners percentages
    return mix(a, b, u.x) +
            (c - a)* u.y * (1.0 - u.x) +
            (d - b) * u.x * u.y;
}

float shapeDistanceField(vec2 position, int cornerCount, vec2 st) {
    st -= position;
    float angle = atan(st.x, st.y) + PI;
    float radius = TWO_PI / float(cornerCount);
    float distance = cos(floor(0.5 + angle / radius) * radius - angle) * length(st);

    return distance;
}

float shapeDistanceFieldRandom(vec2 position, int cornerCount, vec2 st) {
    st -= position;
    float angle = atan(st.x, st.y) + PI;
    float radius = TWO_PI / float(cornerCount);
    float noise = gradientNoise(st);
    float distance = cos(floor(0.5 + angle / radius) * radius - angle) * noise;

    return distance;
}

float insideShape(vec2 position, int cornerCount, vec2 st, float size, float smoothness) {
    return 1.0 - smoothstep(size - smoothness, size + smoothness, shapeDistanceField(position, cornerCount, st));
}

float insideShapeRandom(vec2 position, int cornerCount, vec2 st, float size, float smoothness) {
    return 1.0 - smoothstep(size - smoothness, size + smoothness, shapeDistanceFieldRandom(position, cornerCount, st));
}

vec2 bookRand2(vec2 st){
    st = vec2( dot(st,vec2(127.1,311.7)),
              dot(st,vec2(269.5,183.3)) );
    return -1.0 + 2.0*fract(sin(st)*43758.5453123);
}

float bookGradientNoise(vec2 st) {
    vec2 i = floor(st);
    vec2 f = fract(st);

    vec2 u = f*f*(3.0-2.0*f);

    return mix( mix( dot( rand2(i + vec2(0.0,0.0) ), f - vec2(0.0,0.0) ),
                     dot( rand2(i + vec2(1.0,0.0) ), f - vec2(1.0,0.0) ), u.x),
                mix( dot( rand2(i + vec2(0.0,1.0) ), f - vec2(0.0,1.0) ),
                     dot( rand2(i + vec2(1.0,1.0) ), f - vec2(1.0,1.0) ), u.x), u.y);
}

mat2 rotate2d(float angle) {
    return mat2(cos(angle), -sin(angle),
                sin(angle), cos(angle));
}

// colors
vec3 black = vec3(0.05);
vec3 white = vec3(0.9);
vec3 red = vec3(1.0, 0.0, 0.0);
vec3 green = vec3(0.0, 1.0, 0.0);
vec3 purple = vec3(1.0, 0.0, 1.0);

// subsections
vec3 plot(vec3 pixel, vec2 fractCoord) {
    vec2 st = normalizeFullCoord(fractCoord);
    st *= 2.0;
    st.x += iTime * 0.25;
    float i = floor(st.x);
    float f = fract(st.x);
    float y = rand(i);
    y = mix(rand(i), rand(i + 1.0), f);
    y = mix(rand(i), rand(i + 1.0), smoothstep(0.1, 1., f ));
    float y2 = mix(rand(i), rand(i + 1.0), pow(f, 2.0) * (3.0 - 2.0 * f));
    float y3 = mix(rand(i + 2.), rand(i + 3.0), pow(f, 2.2) * (3.0 - 2.0 * f));
    vec3 color = vec3(
            radians(abs(sin(iTime * 0.01) * 280.)),
            abs(cos(y + (iTime * 0.2))),
            abs(sin(y2 + (iTime * 0.2)) * 0.5 + 0.5)
        );
    // pixel = mix(pixel, white, plot(st, i));
    // pixel = mix(pixel, white, plot(st, f));
    // pixel = mix(pixel, hsv2rgb(color), plot(st, y3, vec2(0., .5)));
    // pixel = mix(pixel, white, plot(st, noise(st.x), vec2(0.01)));
    // pixel = mix(pixel, red, plot(st, rand(st.x), vec2(0.01)));
    float random = noise(st.x);
    pixel = mix(pixel, purple, plot(st, random, vec2(noise(random))));
    pixel = mix(pixel, black, plot(st, random, vec2(0.01)));

    return pixel;
}

vec3 twoDNoise(vec3 pixel, vec2 fractCoord) {
    vec2 st = normalizeCoord(fractCoord);
    float tileBy = (sin(st.x + iTime) * 0.25 + 0.5) * 5.;
    vec2 pos = st * iCurrentCursor.y;
    float n = noise2d(pos);
    vec3 color = vec3(n);
    vec2 position = vec2(0.5);
    int cornerCount = int(3);
    float size = 0.1;
    float smoothness = noise2d(vec2(st.xy + iTime * 0.5));
    float dinstance_field = insideShape(position, cornerCount, st, size, smoothness);
    color = vec3(noise2d(vec2(st.xy + iTime)), noise2d(st.yx * iTime), 1.0);

    // pixel = color;
    // pixel = mix(pixel, red, plot(st, tileBy, vec2(0.01)));
    pixel = mix(pixel, hsv2rgb(color), dinstance_field);
    
    return pixel;
}

float lines(vec2 pos, float b) {
    float scale = 10.0;
    pos *= scale;

    return smoothstep(0.0,
                      0.5 + b * 0.5,
                      abs((sin(pos.x * PI) + b * 2.0)) * 0.5);
}

float bookLines(in vec2 pos, float b){
    float scale = 10.0;
    pos *= scale;
    return smoothstep(0.0,
                    .5+b*.5,
                    abs((sin(pos.x*3.1415)+b*2.0))*.5);
}

vec3 usingNoiseInGenerativeDesignsWoodTexture(vec3 pixel, vec2 fractCoord) {
    vec2 st = normalizeCoord(fractCoord);
    st.y *= iResolution.y / iResolution.x;
    vec2 scale = vec2(10., 3.);
    vec2 pos = st.yx * scale;
    float angle = noise2d(pos);
    pos = rotate2d(angle) * pos;
    float pattern = bookLines(pos, 0.5);


    pixel = vec3(pattern);
    
    return pixel;
}

vec3 cowSpots(vec3 pixel, vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);
    vec2 position = vec2(0.5);
    st *= 20.;
    int cornerCount = 3;
    float size = sin(iTime * 0.0000025) * 0.25;
    float smoothness = 0.001;
    float shape = insideShape(position, cornerCount, st, size, smoothness);
    float shapeRandom = insideShapeRandom(position, cornerCount, st, size, smoothness);

    pixel = vec3(shapeRandom);
    
    return pixel;
}

float doubleCircleSigmoid(float x, float a) {
    a = clamp(a, 0.0, 1.0);

    return mix(
        a - sqrt(pow(a, 2.0) - pow(x, 2.0)),
        a + sqrt(pow(1.0 - a, 2.0) - pow(x - 1.0, 2.0)),
        step(a, x)
    );
}

vec3 swirls(vec3 pixel, vec2 fractCoord) {
    vec2 st = normalizeCoord(fractCoord);
    float t = 1.;
    float speed = iTime * 0.1;

    t = abs(1. - sin(speed)) * 5.;
    st += gradientNoise(st * 2.0) * t;
    vec3 color = vec3(1.0) * smoothstep(0.18, 0.2, gradientNoise(st));
    color += smoothstep(0.18, 0.2, gradientNoise(st * 10.));
    color -= smoothstep(0.35, 0.4, gradientNoise(st * 10.));
    pixel = vec3(color);
    
    return pixel * 0.4;
}

vec3 colorSwirls(vec3 pixel, vec2 fractCoord) {
    vec2 st = normalizeCoord(fractCoord);
    float t = 1.;
    float speed = iTime * 0.1;

    t = abs(1. - sin(speed)) * 5.;
    st += gradientNoise(st * 2.0) * t;
    float red = smoothstep(0.18, 0.2, gradientNoise(st));
    float green = smoothstep(0.18, 0.2, gradientNoise(st * 10.));
    float blue = smoothstep(0.35, 0.4, gradientNoise(st * 10.));
    pixel = vec3(red, green, blue);
    
    return pixel * 0.4;
}

float shape(vec2 st, float radius) {
    float r = length(st) * 2.0;
    float a = atan(st.y, st.x);
    float m = abs(mod(a + iTime * 2.0, TWO_PI) - PI) / 3.6;
    float f = radius;

    m += gradientNoise(st + iTime * 0.1) * 0.5;
    a *= 1. + abs(atan(iTime * 0.2)) * 0.1;
    a *= 1.0 + gradientNoise(st + iTime * 0.1) * 0.1;
    f += sin(a * 50.) * gradientNoise(st + iTime * 0.2) * 0.1;
    f += sin(a * 20.) * 0.1 * pow(m, 2.0);

    return 2.1 - smoothstep(f, f + 0.07, r);
}

float shapeBorder(vec2 st, float radius, float width) {
    return shape(st, radius) - shape(st, radius - width);
}

vec3 randomSpikyCircles(vec3 pixel, vec2 st) {
    vec2 translate = vec2(gradientNoise(vec2(cos(iTime), sin(iTime))), gradientNoise(vec2(sin(iTime), cos(iTime))));
    st += translate * 0.05;
    float spikyCircle = shapeBorder(st, 0.3, 0.01) * 15.;
    st += translate * 0.10;
    pixel =  mix(pixel, white, spikyCircle);
    st += translate * 0.15;
    spikyCircle = shapeBorder(st, 0.3, 0.01) * 15.;
    pixel =  mix(pixel, white, spikyCircle);
    st += translate * 0.20;
    spikyCircle = shapeBorder(st, 0.3, 0.01) * 15.;
    pixel =  mix(pixel, white, spikyCircle);

    return pixel;
}

vec3 modulateShapeCircle(vec3 pixel, vec2 fragCoord) {
    vec2 st = normalizeFullCoord(fragCoord);

    st.x += gradientNoise(vec2(sin(st.y * 3. + iTime * 0.4), cos(st.y + iTime * 0.2))) * 2.0;
    st.y += gradientNoise(vec2(sin(st.x * 1.3 + iTime * 0.14), cos(st.x + iTime * 0.1))) * 2.0;

    float spikyCircle = shapeBorder(st, 0.3, 0.01) * 5.;
    vec3 color = vec3(st.x, st.y, 1.0);
    pixel = mix(pixel, hsv2rgb(color), spikyCircle);

    // pixel = randomSpikyCircles(pixel, st);

    return pixel;
}

vec3 improvedNoiseSection(vec3 pixel, vec2 fragCoord) {
    vec2 st = normalizeFullCoord(fragCoord);
    st *= 5.;

    float y = cubicHermineCurve(st.x);
    float y2 = quinticInterpolationCurve(st.x);
    pixel = mix(pixel, white, plot(st, y, vec2(0.1)));
    pixel = mix(pixel, red, plot(st, y2, vec2(0.1)));

    return pixel;
}

vec2 skew(vec2 st) {
    vec2 r = vec2(0.0);
    r.x = 1.1547 * st.x;
    r.y = r.x * 0.5 + st.y;

    return r;
}

vec3 simplexGrid(vec2 st) {
    vec3 xyz = vec3(0.0);
    vec2 p = fract(skew(st));

    if (p.x > p.y) {
        xyz.xy = 1.0 - vec2(p.x, p.y - p.x);
        xyz.z = p.y;
    } else {
        xyz.xy = 1.0 - vec2(p.x - p.y, p.y);
        xyz.z = p.x;
    }

    return fract(xyz);
}

float simplexNoise(vec2 st) {
    const vec4 C = vec4 (
            0.211324865405187,
            0.366025403784439,
            -0.577350269189626,
            0.024390243902439
        );

    vec2 i = floor(st + dot(st, C.yy));
    vec2 x0 = st - i + dot(i, C.xx);

    vec2 i1 = vec2(0.0);
    i1 = (x0.x > x0.y) ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
    vec2 x1 = x0.xy + C.xx - i1;
    vec2 x2 = x0.xy + C.zz;

    i = mod289(i);
    vec3 p = permute(
                permute(i.y + vec3(0.0, i1.y, 1.0))
                + i.x + vec3(0.0, i1.x, 1.0)
        );
    vec3 m = max(0.5 - vec3(
                        dot(x0, x0),
                        dot(x1, x1),
                        dot(x2, x2)
        ), 0.0);
    m = m * m;
    m = m * m;

    vec3 x = 2.0 * fract(p * C.www) - 1.0;
    vec3 h = abs(x) - 0.5;
    vec3 ox = floor(x + 0.5);
    vec3 a0 = x - ox;

    m *= 1.79284291400159 - 0.85373472095314 * (a0 * a0 + h * h);

    vec3 g = vec3(0.0);
    g.x = a0.x * x0.x + h.x * x0.y;
    g.yz = a0.yx * vec2(x1.x, x2.x) + h.yz * vec2(x1.y, x2.y);

    return 130. * dot(m, g);
}

vec3 simplexNoiseSection(vec3 pixel, vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);
    st.x *= iResolution.x / iResolution.y;
    vec3 color = pixel;
    st *= 10.;

    // vec2 f = fract(st);
    // vec2 skewed = skew(st);
    // color.rg = f.xy;
    // color.rg = fract(skewed).xy;
    // color = simplexGrid(st);
    float noise = bookSimplexNoise(st); // couldn't get my noise to work, book noise does work though
    color = vec3(noise * 0.5 + 0.5);

    return color;
}

vec3 simplexNoiseSectionChallenge1(vec3 pixel, vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);
    vec3 color = pixel;
    st *= 5.;
    st.y -= 2.;

    vec2 fPos = fract(st);
    vec2 animate = vec2(
            sin(st.x + iTime * 0.2) * 0.5 + 1.0 + bookSimplexNoise(st),
            atan(bookSimplexNoise(st) + iTime, st.x * 0.5 + iTime * 0.2) * 0.3 + 1.0
        );
    float red = bookSimplexNoise(animate); // couldn't get my noise to work, book noise does work though
    float green = bookSimplexNoise(animate * 2.0);
    float blue = bookGradientNoise(animate * 0.5);
    // pixel = mix(pixel, red, plot(st, vec3(red, green, blue), vec2(0.1, 3.1)));
    pixel = vec3(red, green, blue);

    return pixel;
}

vec3 simplexNoiseSectionChallenge2(vec3 pixel, vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);
    st *= 3.0;
    st -= 1.;
    vec2 pos = st + iTime * 0.2;
    float random1 = bookSimplexNoise(st) * 0.5;
    float random2 = bookSimplexNoise(st);
    float animation1 = cos(random1 * PI + iTime) + sin(random2 * PI + iTime);
    float animation2 = sin(random2 + iTime * 0.5) * 0.4 + 0.5 + cos(st.y * TWO_PI + iTime);
    pixel = mix(pixel, green, plot(st, animation1 + animation2, vec2(1.2, 0.03)));
    // pixel = mix(pixel, red, plot(st, animation2, vec2(0.03)));
    // pixel = mix(pixel, green, plot(st, animation1 + animation2, vec2(0.05)));

    // pixel = vec3(animation1, animation2, 0.);


    return pixel;
}

vec3 simplexNoiseSectionChallenge3(vec3 pixel, vec2 fragCoord) {
    vec2 st = normalizeFullCoord(fragCoord);
    // st.x *= iResolution.x / iResolution.y;

    float time = iTime;
    vec2 posWithTime = st * time;
    st /= 5.;
    float shape = 0.0;
    vec2 position = vec2(0.0);
    int sides = 30;
    float size = 0.1;
    float smoothness = 0.001;
    shape += insideShape(position, sides, st, 0.1, smoothness);
    shape += bookSimplexNoise(posWithTime * 0.00029);
    shape = mix(0., .9, step(0.999, shape));
    pixel = vec3(shape);

    
    return pixel;
}

void mainImage(out vec4 fractColor, vec2 fractCoord) {
    vec3 pixel = black;

    // pixel = plot(pixel, fractCoord);
    // pixel = twoDNoise(pixel, fractCoord);
    // pixel = cowSpots(pixel, fractCoord);
    // pixel = swirls(pixel, fractCoord);
    // pixel = colorSwirls(pixel, fractCoord);
    // pixel = modulateShapeCircle(pixel, fractCoord);
    // pixel = improvedNoiseSection(pixel, fractCoord);
    // pixel = simplexNoiseSection(pixel, fractCoord);
    // pixel = simplexNoiseSectionChallenge1(pixel, fractCoord);
    // pixel = simplexNoiseSectionChallenge2(pixel, fractCoord);
    pixel = simplexNoiseSectionChallenge3(pixel, fractCoord);

    apply(fractColor, pixel, fractCoord);
}
