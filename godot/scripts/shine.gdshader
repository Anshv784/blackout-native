shader_type canvas_item;
// a soft diagonal highlight sweeping across, then a pause (like the web's PLAY button)
void fragment() {
	float p = fract(TIME / 3.2) * 1.8 - 0.4;
	float d = UV.x - p + (UV.y - 0.5) * 0.35;
	float k = smoothstep(0.12, 0.0, abs(d));
	COLOR = vec4(1.0, 1.0, 1.0, k * 0.42);
}
