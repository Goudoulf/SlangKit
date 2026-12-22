// A scan is read through a window: values from level - width / 2 to
// level + width / 2 run from black to white, and the rest are clipped to one
// or the other. clip() keeps a slab of the head facing the eye, which reads
// like a slice, and opacity() and color() turn the renderer's transfer
// function into the window a radiologist sets. On the head phantom, bone is
// 1, brain 0.2, denser tissue and lesions 0.3, and fluid 0.

module window;
import slangkit_volume;

public struct Window : IVolumeShaderHooks
{
    [Range(0, 1)] [Label("Level")] float level;
    [Range(0.02, 1)] [Label("Width")] float width;
    [Range(0, 1)] [Label("Opacity")] float strength;
    [Range(-1, 1)] [Label("Slab position")] float slab;
    [Range(0.01, 2)] [Label("Slab thickness")] float thickness;

    float windowed(float value) { return saturate((value - level) / width + 0.5f); }

    public override bool clip(VolumeSample s)
    {
        return abs(s.position.z - slab) < 0.5f * thickness;
    }

    public override void opacity(inout VolumeSample s)
    {
        s.opacity = strength * windowed(s.normalized);
    }

    public override void color(inout VolumeSample s)
    {
        s.color = float3(windowed(s.normalized));
    }
};
