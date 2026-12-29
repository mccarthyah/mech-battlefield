shader_type spatial;
render_mode unshaded, fog_disabled;
uniform float span;
uniform bool depth_pass;
void fragment() {
	vec3 data = normalize(NORMAL) * 0.5 + 0.5;
	if (depth_pass) {
		data = vec3(clamp(0.5 + (VERTEX.z / span + 5.0), 0.0, 1.0));
	}
	// Encode linear data verbatim in the sRGB viewport readback.
	ALBEDO = OUTPUT_IS_SRGB ? data : mix(data / 12.92, pow((data + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), data));
}
