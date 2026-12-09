#define PI 3.14159265359
#define TWO_PI 6.28318530718

float plot(float y, float pct) {
    float smoothness = 0.01;
    return smoothstep(pct - smoothness, pct, y)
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
    st.x *= iResolution.x / iResolution.y;

    return st;
}

vec2 normalizeFullCoord(vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);
    st = st * 2.0 - 1.0;
    st.x -= 0.5;
    return st;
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

vec3 hsv2rgb(float hue, float saturation, float brightness) {
    return hsv2rgb(vec3(hue, saturation, brightness));
}

void sway(inout vec2 rt) {
    rt.x += cos(rt.y * 10.0 + iTime) * 0.05;
    rt.y += cos(rt.x * 10.0 + iTime) * 0.05;
}

float insideRect(vec2 bottomLeft, vec2 topRight, vec2 st) {
    vec2 bl = step(bottomLeft, st);
    vec2 tr = step(topRight, 1.0 - st);
    float pct = bl.x * bl.y * tr.x * tr.y;
    return pct;
}

float insideRect2(vec2 position, vec2 size, vec2 st) {
    vec2 halfSize = size / 2.0;
    vec2 bottomLeft = position - halfSize;
    vec2 topRight = position + halfSize;

    vec2 bl = step(bottomLeft, st);
    vec2 tr = step(st, topRight);
    return bl.x * bl.y * tr.x * tr.y;
}

float insideRect3(vec2 position, vec2 size, vec2 st, float smoothness) {
    vec2 halfSize = size / 2.0;
    vec2 bottomLeft = position - halfSize;
    vec2 topRight = position + halfSize;

    vec2 bl = smoothstep(bottomLeft - smoothness,bottomLeft  + smoothness , st);
    vec2 tr = smoothstep(st - smoothness,st  + smoothness , topRight);
    return bl.x * bl.y * tr.x * tr.y;
}


void insideRectBorder(vec2 position, vec2 size, float borderWidth, vec2 st, float smoothness, inout vec3 pixel, vec3 color) {
    vec2 halfSize = size.xy / 2.0;
    float halfBorderWidth = borderWidth / 2.0;

    vec2 leftPosition = vec2(position.x - halfSize.x + halfBorderWidth, position.y);
    vec2 rightPosition = vec2(position.x + halfSize.x - halfBorderWidth, position.y);
    vec2 topPosition = vec2(position.x, position.y + halfSize.y - halfBorderWidth);
    vec2 bottomPosition = vec2(position.x, position.y - halfSize.y);
    vec2 leftRightWidth = vec2(borderWidth, size.y);
    vec2 topBottomWidth = vec2(size.x, borderWidth);

    float leftBorder = insideRect3(leftPosition, leftRightWidth, st, smoothness);
    float rightBorder = insideRect3(rightPosition, leftRightWidth, st, smoothness);
    float topBorder = insideRect3(topPosition, topBottomWidth, st, smoothness);
    float bottomBorder = insideRect3(bottomPosition, topBottomWidth, st, smoothness);

    pixel = mix(
        pixel,
        color,
        leftBorder
    );
    pixel = mix(
        pixel,
        color,
        rightBorder
    );
    pixel = mix(
        pixel,
        color,
        topBorder
    );
    pixel = mix(
        pixel,
        color,
        bottomBorder
    );
}

void drawCircle(vec2 position, vec2 st, float radius, inout vec3 pixel, vec3 color, float smoothness) {
    vec2 distance = st - position;
    float length = dot(distance, distance) * 4.0;
    // pixel = mix(pixel, color,  smoothstep(distance - smoothness, distance + smoothness, radius));
    // pixel = mix(pixel, color, smoothstep(
    //     radius - (radius * smoothness),
    //     radius + (radius * smoothness),
    //     dot(distance, distance) * 9.0
    // ));
    pixel = mix(pixel, color, smoothstep(length - smoothness, length + smoothness, radius));
}

void drawCircle2(vec2 position1, vec2 position2, vec2 st, float radius, inout vec3 pixel, vec3 color, float smoothness) {
    float distance = pow(distance(st, position1), distance(st, position2));
    pixel = mix(pixel, color,  smoothstep(distance - smoothness, distance + smoothness, radius));
}

