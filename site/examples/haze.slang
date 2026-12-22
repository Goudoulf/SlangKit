// output() sees the march's result once per pixel: the color and opacity it
// gathered, premultiplied, and where along the ray it first became visible.
// Here the farther parts of the cloud fade into haze.

module haze;
import slangkit_volume;

public struct Haze : IVolumeShaderHooks
{
    [Label("Haze color")] float3 hazeColor;
    [Range(0, 1)] [Label("Amount")] float amount;
    [Range(0, 5)] [Label("Near")] float near;
    [Range(0, 5)] [Label("Far")] float far;

    public override void output(inout VolumeResult r)
    {
        float t     = r.visible ? r.tVisible : r.tHit;
        float hazed = amount * saturate((t - near) / max(far - near, 1e-3f));
        r.color.rgb = lerp(r.color.rgb, hazeColor * r.color.a, hazed);
    }
};
