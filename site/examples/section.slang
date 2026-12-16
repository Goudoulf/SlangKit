// The other volume hooks work on the same samples. clip() cuts the cloud with
// a plane, and the renderer asks it again on the way to the light, so the part
// that is cut away casts no shadow. scatter() then lights the cut face by
// where it lies: `sample` is the sample the light is scattered at.

module section;
import slangkit_volume;

public struct Section : IVolumeShaderHooks
{
    [Range(-1, 1)] [Label("Plane position")] float plane;
    [Range(0, 3)] [Label("Glow at the cut")] float glow;

    public override bool clip(VolumeSample s)
    {
        return s.position.x < plane;
    }

    public override void scatter(inout VolumeScatter s)
    {
        float atCut = saturate(1.f - (plane - s.sample.position.x) / 0.15f);
        s.phase *= 1.f + glow * atCut;
    }
};
