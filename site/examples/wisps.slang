// opacity() sees the opacity the renderer's transfer function gave a sample
// and may change it. Here the thin edges of the cloud thin out further and the
// thick parts stay, so the cloud turns wispy. The renderer runs the hook on
// the way to the light too, so the shadows thin with it.

module wisps;
import slangkit_volume;

public struct Wisps : IVolumeShaderHooks
{
    [Range(0, 1)] [Label("Edge")] float edge;
    [Range(0.01, 0.5)] [Label("Softness")] float softness;

    public override void opacity(inout VolumeSample s)
    {
        s.opacity *= smoothstep(edge, edge + softness, s.normalized);
    }
};
