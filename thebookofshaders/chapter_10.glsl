// helper functions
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

vec2 normalizeFullCoord(vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);
    st.x *= iResolution.x / iResolution.y;
    st = st * 2.0 - 1.0;
    st.x -= 0.5;
    return st;
}

float plot(vec2 st, float pct) {
    float smoothness = 0.01;
    return smoothstep(pct - smoothness, pct, st.y)
        - smoothstep(pct, pct + smoothness, st.y);
}

float insideRect(vec2 position, vec2 size, vec2 st, float smoothness) {
    vec2 halfSize = size / 2.0;
    vec2 bottomLeft = position - halfSize;
    vec2 topRight = position + halfSize;

    vec2 bl = smoothstep(bottomLeft - smoothness,bottomLeft  + smoothness , st);
    vec2 tr = smoothstep(st - smoothness,st  + smoothness , topRight);
    return bl.x * bl.y * tr.x * tr.y;
}

// colors
vec3 black = vec3(0.01);
vec3 white = vec3(0.95);

// chapter functions
float rand(float x) {
    return abs(fract(sin(x) * 100000.0));
}

float rand2(vec2 st) {
    return abs(fract(sin(dot(st, vec2(1239.0, 128.0))) * 100000.0));
}

vec2 truchetPattern(vec2 st, float index) {
    index = fract((index - 0.5) * 2.0);
    if (index > 0.5) {
        st = vec2(1.0) - st;
    } else if (index > 0.25) {
        st.x = 1.0 - st.x;
    } else if (index > 0.0) {
        st = 1.0 - vec2(1.0 - st.x, st.y);
    }

    return st;
}

// chapter parts
vec3 random(vec3 pixel, vec2 fragCoord) {
    vec2 st = normalizeFullCoord(fragCoord);
    st *= 2.0;
    float y = fract(sin(st.x) * 100000.0);

    pixel = mix(pixel, white, plot(st, y));

    return pixel;
}

vec3 controllingChaos(vec3 pixel, vec2 fragCoord) {
    vec2 st = normalizeFullCoord(fragCoord);
    st.x *= 3.;
    st.y += 0.5;

    float y = rand(st.x);
    y = rand(st.x) * rand(st.x);
    y = sqrt(rand(st.x));
    y = pow(rand(st.x), 5.0);

    pixel = mix(pixel, white, plot(st, y));
    return pixel;
}

vec3 twoDRandom(vec3 pixel, vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);
    vec3 randomGray = vec3(rand2(st));

    pixel = randomGray;

    return pixel;
}

vec3 usingTheChaos(vec3 pixel, vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);


    st *= 10.0;

    // animate
    st = (st - vec2(5.0)) * (abs(sin(iTime * 0.2)) + 0.5);
    st += vec2(iTime * 0.4, 0.0);

    vec2 iPos = floor(st);
    vec2 fPos = fract(st);
    vec2 tile = truchetPattern(fPos, rand2(iPos));

    // maze
    // pixel = vec3(rand2(iPos), rand2(iPos - 0.5), rand2(iPos + 0.5));
    // pixel = vec3(fPos, 0.);
    float width = 0.02;
    float mazePct = smoothstep(tile.x - width, tile.x, tile.y) - smoothstep(tile.x, tile.x + width, tile.y);
    // pixel = mix(pixel, white, mazePct);

    // circles
    float circlePct = (step(length(tile), 0.6) - step(length(tile), 0.4)) + (step(length(tile - vec2(1.0)), 0.6) - step(length(tile - vec2(1.0)), 0.4));
    pixel = mix(pixel, white, circlePct);

    // triangles
    float trianglePct = step(tile.x, tile.y);
    // pixel = mix(pixel, white, trianglePct);
    
    return pixel;
}

vec3 barcodeAnimation(vec3 pixel, vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);

    st.y *= 2.0;
    float yPos = floor(st.y);
    vec2 fPos = fract(st);
    float speed = iTime * 0.2;

    if (yPos == 0) {
        fPos.x += speed;
        float random = rand(fPos.x + 0.0001);
        vec3 color = vec3(1.0 - step(0.2, random));

        pixel = color;
    } else if (yPos == 1) {
        fPos.x -= speed;
        float random = rand(fPos.x);
        vec3 color = vec3(1.0 - step(0.2, random));

        pixel = color;
    }

    return pixel;
}

vec3 froggerRoad(vec3 pixel, vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);
    st.y *= 100.;
    st.x *= 100.;

    vec2 iPos = floor(st);
    vec2 fPos = fract(st);
    float speed = floor(iTimeCursorChange - iTime);
    iPos.x -= speed;

        // iPos.x -= 1.0;
    for (float i = 0.0; i < iPos.y; i += 1.0) {
        float random = rand2(iPos);

        if (random > 0.9) {
            vec2 position = vec2(0.5, 0.5);
            vec2 size = vec2(0.9, 0.9);
            float rectPct = insideRect(position, size, fPos, 0.00001);
            pixel = mix(pixel, white, rectPct);
        }
    }

    return pixel;
}

vec3 otherInteresting(vec3 pixel, vec2 fragCoord) {
    vec2 st = normalizeCoord(fragCoord);
    float randomX = rand(st.x + fract(iTime)) * 0.0025;
    float randomY = rand(st.y + fract(iTime)) * 0.0025;
    st -= vec2(randomX, randomY);
    vec2 position = vec2(0.5);
    vec2 size = vec2(0.1);
    float rectPct = insideRect(position, size, st, 0.0001);
    pixel = mix(pixel, white, rectPct);
   
    return pixel;
}

vec3 masterRandom(vec3 pixel, vec2 fragCoord) {

    // pixel = barcodeAnimation(pixel, fragCoord);
    // pixel = froggerRoad(pixel, fragCoord);
    pixel = otherInteresting(pixel, fragCoord);
    
    return pixel;
}

void mainImage(out vec4 fragColor, vec2 fragCoord) {
    vec3 pixel = black;

    // pixel = random(pixel, fragCoord);
    // pixel = controllingChaos(pixel, fragCoord);
    // pixel = twoDRandom(pixel, fragCoord);
    // pixel = usingTheChaos(pixel, fragCoord);
    pixel = masterRandom(pixel, fragCoord);
    
    apply(fragColor, pixel, fragCoord);
}
