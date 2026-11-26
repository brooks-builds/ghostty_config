// we have a choice of highp, mediump, or lowp. highp may affect performance
// Usually defaults to high
precision highp float;

#define PI 3.14159265359

void apply(out vec4 fragColor, inout vec3 pixel, vec2 fragCoord) {
    vec3 originalColor = texture(iChannel0, fragCoord.xy / iResolution.xy).rgb;
    float threshold = 0.2;
    float smoothness = 0.2;
    pixel = mix(pixel, originalColor, smoothstep(threshold - smoothness, threshold + smoothness, length(originalColor)));
    fragColor = vec4(pixel, 1);
}

float plot(vec2 st, float pct) {
    float smoothness = 0.01;
    return smoothstep(pct -smoothness, pct, st.y)
        - smoothstep(pct, pct + smoothness, st.y);
}

vec2 normalizeCoord(vec2 fragCoord) {
    vec2 st = fragCoord.xy / iResolution.xy;
    st.y = abs(1.0 - st.y);
    
    return st;
}


float blinnWyvillCosineApproximation(float x) {
    return (4.0/9.0) * pow(x, 6.0) - (17.0/9.0) * pow(x, 4) + (22.0/9.0) * pow(x, 2);
}

float doubleCubicSeat(vec2 st, vec2 controlCoordinate) {
    return mix(
        controlCoordinate.y - controlCoordinate.y * pow(1.0 - st.x / controlCoordinate.x, 3), //case a
        controlCoordinate.y + (1.0 - controlCoordinate.y) * pow((st.x - controlCoordinate.x) / (1.0 - controlCoordinate.x), 3), //case b
        step(controlCoordinate.x, st.x)
    );
}

float doubleCubicSeatWithLinearBlend(vec2 st, float a, float b) {
    b = 1.0 - b;
    
    return mix(
        b * st.x + (1.0 - b) * a * (1.0 - pow(1.0 - st.x / a, 3.0)), // st.x <= a
        b * st.x + (1.0 - b) * (a + (1.0 - a) * pow((st.x - a) / (1.0 - a), 3.0)), // st.x > a
        step(a, st.x)
    );
}

float doubleOddPolynomialSeat(vec2 st, float a, float b, float n) {
    
    return mix(
        b - b * pow(1.0 - st.x / a, 2.0 * n + 1.0), // st.x <= a
        b + (1.0 - b) * pow((st.x - a) / (1.0 - a), 2.0 * n + 1), // st.x > a
        step(a, st.x)
    );
}

float doublePolynomialSigmoid(vec2 st, float n) {
    float x = st.x;
    float exponent = 2.0 * n;
    
    return mix(
        mix(
            pow(2.0 * x, exponent) / 2.0,
            1.0 - pow(2.0 * x - 2.0, exponent) / 2.0,
            step(0.5, x)
        ),
        mix(
            pow(2.0 * x, exponent + 1.0),
            1.0 + pow(2.0 * x - 2.0, exponent + 1) / 2.0,
            step(0.5, x)
        ),
        mod(exponent, 2.0)
    );
}

float quadraticThroughAGivenPoint(vec2 st, vec2 point) {
    float x = st.x;
    float a = point.x;
    float b = point.y;

    return ((1.0-b)/(1.0-a) - b/a) * pow(x, 2) - ((pow(a, 2) * ((1.0-b)/(1.0-a) - b/a) - b) / a) * x;
}

float exponentialEasing(vec2 st, float a) {
    float x = st.x;

    return mix(
        pow(x, 2.0 * a),
        pow(x, 1.0 / (1.0 - 2.0 * (a - 0.5))),
        step(0.5, a)
    );
}

float doubleExponentialSeat(float x, float a) {
    return mix(
        pow(2.0 * x, 1.0 - a) / 2.0,
        1.0 - pow(2.0 * (1.0 - x), 1.0 - a) / 2.0,
        step(0.5, x)
    );
}

float doubleExponentialSigmoid(float x, float a) {
    a = 1.0 - a;
    return mix(
        pow(2.0 * x, 1.0 / a) / 2.0,
        1.0 - pow(2.0 * (1.0 - x), 1.0 / a) / 2.0,
        step(0.5, x)
    );
}

float logisticSigmoid(float x, float a) {
    float epsilon = 0.00001;
    float minA = 0.0 + epsilon;
    float maxA = 1.0 - epsilon;
    a = clamp(a, epsilon, 1.0 - epsilon);
    a = 1.0 / (1.0 - a) - 1.0;

    float expression1 = 1.0 / (1.0 + exp(-2.0 * a * (x - 0.5)));
    float expression2 = 1.0 / (1.0 + exp(a));
    float expression3 = 1.0 / (1.0 + exp(-a));
    float expression4 = 1.0 / (1.0 + exp(a));

    return (expression1 - expression2) / (expression3 - expression4);
}

