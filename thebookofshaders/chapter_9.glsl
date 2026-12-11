#define PI 3.14159265359
#define TWO_PI 6.28318530718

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
    st.x *= iResolution.x / iResolution.y;

    return st;
}

vec2 normalizeFullCoord(vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);
    st = st * 2.0 - 1.0;
    st.x -= 0.5;
    return st;
}

float circle(vec2 st, float radius) {
    vec2 middle = st - vec2(0.5);
    float smoothness = radius * 0.01;
    return 1.0 - smoothstep(radius - smoothness,
                            radius + smoothness,
                            dot(middle, middle) * 4.0);
}

vec2 tile(vec2 st, float size) {
    st *= size;
    return fract(st);
}

mat2 rotate2d(float angle) {
    return mat2(cos(angle), -sin(angle),
                sin(angle), cos(angle));
}

float insideRect(vec2 position, vec2 size, vec2 st, float smoothness) {
    vec2 halfSize = size / 2.0;
    vec2 bottomLeft = position - halfSize;
    vec2 topRight = position + halfSize;

    vec2 bl = smoothstep(bottomLeft - smoothness,bottomLeft  + smoothness , st);
    vec2 tr = smoothstep(st - smoothness,st  + smoothness , topRight);
    return bl.x * bl.y * tr.x * tr.y;
}

void rotateSt(mat2 toRotate, vec2 pos, inout vec2 st) {
    st -= pos;
    st = toRotate * st;
    st += pos;
}

float shapeDistanceField(vec2 position, int cornerCount, vec2 st) {
    st -= position;
    float angle = atan(st.x, st.y) + PI;
    float radius = TWO_PI / float(cornerCount);
    float distance = cos(floor(0.5 + angle / radius) * radius - angle) * length(st);

    return distance;
}

float insideShape(vec2 position, int cornerCount, vec2 st, float size, float smoothness) {
    return 1.0 - smoothstep(size - smoothness, size + smoothness, shapeDistanceField(position, cornerCount, st));
}

float plot(vec2 st, float pct) {
    float smoothness = 0.01;
    return smoothstep(pct - smoothness, pct, st.y)
        - smoothstep(pct, pct + smoothness, st.y);
}

vec2 brickTile(vec2 st, float zoom, float offset) {
    st *= zoom;
    st.x += step(1.0, mod(st.y, 2.0)) * offset;
    st.x -= step(mod(st.y, 2.0), 1.0) * offset;
    st.y += step(1.0, mod(st.x, 2.0)) * offset;
    st.y -= step(mod(st.x, 2.0), 1.0) * offset;
    return fract(st);
}

vec2 columnTile(vec2 st, float zoom, float offset) {
    st.x *= zoom;
    return fract(st);
}

vec3 patterns(vec2 st, vec3 color) {
    vec2 tiledSt = tile(st, 3);
    color = vec3(tiledSt, 0.0);
    return color;
}

vec3 applyMatricesInsidePatterns(vec3 color, vec2 st) {
    st += vec2(fract(iTime * 0.05), 0.0);
    st = tile(st, 24.0);
    float angle = radians(45.0);
    mat2 rotated = rotate2d(angle);
    vec2 position = vec2(0.5);
    rotateSt(rotated, position, st);
    float colorPct = abs(cos(pow(st.x, 10.0) + iTime));
    float cornerCount = clamp(fract(iTime) * 10.0, 3.0, 7.0);
    float size = 0.3;
    float shapePct = insideShape(position, int(cornerCount), st, size, 0.0001);
    // color = mix(color, vec3(colorPct), vec3(insideRect(position, vec2(0.7), st, 0.0001)));
    color = mix(color, vec3(colorPct), shapePct);

    return color;
}

vec3 offsetPatterns(vec2 st, vec3 color) {
    st /= vec2(2.2, 0.75) / 1.5;
    float brickTileOffset = fract(iTime * 0.5);
    st = brickTile(st, 5.0, brickTileOffset);
    color = mix(
        color,
        vec3(0.2),
        insideRect(vec2(0.5), vec2(0.9), st, 0.0001)
    );
    color = vec3(st, 0.0) * 0.25;

    return color;
}

void mainImage(out vec4 fragColor, vec2 fragCoord) {
    vec2 st = normalizeFullCoord(fragCoord);
    vec3 color = vec3(0.0);

    // color = patterns(st, color);
    // color = applyMatricesInsidePatterns(color, st);
    color = offsetPatterns(st, color);

    apply(fragColor, color, fragCoord);
}
