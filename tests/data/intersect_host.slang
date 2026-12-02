import slangkit_intersect;

struct Params
{
    float4x4 clipToWorld;
    float4x4 worldToClip;
    float2   viewport;
    uint     count;
    uint     caps;
};

[vk::binding(0, 0)] ConstantBuffer<Params>     params;
[vk::binding(1, 0)] StructuredBuffer<float4>   segments;
[vk::binding(2, 0)] RWStructuredBuffer<float4> hits;

Hit closest(Ray ray)
{
    Hit hit = Hit();
    for (uint i = 0u; i < params.count; i++) {
        float4 a = segments[2u * i];
        float4 b = segments[2u * i + 1u];
        intersectSphere(ray, a.xyz, a.w, hit);
        intersectCappedCone(ray, a.xyz, a.w, b.xyz, b.w, params.caps, hit);
        intersectCurveSegment(ray, a.xyz, a.w, b.xyz, b.w, hit);
    }
    return hit;
}

[shader("compute")]
[numthreads(8, 8, 1)]
void castRays(uint3 id : SV_DispatchThreadID)
{
    float2 pixel = float2(id.xy) + 0.5f;
    if (pixel.x > params.viewport.x || pixel.y > params.viewport.y)
        return;
    Hit hit = closest(unprojectRay(params.clipToWorld, pixelToNdc(pixel, params.viewport)));
    hits[id.y * uint(params.viewport.x) + id.x] =
        hit.found() ? float4(hit.normal, hit.t) : float4(0.f);
}

struct FragmentOutput
{
    float4 color : SV_Target;
    float  depth : SV_Depth;
};

[shader("fragment")]
FragmentOutput impostor(float4 position : SV_Position)
{
    Ray ray = unprojectRay(params.clipToWorld, pixelToNdc(position.xy, params.viewport));
    Hit hit = closest(ray);
    if (!hit.found())
        discard;
    float4         clip = mul(params.worldToClip, float4(ray.at(hit.t), 1.f));
    FragmentOutput out;
    out.color = float4(hit.normal * 0.5f + 0.5f, 1.f);
    out.depth = clip.z / clip.w;
    return out;
}
