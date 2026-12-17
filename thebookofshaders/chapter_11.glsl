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

void mainImage(out vec4 fractColor, vec2 fractCoord) {
    vec3 pixel = black;

    pixel = plot(pixel, fractCoord);

    apply(fractColor, pixel, fractCoord);
}