vec3 polarShapes(vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);
    vec3 background = vec3(1.0, 0.0, 0.0);
    vec3 linePlot = vec3(1.0, 0.0, 1.0);
    vec3 outline = vec3(1.0, 1.0, 0.8);
    vec3 pixel = background;

    float y = cos(st.x * 3.0 + iTime);
    float y1 = abs(cos(st.x * 3.0));
    float y2 = abs(cos(st.x * 2.5)) * 0.5 + 0.3;
    float y3 = abs(cos(st.x * 12.0) * sin(st.x * 3.0)) * 0.8 + 0.1;
    float y4 = smoothstep(-0.5, 1.0, cos(st.x * 10.0 + iTime)) * 0.2 + 0.5;

    // pixel = mix(pixel, linePlot, plot(st.y, y));
    // pixel = mix(pixel, linePlot, plot(st.y, y1));
    // pixel = mix(pixel, linePlot, plot(st.y, y2));
    // pixel = mix(pixel, linePlot, plot(st.y, y3));
    pixel = mix(pixel, linePlot, plot(st.y, y4));

    vec2 pos = vec2(1.0, 0.5) - st;
    float r = length(pos) * 2.0;
    float a = atan(pos.y, pos.x);
    float f1= cos(a * 3.0 + iTime) * 0.2;
    float f2= abs(cos(a * 3.0));
    float f3 = abs(cos(a * 2.5 + iTime * 0.25)) * 0.1 + 0.07;
    float f4 = abs(cos(a * 12.0) * sin(a * 3.0)) * 0.8 + 0.1;
    float f5 = smoothstep(-0.5, 1.0, cos(a * 10.0 + iTime)) * 0.2 + 0.5;
    float f5_1 = smoothstep(-0.5, 1.0, cos(a * 10.0 + iTime)) * 0.19 + 0.49;
    // pixel = mix(pixel, linePlot, vec3(1.0 - smoothstep(f1, f1 + 0.02, r)));
    // pixel = vec3(1.0 - smoothstep(f2, f2 + 0.02, r));
    // pixel = mix(pixel, linePlot, vec3(1.0 - smoothstep(f3, f3 + 0.02, r)));
    // pixel = mix(pixel, linePlot, vec3(1.0 - smoothstep(f4, f4 + 0.02, r)));
    vec3 cogPixel = mix(pixel, outline, vec3(1.0 - smoothstep(f5, f5 + 0.02, r)));
    pixel = mix(cogPixel, pixel, vec3(1.0 - smoothstep(f5_1, f5_1 + 0.02, r)));
    pixel = mix(pixel, linePlot, vec3(1.0 - smoothstep(f3, f3 + 0.02, r)));

    return hsv2rgb(pixel);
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

vec3 combiningPowers(vec2 fragCoord) {
    vec3 background = vec3(1.0, 0.0, 0.0);
    vec3 white = vec3(1.0, 0.0, 1.0);
    vec3 pixel = background;
    vec2 st = normalizeFullCoord(fragCoord);

    vec2 position = vec2(1.0, 0.5);
    float radius = 0.1;
    drawCircle(position, st, radius, pixel, vec3(1.0), 0.0001);
    pixel = mix(pixel, white, insideShape(position, 8, st, radius + 0.045, 0.001));
    pixel = mix(pixel, background, insideShape(position, 50, st, radius + 0.04, 0.001));

    float distanceField1 = insideShape(vec2(0.0), 5, st, 0.105, 0.001);
    float distanceField2 = insideShape(vec2(0.0), 3, st, 0.1, 0.001);
    pixel = mix(pixel, white, distanceField1 - distanceField2);

    return hsv2rgb(pixel);
}

