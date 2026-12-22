// Uncertainty shown by leaving pixels out. Where the measured value is less
// certain, clip() drops more of the surface in an ordered dither, so the
// shape stays readable and the certain parts stay solid. color() maps the
// value itself through viridis.

module uncertainty;
import slangkit_hooks;

static const float kBayer[16] = { 0.f, 8.f, 2.f, 10.f, 12.f, 4.f, 14.f, 6.f,
                                  3.f, 11.f, 1.f, 9.f, 15.f, 7.f, 13.f, 5.f };

// A polynomial fit of the viridis color map.
float3 viridis(float t)
{
    const float3 c0 = float3(0.2777273f, 0.0054073f, 0.3340998f);
    const float3 c1 = float3(0.1050930f, 1.4046135f, 1.3845902f);
    const float3 c2 = float3(-0.3308618f, 0.2148476f, 0.0950952f);
    const float3 c3 = float3(-4.6342305f, -5.7991010f, -19.3324410f);
    const float3 c4 = float3(6.2282699f, 14.1799334f, 56.6905526f);
    const float3 c5 = float3(4.7763850f, -13.7451454f, -65.3530326f);
    const float3 c6 = float3(-5.4354559f, 4.6458526f, 26.3124352f);
    t = saturate(t);
    return c0 + t * (c1 + t * (c2 + t * (c3 + t * (c4 + t * (c5 + t * c6)))));
}

public struct Uncertainty : IShaderHooks
{
    [Range(0, 1)] [Label("Uncertainty")] float amount;
    [Range(1, 8)] [Label("Dot size")] float dotSize;

    // The measured value, and how uncertain it is: least at the bottom of the
    // object, most at the top.
    float value(float3 p) { return 0.5f + 0.5f * sin(3.f * p.x + 1.f) * cos(2.5f * p.y); }
    float spread(float3 p) { return smoothstep(-0.8f, 0.8f, p.y); }

    public override bool clip(inout FragmentContext f)
    {
        uint2 cell = uint2(f.fragCoord.xy / dotSize) & 3u;
        float threshold = (kBayer[cell.y * 4u + cell.x] + 0.5f) / 16.f;
        return threshold >= amount * spread(f.positionMC);
    }

    public override void color(inout FragmentContext f)
    {
        f.diffuseColor = viridis(value(f.positionMC));
    }
};
