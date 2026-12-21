// color() sets a sample's color before the renderer lights it. Here the cloud
// takes a color by height, from the base to the top, and the renderer's
// lighting and shadows still apply to it.

module dye;
import slangkit_volume;

public struct Dye : IVolumeShaderHooks
{
    [Label("Base color")] float3 baseColor;
    [Label("Top color")] float3 topColor;

    public override void color(inout VolumeSample s)
    {
        float height = smoothstep(-0.5f, 0.6f, s.position.y);
        s.color *= lerp(baseColor, topColor, height);
    }
};