void mainImage(out vec4 fragColor, vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);    
    // sway(st);
    vec3 pixel = vec3(0.0);
    // vec3 pixel = vec3(0.964, 0.942, 0.878);

    //  drawCircle2(
    //      vec2(0.5),
    //      vec2(0.7),
    //      st,
    //      0.8,
    //      pixel,
    //      hsv2rgb(0.0, 0.0, 0.9),
    //      0.00001); 

    // pixel = mix(
    //     pixel,
    //     vec3(0.664, 0.202, 0.183),
    //     insideRect3(vec2(0.07, 0.9), vec2(0.15, 0.3), st, 0.0)
    // );
    // pixel = mix(
    //     pixel,
    //     vec3(0.950, 0.77, 0.305),
    //     insideRect3(vec2(1.0 - 0.014, 0.9), vec2(0.07, 0.3), st, 0.0)
    // );
    // pixel = mix(
    //     pixel,
    //     vec3(0.152, 0.363, 0.590),
    //     insideRect3(vec2(1.0 - 0.1, 0.07), vec2(0.2, 0.15), st, 0.0)
    // );
    // float borderWidth = 0.02;
    // float smoothness = 0.001;
    // vec3 borderColor = vec3(0.075, 0.078, 0.096);
    // insideRectBorder(vec2(0.82), vec2(1.8, 0.16), borderWidth, st, smoothness, pixel, borderColor);
    // insideRectBorder(
    //     vec2(0.1, 0.9),
    //     vec2(0.1, 0.32),
    //     borderWidth,
    //     st,
    //     smoothness,
    //     pixel,
    //     borderColor);
    // insideRectBorder(
    //     vec2(0.5, 0.5),
    //     vec2(0.74, 1.2),
    //     borderWidth,
    //     st,
    //     smoothness,
    //     pixel,
    //     borderColor);
    // insideRectBorder(
    //     vec2(0.901, 0.5),
    //     vec2(0.1, 1.2),
    //     borderWidth,
    //     st,
    //     smoothness,
    //     pixel,
    //     borderColor);
    // insideRectBorder(
    //     vec2(0.58, 0.0),
    //     vec2(0.9, 0.3),
    //     borderWidth,
    //     st,
    //     smoothness,
    //     pixel,
    //     borderColor);

    // float radius = sin(iTime * 6.0) / 50.0 + 0.05;
    // pixel = mix(pixel, hsv2rgb(vec3(0.0, 0.0, 1.0)), plot(st.y, radius));
    // drawCircle(vec2(0.75), st, radius, pixel, hsv2rgb(vec3(0.3, 1.0, 1.0)), 0.001);
    // drawCircle(vec2(0.25), st, 0.1, pixel, hsv2rgb(vec3(0.6, 1.0, 1.0)), 0.001);

    // vec3 pixel = hsv2rgb(vec3(1.0, 1.0, 0.0));
    // pixel = mix(pixel, hsv2rgb(vec3(0.8, 1.0, 1.0)), insideRect(vec2(0.1, 0.6), vec2(0.6, 0.1), st));
    // pixel = mix(pixel, hsv2rgb(vec3(1.0)), insideRect2(vec2(0.75), vec2(0.4, 0.1), st));
    // pixel = mix(pixel, hsv2rgb(vec3(0.5)), insideRect3(vec2(0.75, 0.5), vec2(0.3, 0.2), st, 0.02));
    // vec3 borderColor = hsv2rgb(vec3(0.25, 1.0, 1.0));
    // insideRectBorder(vec2(0.5), vec2(0.1), 0.004, st, 0.03, pixel, borderColor);
    // pixel = mix(outsideColor, insideColor, left);
    // pixel = mix(outsideColor, insideColor, bottom);

    // float d = 0.0;
    // vec2 fst = normalizeFullCoord(fragCoord);
    // d = length(abs(fst) - 0.3);
    // d = length(min(abs(fst) - 0.3, 0.0));
    // d = length(max(abs(fst) - 0.3, 0.0));
    // pixel = vec3(fract(d * 10.0));
    // pixel = vec3(
    //     step(0.3, d) * step(d, 0.4));
    // pixel = vec3(smoothstep(0.3, 0.4, d) * smoothstep(0.6, 0.5, d));

    // pixel = polarShapes(fragCoord);
    pixel = combiningPowers(fragCoord);
    apply(fragColor, pixel, fragCoord);
}
