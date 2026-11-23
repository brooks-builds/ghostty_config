// we have a choice of highp, mediump, or lowp. highp may affect performance
// Usually defaults to high
precision highp float;

void apply(out vec4 fragColor, inout vec3 pixel, vec2 fragCoord) {
    vec3 originalColor = texture(iChannel0, fragCoord.xy / iResolution.xy).rgb;
    float threshold = 0.2;
    float smoothness = 0.2;
    pixel = mix(pixel, originalColor, smoothstep(threshold - smoothness, threshold + smoothness, length(originalColor)));
    fragColor = vec4(pixel, 1);
}

vec3 red_cycle() {
    return vec3(abs(sin(pow(iTime, 20.0))), 0.0, 0.0);
}

float red() {
    return abs(sin(iTime));
}

float green() {
    return abs(sin(sqrt(iTime)));
}

float blue() {
    return abs(cos(iTime));
}

void mainImage(out vec4 fragColor, vec2 fragCoord) {
    vec2 st = fragCoord.xy / iResolution.xy;
    vec2 cursorSt = iCurrentCursor.xy / iResolution.xy;

    vec3 pixel = iBackgroundColor;

    vec3 color = vec3(abs(sin(st.x + iTime)), abs(sin(st.y + iTime)), sin(cursorSt.y));

    apply(fragColor, color, fragCoord);
}
