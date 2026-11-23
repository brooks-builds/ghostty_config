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

vec3 pink() {
    return vec3(1.0, 0.0, 1.0);
}

void mainImage(out vec4 fragColor, vec2 fragCoord) {
    vec3 pixel = pink();
    apply(fragColor, pixel, fragCoord);
}
