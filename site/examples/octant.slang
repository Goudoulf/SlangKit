// Cut an octant out of the head to see inside, as views for planning surgery
// often do. clip() decides which samples exist, so the cut stays clean from
// any angle, while opacity() and color() classify what is left: bone, brain
// and the lesions inside it.

module octant;
import slangkit_volume;

public struct Octant : IVolumeShaderHooks
{
    [Range(-1, 1)] [Label("Corner")] float3 corner;
    [Range(0, 1)] [Label("Bone opacity")] float bone;
    [Range(0, 0.3)] [Label("Brain opacity")] float brain;

    public override bool clip(VolumeSample s)
    {
        return !all(s.position > corner);
    }

    public override void opacity(inout VolumeSample s)
    {
        float v       = s.normalized;
        float inBrain = saturate(1.f - abs(v - 0.2f) / 0.05f);
        float lesion  = saturate(1.f - abs(v - 0.3f) / 0.05f);
        s.opacity = bone * smoothstep(0.6f, 0.9f, v) + brain * inBrain + 0.8f * lesion;
    }

    public override void color(inout VolumeSample s)
    {
        float v = s.normalized;
        s.color = v > 0.6f ? float3(0.93f, 0.89f, 0.8f)
                : v > 0.25f ? float3(0.95f, 0.25f, 0.2f)
                            : float3(0.8f, 0.55f, 0.55f);
    }
};
