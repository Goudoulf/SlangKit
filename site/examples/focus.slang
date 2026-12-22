// Focus and context: a region of interest keeps its color and gets an
// outline, and the rest is desaturated and dimmed, as a lesion or an implant
// is shown against the anatomy around it. color() picks the region by the
// point in model coordinates, and lit() dims the context after lighting, so
// its shape still reads.

module focus;
import slangkit_hooks;

public struct Focus : IShaderHooks
{
    [Range(-1, 1)] [Label("Center")] float3 center;
    [Range(0.05, 1)] [Label("Radius")] float radius;
    [Label("Region color")] float3 regionColor;
    [Label("Outline color")] float3 outlineColor;
    [Range(0, 1)] [Label("Context brightness")] float context;

    float reach(FragmentContext f) { return distance(f.positionMC, center) / radius; }

    public override void color(inout FragmentContext f)
    {
        if (reach(f) < 1.f)
            f.diffuseColor = regionColor;
    }

    public override void lit(inout FragmentContext f)
    {
        float d = reach(f);
        if (d >= 1.f) {
            float gray  = dot(f.color.rgb, float3(0.2126f, 0.7152f, 0.0722f));
            f.color.rgb = float3(gray * context);
        }
        float outline = 1.f - smoothstep(0.f, 0.06f, abs(d - 1.f));
        f.color.rgb   = lerp(f.color.rgb, outlineColor, outline);
    }
};
