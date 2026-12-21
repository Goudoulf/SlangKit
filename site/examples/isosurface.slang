// An isosurface colored by a second variable, a staple of reading a
// simulation's volume. opacity() makes the cloud solid where its density
// reaches the iso value and clear elsewhere, color() puts height on the
// surface through viridis with contour lines, and lit() keeps only part of
// the renderer's lighting, so the colors stay readable.

module isosurface;
import slangkit_volume;

// A polynomial fit of the viridis color map.
float3 viridis(float t)
{
    const float3 c0 = float3(0.2777273f, 0.0054073f, 0.3340998f);
    const float3 c1 = float3(0.1050930f, 1.4046135f, 1.3845902f);
    const float3 c2 = float3(-0.3308618f, 0.2148476f, 0.0950952f);
    const float3 c3 = float3(-4.6342305f, -5.7991010f, -19.3324410f);
    const float3 c4 = float3(6.2282699f, 14.1799334f, 56.6905526f);
    const float3 c5 = float3(4.7763850f, -13.7451454f, -65.3530326f);
    const float3 c6 = float3(-5.4354559f, 4.6458526f, 26.3124352f);
    t = saturate(t);
    return c0 + t * (c1 + t * (c2 + t * (c3 + t * (c4 + t * (c5 + t * c6)))));
}

public struct Isosurface : IVolumeShaderHooks
{
    [Range(0.05, 0.95)] [Label("Iso value")] float iso;
    [Range(0, 20)] [Label("Contours")] float contours;
    [Range(0, 1)] [Label("Lighting")] float lighting;

    float3 heightColor(float3 position)
    {
        float  height = saturate((position.y + 0.5f) / 1.1f);
        float  band   = abs(frac(height * contours) - 0.5f);
        float  line   = contours > 0.f ? smoothstep(0.42f, 0.48f, band) : 0.f;
        return lerp(viridis(height), float3(0.04f), line);
    }

    public override void opacity(inout VolumeSample s)
    {
        s.opacity = smoothstep(iso - 0.02f, iso, s.normalized);
    }

    public override void color(inout VolumeSample s)
    {
        s.color = heightColor(s.position);
    }

    public override void lit(inout VolumeSample s)
    {
        s.color = lerp(heightColor(s.position), s.color, lighting);
    }
};
