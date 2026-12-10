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
    vec3 originalColor = texture(iChannel0, fragCoord.xy / iResolution.xy).rgb;
    float threshold = 0.2;
    float smoothness = 0.2;
    pixel = mix(pixel, originalColor, smoothstep(threshold - smoothness, threshold + smoothness, length(originalColor)));
    fragColor = vec4(pixel, 1);
}

vec2 normalizeCoord(vec2 fragCoord) {
    vec2 st = fragCoord.xy / iResolution.xy;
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

mat3 yuv2rgb = mat3(1.0, 0.0, 1.13983,
                    1.0, -0.39465, -0.58060,
                    1.0, 2.03211, 0.0);


mat3 rgb2yuv = mat3(0.2126, 0.7152, 0.0722,
                    -0.09991, -0.33609, 0.43600,
                    0.615, -0.5586, -0.05639);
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
    float pct = insideRect(centerPosition, vec2(0.005, size), st, 0.001);
    pixel = mix(pixel, color, pct);

    rotateSt(rotate2d(radians(-90)), centerPosition, st);
    pct = insideRect(centerPosition, vec2(0.005, size), st, 0.001);
    pixel = mix(pixel, color, pct);
}

void drawInsideCircle(vec2 centerPosition, vec2 st, float size, inout vec3 pixel, vec3 color) {
    float smoothness = 0.001;
    float pct = insideShape(centerPosition, 100, st, size, smoothness);
    float pct2 = insideShape(centerPosition, 100, st, size - 0.005, smoothness);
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

void drawLine(vec2 centerPosition, vec2 st, inout vec3 pixel, float size) {
    vec3 color = vec3(0.7, 1.0, 1.0);
    vec2 translateBy = vec2(0.0, -size / 2.0);
    st += translateBy;

    float angle = -iTime * 50.;
    rotateSt(rotate2d(radians(angle)), centerPosition + translateBy, st);
    float pct = insideRect(centerPosition, vec2(0.003, size), st, 0.001);
    pixel = mix(pixel, color, pct);
}

void drawBlip(vec2 centerPosition, inout vec2 st, float size, inout vec3 pixel, vec3 color, float displayDistance, vec2 position) {
    float smoothness = 0.001;
    float distanceToCenter = distance(centerPosition, position);
    float pct = insideShape(position, 100, st, size, smoothness);
    float y = mix(pct, 0.0, step(displayDistance, distanceToCenter));
    pixel = mix(pixel, color, y);
}

void drawEnemyBlip(vec2 centerPosition, inout vec2 st, float size, inout vec3 pixel, vec3 color, float displayDistance, vec2 position) {
    float smoothness = 0.001;
    float distanceToCenter = distance(centerPosition, position);
    float innerPct = insideShape(position, 100, st, size, smoothness);
    float outerPct = insideShape(position, 100, st, size + 0.005, smoothness);
    float outerPct2 = insideShape(position, 100, st, size + 0.003, smoothness);
    float y = mix(innerPct, 0.0, step(displayDistance, distanceToCenter));
    float outline = mix(outerPct, 0.0, step(displayDistance, distanceToCenter));
    float outline2 = mix(outerPct2, 0.0, step(displayDistance, distanceToCenter));

    y = mix(y, 0.0, step(0.1, mod(iTime, 0.2)));
    pixel = mix(pixel, color, y);
    vec3 background = pixel;
    pixel = mix(pixel, color, outline);
    pixel = mix(pixel, background, outline2);
}

vec3 uiHud(vec2 st, vec3 pixel) {
    vec2 centerPosition = vec2(0.8, 0.5);
    float circleStartSize = 0.125;
    float distanceDifference = circleStartSize / 2.0;

    drawX(pixel, st, centerPosition, circleStartSize * 4.0);

    vec3 color = vec3(0.5);
    drawInsideCircle(centerPosition, st, circleStartSize, pixel, color);
    drawInsideCircle(centerPosition, st, circleStartSize + distanceDifference, pixel, color);
    drawInsideCircle(centerPosition, st, circleStartSize + 2.0 * distanceDifference, pixel, color);
    // missing holes in outer ring, but don't know the math to do that, yet
    drawInsideCircle(centerPosition, st, circleStartSize + 3.0 * distanceDifference, pixel, color);

    float triangleAnimation = cos(iTime) * 0.03;
    float triangleSize = circleStartSize * 0.03;
    float triangleOffset = circleStartSize * 2.5;
    drawTriangle(centerPosition, st, triangleSize, pixel, -90, vec2(triangleAnimation + triangleOffset, 0.0));
    drawTriangle(centerPosition, st, triangleSize, pixel, 0, vec2(0., triangleAnimation + triangleOffset));
    drawTriangle(centerPosition, st, triangleSize, pixel, 90, vec2(-1.0 * triangleAnimation -triangleOffset, 0.0));
    drawTriangle(centerPosition, st, triangleSize, pixel, 180, vec2(0.0, -1. * triangleAnimation - triangleOffset));

    drawLine(centerPosition, st, pixel, circleStartSize + 3.0 * distanceDifference);

    color = vec3(0.5, 1.0, 1.0);
    drawInsideCircle(centerPosition, st, circleStartSize / 6.0, pixel, color);

    color = vec3(0.0, 0.0, 0.9);
    float blipSize = circleStartSize / 15.0;
    float displayDistance = 0.25;
    float time = 3.0 + 0.1 * iTime;
    vec2 position = vec2(1.3 * cos(time) + 1.0 * cos(0.1 * time), 1.0 * sin(time) + 1.4 * sin(0.1 * time)) + centerPosition * 2.0;
    drawBlip(centerPosition, st, blipSize, pixel, color, displayDistance, position);
    position = vec2(0.9 * cos(time) + -1.1 * cos(0.1 * time), 1.7 * sin(time) + 0.8 * sin(0.1 * time)) + centerPosition * 2.0;
    drawBlip(centerPosition, st, blipSize, pixel, color, displayDistance, position);

    color = vec3(1.0);
    position = vec2(cos(centerPosition.x + time) * 0.25 + centerPosition.x, sin(centerPosition.y + time) * 0.25 + centerPosition.y);
    drawEnemyBlip(centerPosition, st, blipSize, pixel, color, displayDistance, position);

    return pixel;
}

vec3 yuvColor(vec2 st) {
    vec3 pixel = yuv2rgb * vec3(0.5, st.x, st.y);
    return pixel;
}

void mainImage(out vec4 fragColor, vec2 fragCoord) {
    vec2 st = normalizeFullCoord(fragCoord);    
    vec3 pixel = vec3(0.0);

    // pixel = translate(st, pixel);
    // pixel = rotations(st, pixel);
    // pixel = scale(st, pixel);
    // pixel = uiHud(st, pixel);
    pixel = hsv2rgb(pixel);
    pixel = yuvColor(st);

    apply(fragColor, pixel, fragCoord);
}
