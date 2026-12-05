#version 440
// One generation of Conway's Life. r: alive, g: a trail that fades after death.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
	mat4 qt_Matrix;
	float qt_Opacity;
	vec2 grid;
	float reset;
	float seed;
};
layout(binding = 1) uniform sampler2D previous;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed * 17.0) * 43758.5453); }

void main() {
	vec2 cell = floor(qt_TexCoord0 * grid);
	if (reset > 0.5) {
		float alive = hash(cell) < 0.3 ? 1.0 : 0.0;
		fragColor = vec4(alive, alive, 0.0, 1.0);
		return;
	}
	float n = 0.0;
	for (int dy = -1; dy <= 1; dy++)
		for (int dx = -1; dx <= 1; dx++) {
			if (dx == 0 && dy == 0) continue;
			vec2 c = mod(cell + vec2(dx, dy), grid);
			n += texture(previous, (c + 0.5) / grid).r > 0.5 ? 1.0 : 0.0;
		}
	vec4 self = texture(previous, (cell + 0.5) / grid);
	bool alive = self.r > 0.5;
	float next = (n == 3.0 || (alive && n == 2.0)) ? 1.0 : 0.0;
	fragColor = vec4(next, max(next, self.g * 0.86), 0.0, 1.0);
}
