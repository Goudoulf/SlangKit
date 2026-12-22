// An x-ray look for anatomy shown as context. Surfaces that face the eye
// fade and their outlines glow, the way vessels or an organ are drawn around
// the structure that matters. lit() replaces the lit color, keeping as much
// of the shading as asked.

module xray;
import slangkit_hooks;

public struct XRay : IShaderHooks
{
    [Label("Glow color")] float3 glow;
    [Range(0.5, 8)] [Label("Edge sharpness")] float sharpness;
    [Range(0, 1)] [Label("Shading kept")] float kept;

    public override void lit(inout FragmentContext f)
    {
        float3 toEye = normalize(-f.positionVC.xyz);
        float  edge  = pow(1.f - abs(dot(normalize(f.normalVC), toEye)), sharpness);
        f.color.rgb  = glow * edge + kept * (1.f - edge) * f.color.rgb;
    }
};
