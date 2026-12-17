#pragma header

uniform float layoutColumns;
uniform float layoutRows;
uniform float layoutScale;
uniform float layoutShape;
uniform float layoutMirror;
uniform float layoutMode;
uniform float layoutProgress;
uniform float layoutRotation;

vec4 emptyPixel()
{
	return vec4(0.0);
}

vec2 rotatePoint(vec2 point, float angle)
{
	float cosine = cos(angle);
	float sine = sin(angle);
	return vec2(cosine * point.x + sine * point.y, -sine * point.x + cosine * point.y);
}

bool insideShape(vec2 point, float width, float height)
{
	if (abs(point.x) > width * 0.5 || abs(point.y) > height * 0.5)
		return false;

	vec2 shapeUV = vec2(point.x / max(width, 1.0), point.y / max(height, 1.0)) + vec2(0.5);
	if (layoutShape == 1.0 && dot((shapeUV - vec2(0.5)) * 2.0, (shapeUV - vec2(0.5)) * 2.0) > 1.0)
		return false;
	if (layoutShape == 2.0 && abs(shapeUV.x - 0.5) + abs(shapeUV.y - 0.5) > 0.5)
		return false;
	if (layoutShape == 3.0 && abs(shapeUV.x - 0.5) > (1.0 - shapeUV.y) * 0.5)
		return false;
	if (layoutShape == 4.0 && abs(shapeUV.x - 0.5) * 1.732 + abs(shapeUV.y - 0.5) > 0.866)
		return false;
	return true;
}

void main()
{
	vec2 screenPixels = openfl_TextureSize;
	float aspect = screenPixels.x / screenPixels.y;
	float angle = layoutRotation * 0.017453292519943295;
	vec2 sourceUV;

	if (layoutMode < 0.5) {
		vec2 copies = max(vec2(layoutColumns, layoutRows), vec2(1.0));
		vec2 cellPixels = screenPixels / copies;
		float targetWidth = min(cellPixels.x, cellPixels.y * aspect) * clamp(layoutScale, 0.05, 1.0);
		float windowWidth = mix(screenPixels.x, targetWidth, clamp(layoutProgress, 0.0, 1.0));
		float windowHeight = windowWidth / aspect;
		vec2 uvPixels = openfl_TextureCoordv * screenPixels;

		for (int row = 0; row < 4; row++) {
			if (float(row) >= layoutRows) continue;
			for (int column = 0; column < 4; column++) {
				if (float(column) >= layoutColumns) continue;
				vec2 cellIndex = vec2(float(column), float(row));
				vec2 center = mix(vec2(0.5), (cellIndex + vec2(0.5)) / copies, clamp(layoutProgress, 0.0, 1.0));
				vec2 localPixels = rotatePoint(uvPixels - center * screenPixels, angle);
				if (!insideShape(localPixels, windowWidth, windowHeight))
					continue;

				sourceUV = localPixels / vec2(windowWidth, windowHeight) + vec2(0.5);
				if (sourceUV.x < 0.0 || sourceUV.x > 1.0 || sourceUV.y < 0.0 || sourceUV.y > 1.0)
					continue;
				if (layoutMirror > 0.5 && mod(cellIndex.x + cellIndex.y, 2.0) >= 1.0)
					sourceUV.x = 1.0 - sourceUV.x;
				gl_FragColor = flixel_texture2D(bitmap, sourceUV);
				return;
			}
		}

		gl_FragColor = emptyPixel();
		return;
	}

	float progress = clamp(layoutProgress, 0.0, 1.0);
	float windowWidth = mix(min(screenPixels.x, screenPixels.y * aspect), min(screenPixels.x * 0.5, screenPixels.y * aspect * 0.5), progress) * clamp(layoutScale, 0.05, 1.0);
	float windowHeight = windowWidth / aspect;
	vec2 uvPixels = openfl_TextureCoordv * screenPixels;

	for (int i = 0; i < 4; i++) {
		float index = float(i);
		vec2 startCenter;
		vec2 endCenter;
		if (i == 0) {
			startCenter = layoutMode < 1.5 ? vec2(0.5, 0.5) : vec2(0.25, 0.25);
			endCenter = layoutMode < 1.5 ? vec2(0.25, 0.25) : vec2(0.75, 0.75);
		} else if (i == 1) {
			startCenter = layoutMode < 1.5 ? vec2(0.5, 0.5) : vec2(0.75, 0.25);
			endCenter = layoutMode < 1.5 ? vec2(0.75, 0.25) : vec2(0.25, 0.75);
		} else if (i == 2) {
			startCenter = layoutMode < 1.5 ? vec2(0.5, 0.5) : vec2(0.25, 0.75);
			endCenter = layoutMode < 1.5 ? vec2(0.25, 0.75) : vec2(0.75, 0.25);
		} else {
			startCenter = layoutMode < 1.5 ? vec2(0.5, 0.5) : vec2(0.75, 0.75);
			endCenter = layoutMode < 1.5 ? vec2(0.75, 0.75) : vec2(0.25, 0.25);
		}

		vec2 center = mix(startCenter, endCenter, progress);
		vec2 localPixels = rotatePoint(uvPixels - center * screenPixels, angle);
		if (!insideShape(localPixels, windowWidth, windowHeight))
			continue;

		sourceUV = localPixels / vec2(windowWidth, windowHeight) + vec2(0.5);
		if (layoutMirror > 0.5 && mod(index, 2.0) >= 1.0)
			sourceUV.x = 1.0 - sourceUV.x;
		gl_FragColor = flixel_texture2D(bitmap, sourceUV);
		return;
	}

	gl_FragColor = emptyPixel();
}
