// scatter() also sees `transmittance`, the share of the light that gets to the
// sample through the rest of the volume, and may change it. Here the shadows
// deepen or lift, and the faces of the cloud that the light reaches first
// darken, as they do in a cloud that scatters much of its light forward.

module powder;
import slangkit_volume;

public struct Powder : IVolumeShaderHooks
{
    [Range(0.25, 4)] [Label("Shadow depth")] float depth;
    [Range(0, 1)] [Label("Powder")] float amount;

    public override void scatter(inout VolumeScatter s)
    {
        float reaching  = pow(s.transmittance, depth);
        float powder    = 1.f - reaching * reaching;
        s.transmittance = reaching * lerp(1.f, 2.f * powder, amount);
    }
};
