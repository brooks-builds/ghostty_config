#define PI 3.14159265359
#define TWO_PI 6.28318530718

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

void apply(out vec4 fragColor, inout vec3 pixel, vec2 fragCoord) {
    vec3 originalColor = rgb2hsv(texture(iChannel0, fragCoord.xy / iResolution.xy).rgb);
    float threshold = 0.2;
    float smoothness = 0.2;
    pixel = mix(pixel, originalColor, smoothstep(threshold - smoothness, threshold + smoothness, length(originalColor)));
    fragColor = vec4(hsv2rgb(pixel), 1);
}

vec2 normalizeCoord(vec2 fragCoord) {
    vec2 st = fragCoord.xy / iResolution.y;
    st.y = abs(1.0 - st.y);
    // st.x *= iResolution.x / iResolution.y;

    return st;
}

vec2 normalizeFullCoord(vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);
    st = st * 2.0 - 1.0;
    st.x -= 0.5;
    return st;
}

float plot(vec2 st, float pct) {
    float smoothness = 0.01;
    return smoothstep(pct - smoothness, pct, st.y)
        - smoothstep(pct, pct + smoothness, st.y);
}

// shaping functions

float insideRect(vec2 position, vec2 size, vec2 st, float smoothness) {
    vec2 halfSize = size / 2.0;
    vec2 bottomLeft = position - halfSize;
    vec2 topRight = position + halfSize;

    vec2 bl = smoothstep(bottomLeft - smoothness,bottomLeft  + smoothness , st);
    vec2 tr = smoothstep(st - smoothness,st  + smoothness , topRight);
    return bl.x * bl.y * tr.x * tr.y;
}

float insideCross(vec2 position, vec2 size, vec2 st, float smoothness) {
    float firstRect = insideRect(position, size, st, smoothness);
    float secondRect = insideRect(position, vec2(size.y, size.x), st, smoothness);

    return firstRect + secondRect;
}

mat2 rotate2d(float angle) {
    return mat2(cos(angle), -sin(angle),
                sin(angle), cos(angle));
}

void rotateSt(mat2 toRotate, vec2 pos, inout vec2 st) {
    st -= pos;
    st = toRotate * st;
    st += pos;
}

mat2 scale(vec2 scaleBy) {
    return mat2(
        scaleBy.x, 0.0,
        0.0, scaleBy.y
    );
}

void scaleSt(mat2 scale, vec2 pos, inout vec2 st) {
    st -= pos;
    st = scale * st;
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

// colors


// Section function

vec3 translate(vec2 st, vec3 pixel) {
    vec2 pos = vec2(cos(iTime), sin(iTime));
    st += pos * 0.05;
    rotateSt(rotate2d(sin(iTime * PI) * 0.025), pos, st);
    float cross = insideCross(vec2(0.5), vec2(0.05, 0.01), st, 0.0001);
    vec3 white = vec3(1.0, 0.0, 1.0);

    pixel = mix(pixel, white, cross);
    return pixel;
}

vec3 rotations(vec2 st, vec3 pixel) {
    float angle = sin(iTime * PI);
    mat2 rotation = rotate2d(angle);
    vec2 crossPos = vec2(0.5);
    rotateSt(rotation, crossPos, st);
    float cross = insideCross(crossPos, vec2(0.05, 0.01), st, 0.0001);
    vec3 white = vec3(1.0, 0.0, 1.0);
    pixel = vec3(st.x, st.y, 0.7);
    pixel = mix(pixel, white, cross);
    return pixel;
}

vec3 scale(vec2 st, vec3 pixel) {
    vec2 pos = vec2(cos(iTime), sin(iTime));
    vec3 white = vec3(1.0, 0.0, 1.0);
    vec2 crossPos = vec2(0.5);
    mat2 scaleBy = scale(vec2(sin(iTime) * 0.25 - 0.5));
    mat2 rotateBy = rotate2d(radians(iTime * PI));
    mat2 scaledAndRotated = scaleBy * rotateBy;

    st += pos * 0.25;
    scaleSt(scaledAndRotated, crossPos, st);

    float cross = insideCross(crossPos, vec2(0.05, 0.01), st, 0.0001);

    pixel = vec3(st.x, st.y, 0.8);
    pixel = mix(pixel, white, cross);
    return pixel;
}

void drawX(inout vec3 pixel, vec2 st, vec2 centerPosition, float size) {
    vec3 color = vec3(0.0, 0.0, 0.5);

    rotateSt(rotate2d(radians(45)), centerPosition, st);
    float pct = insideRect(centerPosition, vec2(0.005, 1.0), st, 0.001);
    pixel = mix(pixel, color, pct);

    rotateSt(rotate2d(radians(-90)), centerPosition, st);
    pct = insideRect(centerPosition, vec2(0.005, size), st, 0.001);
    pixel = mix(pixel, color, pct);
}

void drawInsideCircle(vec2 centerPosition, vec2 st, float size, inout vec3 pixel) {
    float smoothness = 0.001;
    float pct = insideShape(centerPosition, 100, st, size, smoothness);
    float pct2 = insideShape(centerPosition, 100, st, size - 0.005, smoothness);
    vec3 color = vec3(0.5);
    vec3 background = pixel;
    pixel = mix(pixel, color, pct);
    pixel = mix(pixel, background, pct2);
}

void drawTriangle(vec2 centerPosition, vec2 st, float size, inout vec3 pixel, float rotateBy, vec2 translateBy) {
    st += translateBy;
    rotateSt(rotate2d(radians(rotateBy)), centerPosition, st);

    float pct = insideShape(centerPosition, 3, st, size, 0.001);
    vec3 color = vec3(1.0, 0.1, 0.95);

    pixel = mix(pixel, color, pct);
}

vec3 uiHud(vec2 st, vec3 pixel) {
    vec2 centerPosition = vec2(0.8, 0.25);
    float distanceDifference = 0.125;
    float circleStartSize = 0.25;

    drawX(pixel, st, centerPosition, 1.0);
    drawInsideCircle(centerPosition, st, circleStartSize, pixel);
    drawInsideCircle(centerPosition, st, circleStartSize + distanceDifference, pixel);
    drawInsideCircle(centerPosition, st, circleStartSize + 2.0 * distanceDifference, pixel);
    // missing holes in outer ring, but don't know the math to do that, yet
    drawInsideCircle(centerPosition, st, circleStartSize + 3.0 * distanceDifference, pixel);
    drawTriangle(centerPosition, st, 0.01, pixel, -90, vec2(0.623, 0.0));
    drawTriangle(centerPosition, st, 0.01, pixel, 0, vec2(0., 0.623));
    drawTriangle(centerPosition, st, 0.01, pixel, 90, vec2(-0.623, 0.0));
    drawTriangle(centerPosition, st, 0.01, pixel, 180, vec2(0.0, -0.623));

    return pixel;
}

void mainImage(out vec4 fragColor, vec2 fragCoord) {
    vec2 st = normalizeFullCoord(fragCoord);    
    vec3 pixel = vec3(0.0);

    // pixel = translate(st, pixel);
    // pixel = rotations(st, pixel);
    // pixel = scale(st, pixel);
    pixel = uiHud(st, pixel);

    apply(fragColor, pixel, fragCoord);
}
