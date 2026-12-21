// position() runs after the renderer has projected the vertex, so it works in
// clip space: here it snaps every vertex to a coarse grid on the screen, the
// way early game consoles drew. vertex() could not do this, since it runs
// before the projection.

module snap;
import slangkit_hooks;

public struct Snap : IShaderHooks
{
    [Range(16, 320)] [Label("Grid cells across")] float cells;

    public override void position(inout VertexContext v)
    {
        float4 p = v.positionClip;
        float2 ndc = p.xy / p.w;
        ndc = round(ndc * 0.5f * cells) / (0.5f * cells);
        v.positionClip = float4(ndc * p.w, p.zw);
    }
};
