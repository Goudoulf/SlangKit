// A renderer that stands in for light scattered more than once calls scatter()
// again for each order, and `order` says which: 0 is light straight from the
// source, with the full anisotropy and the full shadow. The later orders are
// flatter and reach further in. Weighing the two apart shows what each adds.

module orders;
import slangkit_volume;

public struct Orders : IVolumeShaderHooks
{
    [Range(0, 2)] [Label("Direct light")] float direct;
    [Range(0, 2)] [Label("Scattered light")] float scattered;

    public override void scatter(inout VolumeScatter s)
    {
        s.phase *= s.order == 0u ? direct : scattered;
    }
};
