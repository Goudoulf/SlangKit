// Classification: each tissue gets its own color and opacity from a bump in
// the transfer function at its value, so bone, brain and lesions show at once
// in the same scan. On the head phantom, bone is 1, brain 0.2, and denser
// tissue and lesions 0.3.

module tissues;
import slangkit_volume;

float bump(float value, float center, float halfWidth)
{
    float x = (value - center) / halfWidth;
    return saturate(1.f - x * x);
}

public struct Tissues : IVolumeShaderHooks
{
    [Label("Brain color")] float3 brainColor;
    [Range(0, 0.3)] [Label("Brain opacity")] float brain;
    [Label("Lesion color")] float3 lesionColor;
    [Range(0, 1)] [Label("Lesion opacity")] float lesion;
    [Label("Bone color")] float3 boneColor;
    [Range(0, 1)] [Label("Bone opacity")] float bone;

    public override void opacity(inout VolumeSample s)
    {
        float v   = s.normalized;
        s.opacity = brain * bump(v, 0.2f, 0.04f) + lesion * bump(v, 0.3f, 0.04f) +
                    bone * smoothstep(0.6f, 0.9f, v);
    }

    public override void color(inout VolumeSample s)
    {
        float v      = s.normalized;
        float inBrain  = bump(v, 0.2f, 0.06f);
        float inLesion = bump(v, 0.3f, 0.06f);
        float inBone   = smoothstep(0.5f, 0.9f, v);
        s.color = (brainColor * inBrain + lesionColor * inLesion + boneColor * inBone) /
                  max(inBrain + inLesion + inBone, 1e-3f);
    }
};