float circularEaseIn(float x) {
    return 1.0 - sqrt(1.0 - pow(x, 2));
}

float circularEaseOut(float x) {
    return sqrt(1.0 - pow(1.0 - x, 2));
}

float doubleCircleSigmoid(float x, float a) {
    a = clamp(a, 0.0, 1.0);

    return mix(
        a - sqrt(pow(a, 2.0) - pow(x, 2.0)),
        a + sqrt(pow(1.0 - a, 2.0) - pow(x - 1.0, 2.0)),
        step(a, x)
    );
}

float quadraticBezier(float x, vec2 point) {
    float a = clamp(point.x, 0.0, 1.0);
    float b = clamp(point.y, 0.0, 1.0);
    // preventing division by 0 errors
    a = mix(a + 0.00001, a, step(0.00001, mod(a, 0.5)));
    float t = (sqrt(pow(a, 2) + ((1.0 - 2.0 * a) * x)) - a) / (1.0 - 2.0 * a);
    return (1.0 - 2.0 * b) * pow(t, 2.0) + 2.0 * b * t;
}

float cubicBezier(float x, vec2 pointA, vec2 pointB) {
    float initialY = 0.0;
    float initialX = 0.0;
    float firstY = clamp(pointA.y, 0.0, 1.0);
    float firstX = clamp(pointA.x, 0.0, 1.0);
    float secondY = clamp(pointB.y, 0.0, 1.0);
    float secondX = clamp(pointB.x, 0.0, 1.0);
    float finalY = 1.0;
    float finalX = 1.0;

    float a = finalX - 3.0 * secondX + 3.0 * firstX - initialX;
    float b = 3.0 * secondX - 6.0 * firstX + 3.0 * initialX;
    float c = 3.0 * firstX - 3.0 * initialX;
    float d = initialX;
    float e = finalY - 3.0 * secondY + 3.0 * firstY - initialY;
    float f = 3.0 * secondY - 6.0 * firstY + 3.0 * initialY;
    float g = 3.0 * firstY - 3.0 * initialY;
    float h = initialY;

    float t = x;
    for(float i = 0.0; i < 5.0; i += 1.0) {
        float currentX = a * pow(t, 3.0) + b * pow(t, 2.0) + c * t + d;
        float slope = 1.0 / (3.0 * a * t * t + 2.0 * b * t + c);
        t -= (currentX - x) * slope;
        t = clamp(t, 0.0, 1.0);
    }

    return e * pow(t, 3.0) + f * pow(t, 2.0) + g * t + h;
}

void sway(inout vec2 rt) {
    rt.x += cos(rt.y * 10.0 + iTime) * sin(iTime * 0.00005);
    rt.y += cos(rt.x * 10.0 + iTime) * sin(iTime * 0.00005);
}


void mainImage(out vec4 fragColor, vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);
    st.x -= 0.5;
    st.x *= 2.0;
    vec2 cursorSt = normalizeCoord(iCurrentCursor.xy);

    // sway(st);

    vec3 green = vec3(0.0, 1.0, 0.0);
    vec3 blue = vec3(0.0, 0.0, 1.0);
    vec3 red = vec3(1.0, 0.0, 0.0);
    vec3 white = vec3(1.0);
    vec3 yellow = vec3(1.0, 1.0, 0.0);

    vec3 pixel = iBackgroundColor;

    float y1 = 1.0 - pow(max(0.0, abs(st.x) * 2.0 - 1.0), 0.5);
    float y2 = 1.0 - pow(max(0.0, abs(st.x) * 2.0 - 1.0), 1.0);
    float y3 = 1.0 - pow(max(0.0, abs(st.x) * 2.0 - 1.0), 1.5);
    float y4 = 1.0 - pow(max(0.0, abs(st.x) * 2.0 - 1.0), 2.0);
    float y5 = 1.0 - pow(max(0.0, abs(st.x) * 2.0 - 1.0), 2.5);
    float y6 = 1.0 - pow(max(0.0, abs(st.x) * 2.0 - 1.0), 3.0);
    float y7 = 1.0 - pow(max(0.0, abs(st.x) * 2.0 - 1.0), 3.5);
    pixel = mix(pixel, green, plot(st, y1));
    pixel = mix(pixel, green, plot(st, y2));
    pixel = mix(pixel, green, plot(st, y3));
    pixel = mix(pixel, green, plot(st, y4));
    pixel = mix(pixel, green, plot(st, y5));
    pixel = mix(pixel, green, plot(st, y6));
    pixel = mix(pixel, green, plot(st, y7));

    // pixel *= 0.85;

    apply(fragColor, pixel, fragCoord);
}
