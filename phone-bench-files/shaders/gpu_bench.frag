// shaders/gpu_bench.frag
#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uSeed;
out vec4 fragColor;

void main() {
    vec2 uv = FlutterFragCoord().xy / uSize;
    vec3 v = vec3(uv, uSeed);
    float acc = 0.0;

    // 常量次数的非线性迭代,防止被优化掉
    for (int i = 0; i < 400; i++) {
        v = fract(v * 1.173 + 0.017);
        acc += dot(v, v);
    }

    fragColor = vec4(vec3(fract(acc)), 1.0);
}