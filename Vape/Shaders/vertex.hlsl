struct Corner
{
	float4 position : SV_Position;
	float2 uv : TEXCOORD0;
};

Corner main(uint id : SV_VertexID)
{
	Corner corner;
	corner.uv = float2((id << 1) & 2, id & 2);
	corner.position = float4(corner.uv.x * 2 - 1, 1 - corner.uv.y * 2, 0, 1);
	return corner;
}
