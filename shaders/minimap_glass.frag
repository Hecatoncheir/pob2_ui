#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform sampler2D uBackground;
out vec4 fragColor;

// Расстояние до края скруглённого квадрата в долях стороны миникарты.
vec2 refractEdge(vec2 uv) {
    const float radius = 0.18;
    vec2 p = uv - 0.5;
    vec2 q = abs(p) - (0.5 - radius);
    vec2 corner = max(q, vec2(0.0));
    float depth = radius - length(corner) - min(max(q.x, q.y), 0.0);
    float bend = 1.0 - smoothstep(0.0, 0.16, depth);
    vec2 normal = sign(p) * corner / max(length(corner), 0.001);
    return uv - normal * (0.052 * bend);
}

void main() {
    vec2 uv = FlutterFragCoord().xy / uSize;
    fragColor = texture(uBackground, refractEdge(uv));
}
