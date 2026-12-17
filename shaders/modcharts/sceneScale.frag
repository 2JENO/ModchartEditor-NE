#pragma header

uniform float sceneScale;
uniform float sceneX;
uniform float sceneY;
uniform float sceneAngle;

void main()
{
	vec2 textureSize = openfl_TextureSize;
	vec2 centeredPixels = (openfl_TextureCoordv - vec2(0.5)) * textureSize - vec2(sceneX, sceneY);
	float angle = radians(sceneAngle);
	vec2 rotatedPixels = vec2(
		cos(angle) * centeredPixels.x + sin(angle) * centeredPixels.y,
		-sin(angle) * centeredPixels.x + cos(angle) * centeredPixels.y
	);
	vec2 sourceUV = (rotatedPixels / max(sceneScale, 0.01)) / textureSize + vec2(0.5);

	if (sourceUV.x < 0.0 || sourceUV.x > 1.0 || sourceUV.y < 0.0 || sourceUV.y > 1.0) {
		gl_FragColor = vec4(0.0);
		return;
	}

	gl_FragColor = flixel_texture2D(bitmap, sourceUV);
}
