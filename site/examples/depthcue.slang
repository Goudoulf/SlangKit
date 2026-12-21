// lit() runs after the renderer has lit a sample. Depth cueing darkens what
// is farther from the eye, a classic of scientific visualization that helps
// the eye read depth in a volume. `t` is the sample's distance along the ray.

module depthcue;
import slangkit_volume;

public struct DepthCue : IVolumeShaderHooks
{
    [Range(0, 5)] [Label("Near")] float near;
    [Range(0, 5)] [Label("Far")] float far;
    [Range(0, 1)] [Label("Darkest")] float darkest;

    public override void lit(inout VolumeSample s)
    {
        float depth = saturate((s.t - near) / max(far - near, 1e-3f));
        s.color *= lerp(1.f, darkest, depth);
    }
};
