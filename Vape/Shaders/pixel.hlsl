Texture2D Scene : register(t0);
SamplerState Linear : register(s0);

cbuffer Params : register(b0)
{
	float time;
	float2 resolution;
	float2 mouse;
};

cbuffer User : register(b1)
{
	float3 firstColor;
	float pattern;
	float3 secondColor;
	float speed;
	float3 thirdColor;
	float scale;
	float dots;
	float split;
	float opacity;
};

static const float3 Ink = float3(0.12, 0.03, 0.28);
static const float3 KeyColor = float3(1, 0, 1);
static const float3 Shade = float3(0.04, 0.04, 0.06);

float random(float2 spot)
{
	return frac(sin(dot(spot, float2(127.1, 311.7))) * 43758.5453);
}

float noise(float2 spot)
{
	float2 cell = floor(spot);
	float2 inside = smoothstep(0, 1, spot - cell);
	float top = lerp(random(cell), random(cell + float2(1, 0)), inside.x);
	float bottom = lerp(random(cell + float2(0, 1)), random(cell + float2(1, 1)), inside.x);
	return lerp(top, bottom, inside.y);
}

float clouds(float2 spot)
{
	float large = noise(spot);
	float medium = noise(spot * 2.1 + 7);
	float small = noise(spot * 4.3 + 19);
	return large * 0.55 + medium * 0.3 + small * 0.15;
}

float3 mixColors(float amount, float shine)
{
	float3 color = lerp(firstColor, secondColor, saturate(amount));
	return lerp(color, thirdColor, saturate(shine));
}

float3 galaxy(float2 spot, float now)
{
	float amount = clouds(spot * 0.8 + float2(now * 0.1, now * 0.05));
	float2 cell = floor(spot * 9);
	float2 inside = frac(spot * 9) - 0.5;
	float twinkle = 0.5 + 0.5 * sin(now * 4 + random(cell) * 40);
	float isStar = step(0.86, random(cell + 3));
	float star = isStar * twinkle * smoothstep(0.35, 0, length(inside));
	return mixColors(smoothstep(0.35, 0.75, amount), star) * (0.55 + amount * 0.8);
}

float3 aurora(float2 spot, float now)
{
	float curtain = noise(float2(spot.x * 1.4 + noise(float2(spot.y * 0.5, now * 0.4)) * 2, now * 0.3));
	float streaks = noise(float2(spot.x * 9, now * 0.6));
	float glow = smoothstep(0.25, 0.8, curtain) * (0.6 + streaks * 0.5);
	return mixColors(0.5 + 0.5 * sin(spot.y * 0.8 + now * 0.5), glow * 0.35) * (0.35 + glow);
}

float3 lava(float2 spot, float now)
{
	float amount = clouds(spot + float2(clouds(spot * 1.5 - now * 0.1) * 2, now * 0.25));
	float crack = smoothstep(0.12, 0, abs(amount - 0.5));
	return mixColors(crack, crack * crack * 0.8) * (0.35 + crack);
}

float3 paintPattern(float2 pixel)
{
	float2 spot = pixel / 60 * scale;
	float now = time * speed;
	float3 color = lava(spot, now);
	if (pattern < 1.5) color = galaxy(spot, now);
	else if (pattern < 2.5) color = aurora(spot, now);
	return color;
}

float3 readScene(float2 uv)
{
	float3 color = Scene.Sample(Linear, uv).rgb;
	if (split > 0)
	{
		float2 shift = (uv - 0.5) * split * 0.02;
		color.r = Scene.Sample(Linear, uv + shift).r;
		color.b = Scene.Sample(Linear, uv - shift).b;
	}

	return color;
}

float3 printDots(float3 color, float2 pixel)
{
	float frame = floor(time * 12);
	float2 jitter = float2(random(frame), random(frame + 5)) * 2;
	float2 turned = float2(pixel.x + pixel.y, pixel.x - pixel.y) * 0.7071 + jitter;
	float distance = length(frac(turned / 6) - 0.5);
	float darkness = 1 - dot(color, float3(0.3, 0.59, 0.11));
	float dotShape = smoothstep(0.08, -0.08, distance - darkness * 0.42);
	return lerp(color, Ink, dotShape * dots * 0.5);
}

float4 main(float4 position : SV_Position, float2 uv : TEXCOORD0) : SV_Target
{
	float2 pixel = uv * resolution;
	float3 scene = Scene.Sample(Linear, uv).rgb;
	float keyDistance = distance(scene, KeyColor);
	float isFill = pattern > 0.5 ? 1 - smoothstep(0.12, 0.25, keyDistance) : 0;

	float3 color = readScene(uv);
	if (dots > 0)
	{
		color = printDots(color, pixel);
	}

	if (isFill > 0)
	{
		float3 behind = lerp(color, Shade, isFill);
		color = lerp(behind, paintPattern(pixel), isFill * opacity);
	}

	return float4(saturate(color), 1);
}
