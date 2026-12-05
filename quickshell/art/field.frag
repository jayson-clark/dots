#version 440
// Scalar fields for the desk's ASCII art, evaluated once per character cell.
// mode 0: interference of moving sources   mode 1: domain-warped smoke
// mode 2: harmonograph traced by a moving pen
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
	mat4 qt_Matrix;
	float qt_Opacity;
	float time;
	float mode;
	float ratio; // field width over height, so shapes stay round
	float seed;
};

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; }
	return v;
}

float waves(vec2 p, float t) {
	float v = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		vec2 s = vec2(ratio * (0.5 + 0.32 * sin(t * (0.07 + 0.03 * k) + k * 2.1)), 0.5 + 0.34 * cos(t * (0.05 + 0.02 * k) + k));
		float d = length(p - s);
		v += cos(d * 38.0 - t * (0.9 + 0.2 * k)) / (1.0 + d * 4.0);
	}
	return clamp(v / 3.2 + 0.5, 0.0, 1.0);
}

float smoke(vec2 p, float t) {
	p *= 2.2;
	vec2 q = vec2(fbm(p + vec2(0.0, t * 0.04)), fbm(p + vec2(5.2, 1.3) - t * 0.03));
	vec2 r = vec2(fbm(p + 3.5 * q + vec2(1.7, 9.2) + t * 0.05), fbm(p + 3.5 * q + vec2(8.3, 2.8)));
	float v = fbm(p + 3.0 * r);
	return smoothstep(0.25, 0.85, v);
}

float harmonograph(vec2 p, float t) {
	// A slowly decaying two-pendulum figure; the pen's recent path glows.
	vec2 c = vec2(ratio * 0.5, 0.5);
	float v = 0.0;
	for (int i = 0; i < 140; i++) {
		float s = t * 0.35 - float(i) * 0.045;
		float d = exp(-0.004 * mod(s, 240.0));
		vec2 pen = c + vec2(
			0.42 * ratio * 0.5 * (sin(2.01 * s + 0.3 * sin(t * 0.02)) * d + 0.35 * sin(3.0 * s + 1.2) * d),
			0.40 * (sin(3.0 * s + 1.3) * d + 0.2 * sin(2.0 * s) * d));
		float dist = length(p - pen);
		v += exp(-dist * dist * 2600.0) * (1.0 - float(i) / 140.0);
	}
	return clamp(v * 0.9, 0.0, 1.0);
}

void main() {
	vec2 p = vec2(qt_TexCoord0.x * ratio, qt_TexCoord0.y);
	float v = mode < 0.5 ? waves(p, time) : (mode < 1.5 ? smoke(p, time) : harmonograph(p, time));
	fragColor = vec4(v, v, v, 1.0);
}
