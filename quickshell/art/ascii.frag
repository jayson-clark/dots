#version 440
// Draws a scalar field as characters: each cell's value picks a glyph from the
// density ramp in the atlas (dark to dense, left to right).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
	mat4 qt_Matrix;
	float qt_Opacity;
	vec2 grid;
	float glyphs;
	float gamma;
	float channel; // 0: red; 1: life, alive cells full and trails fading
	vec4 ink;
};
layout(binding = 1) uniform sampler2D field;
layout(binding = 2) uniform sampler2D atlas;

void main() {
	vec2 g = qt_TexCoord0 * grid;
	vec2 cell = floor(g);
	vec2 local = fract(g);
	vec4 f = texture(field, (cell + 0.5) / grid);
	float v = channel < 0.5 ? f.r : max(f.r, f.g * 0.55);
	v = pow(clamp(v, 0.0, 1.0), gamma);
	float index = floor(v * (glyphs - 1.0) + 0.5);
	float a = texture(atlas, vec2((index + local.x) / glyphs, local.y)).a;
	fragColor = ink * a * qt_Opacity;
}
