#define PI 3.14159265359
#define TWO_PI 6.28318530718

float plot(float y, float pct) {
    float smoothness = 0.001;
    return smoothstep(pct -smoothness, pct, y)
        - smoothstep(pct, pct + smoothness, y);
}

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

vec3 rgb2hsb(vec3 color) {
    vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
    vec4 p = mix(vec4(color.bg, k.wz), vec4(color.gb, k.xy), step(color.b, color.g));
    vec4 q = mix(vec4(p.xyw, color.r), vec4(color.r, p.yzx), step(p.x, color.r));
    float d = q.x - min(q.w, q.y);
    float e = 1.0e-10;

    return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsb2rgb(vec3 color) {
    vec3 rgb = clamp(abs(mod(color.x * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
    rgb = rgb * rgb * (3.0 - 2.0 * rgb);

    return color.z * mix(vec3(1.0), rgb, color.y);
}

vec3 blue = vec3(0.198, 0.482, 0.998);
vec3 darkBlue = vec3(0.149,0.141,0.912);
vec3 yellow = vec3(1.000,0.833,0.224);
vec3 red = vec3(1.0, 0.0, 0.0);
vec3 black = vec3(0.0);

void sway(inout vec2 rt) {
    rt.x += cos(rt.y * 10.0 + iTime) * 0.005;
    rt.y += cos(rt.x * 10.0 + iTime) * 0.005;
}

void mainImage(out vec4 fragColor, vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);
    vec3 pixel = black;
    vec2 toCenter = 0.5 - st.xy;
    // sway(toCenter);
    float angle = atan(toCenter.y, toCenter.x) + iTime / 2.0;
    // float angle = atan(toCenter.y, toCenter.x) + iTime;
    // float angle = abs(pow(atan(toCenter.y, toCenter.x), abs(sin(iTime))));
    float radius = length(toCenter) * 2.0;

    float hue = (angle / TWO_PI) + 0.5;
    float saturation = radius;
    pixel = hsb2rgb(vec3(hue, saturation, 1.0));

    apply(fragColor, pixel, fragCoord);
}
