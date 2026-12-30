// constants
#define PI 3.14159265359
#define TWO_PI 6.28318530718
const vec3 black = vec3(0.);
const vec3 purple = vec3(0.5, 0.2, 0.7);
const vec3 red = vec3(0.9, 0.2, 0.5);

// helper functions
void apply(out vec4 fragColor, inout vec3 pixel, vec2 fragCoord) {
    vec3 originalColor = texture(iChannel0, fragCoord.xy / iResolution.xy).rgb;
    float threshold = 0.2;
    float smoothness = 0.1;
    pixel = mix(pixel, originalColor, smoothstep(threshold - smoothness, threshold + smoothness, length(originalColor)));
    fragColor = vec4(pixel, 1);
}

// main code
void mainImage(out vec4 fragColor, vec2 fragCoord) {
    vec3 pixel = purple;

    apply(fragColor, pixel, fragCoord); 
}
