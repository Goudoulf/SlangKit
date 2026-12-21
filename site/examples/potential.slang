// A field evaluated on the surface: the electric potential of two point
// charges inside the object, through a diverging color map, with
// equipotential lines and the zero line drawn heavier. The renderer hands
// hooks the fragment's point in model coordinates, so the field stays fixed
// to the object as it turns.

module potential;
import slangkit_hooks;

public struct Potential : IShaderHooks
{
    [Range(0, 1.5)] [Label("Separation")] float separation;
    [Range(-1, 1)] [Label("Second charge")] float second;
    [Range(0.2, 4)] [Label("Color range")] float range;
    [Range(2, 40)] [Label("Lines")] float lines;

    public override void color(inout FragmentContext f)
    {
        float3 a = float3(0.5f * separation, 0.15f, 0.f);
        float3 b = float3(-0.5f * separation, -0.15f, 0.f);
        float  v = 1.f / max(distance(f.positionMC, a), 0.05f) +
                   second / max(distance(f.positionMC, b), 0.05f);

        // Cool to warm through a light gray, after Moreland's diverging map.
        float  x    = clamp(v / range, -1.f, 1.f);
        float3 cool = float3(0.23f, 0.3f, 0.75f);
        float3 warm = float3(0.71f, 0.02f, 0.15f);
        float3 mid  = float3(0.87f);
        float3 c    = x < 0.f ? lerp(mid, cool, -x) : lerp(mid, warm, x);

        float spacing = 2.f * range / lines;
        float band    = abs(frac(v / spacing + 0.5f) - 0.5f);
        float line    = 1.f - smoothstep(0.03f, 0.07f, band);
        float zero    = 1.f - smoothstep(0.02f, 0.05f, abs(v) / range);
        f.diffuseColor = lerp(c, float3(0.05f), max(0.6f * line, zero));
    }
};
