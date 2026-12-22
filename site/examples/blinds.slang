// shadow() runs for each light on each fragment and may dim the light by
// `visibility`. This renderer has no shadow maps, so the hook makes its own
// shadow: slats between the light and the object, fixed to the light.

module blinds;
import slangkit_hooks;

public struct Blinds : IShaderHooks
{
    [Range(2, 30)] [Label("Slats")] float slats;
    [Range(0.05, 0.9)] [Label("Slat width")] float width;
    [Range(0.01, 0.5)] [Label("Softness")] float softness;
    [Range(0, 1)] [Label("Light through the slats")] float leak;

    public override void shadow(inout ShadowContext s)
    {
        // Distance across the light's direction, along an axis that tilts the slats.
        float3 across = normalize(cross(s.lightDirection, float3(0.3f, 0.f, 1.f)));
        float  u      = frac(dot(s.positionVC.xyz, across) * slats * 0.5f);
        float  open   = smoothstep(width - softness, width, u) * (1.f - smoothstep(1.f - softness, 1.f, u));
        s.visibility *= lerp(leak, 1.f, open);
    }
};
