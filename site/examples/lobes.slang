// scatter() runs for every light on every sample that a volume renderer lights.
// `phase` is how much of the light the sample turns toward the eye, where 1 is
// what a medium that scatters evenly in all directions would. The renderer
// fills it in from its own phase function, a single forward lobe. This adds a
// backward one, so the cloud also glows when the sun is behind the viewer.

module lobes;
import slangkit_volume;

public struct Lobes : IVolumeShaderHooks
{
    [Range(0, 0.9)] [Label("Backward lobe")] float back;
    [Range(0, 1)] [Label("Its share of the light")] float share;

    public override void scatter(inout VolumeScatter s)
    {
        s.phase = lerp(s.phase, henyeyGreenstein(s.cosine, -back), share);
    }
};
