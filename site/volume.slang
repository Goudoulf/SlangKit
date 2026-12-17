// The renderer's volume program. It marches a cloud with marchVolume() and lights every sample
// from one direction: how much of the light gets to the sample, and how much of that the cloud
// turns toward the eye. A user's module changes both in IVolumeShaderHooks::scatter(), and the
// samples themselves in clip(), opacity(), color(), lit() and output().

import slangkit_volume;

type_param U : IVolumeShaderHooks;
typealias Default_IVolumeShaderHooks = DefaultVolumeShaderHooks;

struct Scene
{
    float4 eye;
    float4 right;
    float4 up;
    float4 forward;
    float4 lightDirection;
    float2 viewport;
    float  extinction;
    float  anisotropy;
};

[vk::binding(0, 0)] ConstantBuffer<Scene> scene;
[vk::binding(0, 1)] ConstantBuffer<VolumeHookBlock<U>> hookBlock;

static const float  kStep         = 0.045f;
static const uint   kLightSteps   = 5u;
static const float  kLightStep    = 0.06f;
static const float  kLightGrowth  = 1.6f;
static const uint   kOrders       = 3u;
static const float  kOrderWeights = 1.75f;
static const float3 kSunlight     = float3(2.6f, 2.45f, 2.2f);
static const float3 kSkylight     = float3(0.2f, 0.27f, 0.38f);

// The cloud fills the box from -1 to 1, which is the volume's texture space from 0 to 1.
static const float4x4 kWorldToTexture = float4x4(0.5f, 0.f, 0.f, 0.5f,
                                                 0.f, 0.5f, 0.f, 0.5f,
                                                 0.f, 0.f, 0.5f, 0.5f,
                                                 0.f, 0.f, 0.f, 1.f);
static const float4x4 kTextureToWorld = float4x4(2.f, 0.f, 0.f, -1.f,
                                                 0.f, 2.f, 0.f, -1.f,
                                                 0.f, 0.f, 2.f, -1.f,
                                                 0.f, 0.f, 0.f, 1.f);

float puff(float3 p, float3 center, float radius)
{
    float3 offset = (p - center) / radius;
    float  inside = max(1.f - dot(offset, offset), 0.f);
    return inside * inside * inside;
}

// A few puffs with a flat base and their edges broken up, between 0 for clear air and 1 for the
// thickest cloud.
float density(float3 texCoord)
{
    float3 p = 2.f * texCoord - 1.f;
    float3 q = p + 0.09f * sin(4.1f * p.yzx + float3(0.f, 1.3f, 2.1f)) +
               0.035f * sin(10.3f * p.zxy + float3(1.7f, 0.4f, 2.9f));
    float cloud = puff(q, float3(-0.3f, -0.12f, 0.04f), 0.46f) +
                  puff(q, float3(0.28f, -0.14f, -0.06f), 0.48f) +
                  puff(q, float3(0.f, 0.1f, 0.f), 0.46f) +
                  puff(q, float3(-0.08f, -0.16f, 0.3f), 0.38f) +
                  puff(q, float3(0.1f, -0.12f, -0.32f), 0.38f) +
                  puff(q, float3(0.18f, 0.3f, 0.08f), 0.3f) +
                  puff(q, float3(-0.2f, 0.26f, -0.06f), 0.28f);
    cloud += 0.13f * sin(13.f * q.x) * sin(13.f * q.y) * sin(13.f * q.z) +
             0.06f * sin(29.f * q.x + 1.f) * sin(29.f * q.y + 2.f) * sin(29.f * q.z);
    cloud *= smoothstep(-0.46f, -0.28f, p.y);
    return smoothstep(0.24f, 0.5f, cloud);
}

struct Cloud : IVolumeSampler
{
    typealias Cursor = float3;
    VolumeGrid grid()
    {
        VolumeGrid g = VolumeGrid();
        g.dims       = float3(128.f);
        g.spacing    = float3(2.f / 127.f);
        return g;
    }
    float3 locate(float3 texCoord) { return texCoord; }
    float4 sample(float3 c) { return float4(density(c), 0.f, 0.f, 0.f); }
    // Scattering needs no normal, so the march is spared the six samples of a gradient.
    override float3 gradient(float3 c, float3 texCoord, uint component) { return float3(0.f); }
};

struct Droplets : ITransferFunction
{
    float normalize(uint component, float value) { return value; }
    float opacity(uint component, float normalized)
    {
        return 1.f - exp(-scene.extinction * normalized);
    }
    float3 color(uint component, float normalized) { return float3(0.97f); }
};

// What the light sees of the cloud at a point, before any hook.
VolumeSample cloudSample(float3 texCoord, float step)
{
    VolumeSample s = VolumeSample();
    s.texCoord     = texCoord;
    s.position     = mul(kTextureToWorld, float4(texCoord, 1.f)).xyz;
    s.step         = step;
    s.normalized   = density(texCoord);
    s.values       = float4(s.normalized, 0.f, 0.f, 0.f);
    return s;
}

// How much of the light gets to a point of the cloud: a short march toward the light, with
// steps that grow as they leave the point. clip() and opacity() run on its samples too, so what
// a module hides or thins casts the shadow it should.
float lightReaching(float3 texCoord, float3 toLight)
{
    Droplets droplets;
    float    reaching = 1.f;
    float    from     = 0.f;
    float    step     = kLightStep;
    for (uint i = 0u; i < kLightSteps; i++) {
        float3 at = texCoord + mul(kWorldToTexture, float4(toLight * (from + 0.5f * step), 0.f)).xyz;
        from += step;
        if (all(at >= float3(0.f)) && all(at <= float3(1.f))) {
            VolumeSample s = cloudSample(at, step);
            if (hookBlock.hooks.clip(s)) {
                s.opacity = droplets.opacity(0u, s.normalized);
                hookBlock.hooks.opacity(s);
                reaching *= 1.f - correctOpacity(s.opacity, step, 1.f, 1.f);
            }
        }
        step *= kLightGrowth;
    }
    return reaching;
}

struct Sunlit : IVolumeHooks
{
    float3 view;

    override bool shades() { return true; }

    // The march's own sample, so scatter() sees where the sample is along the ray and the
    // opacity that opacity() left it.
    override float3 shadeSample(VolumeSample s, float3 normal)
    {
        float3 toLight = normalize(scene.lightDirection.xyz);

        // Light that has scattered more than once has lost its direction and gets further into
        // the cloud. Each order stands for that with half the anisotropy, a thinner cloud and
        // half the weight of the one before. scatter() runs on every one of them.
        float through  = lightReaching(s.texCoord, toLight);
        float weight   = 1.f;
        float sunlight = 0.f;
        for (uint order = 0u; order < kOrders; order++) {
            VolumeScatter c = volumeScatter(s, 0u, toLight, view, scene.anisotropy * weight);
            c.order         = order;
            c.transmittance = through;
            sunlight += weight * scatterLight(hookBlock.hooks, c);
            weight *= 0.5f;
            through = sqrt(through);
        }
        float3 radiance = s.color * (kSunlight * sunlight / kOrderWeights + kSkylight);
        return 1.f - exp(-radiance);
    }
};

float3 sky(float3 direction)
{
    float  sun  = max(dot(direction, normalize(scene.lightDirection.xyz)), 0.f);
    float3 air  = lerp(float3(0.36f, 0.52f, 0.78f), float3(0.09f, 0.2f, 0.46f),
                       smoothstep(-0.3f, 0.7f, direction.y));
    return air + float3(1.f, 0.95f, 0.85f) * (0.2f * pow(sun, 24.f) + 4.f * pow(sun, 5000.f));
}

[shader("vertex")]
float4 vertexMain(uint vertex : SV_VertexID) : SV_Position
{
    return float4(vertex == 1u ? 3.f : -1.f, vertex == 2u ? 3.f : -1.f, 0.f, 1.f);
}

[shader("fragment")]
float4 fragmentMain(float4 position : SV_Position) : SV_Target
{
    float2 ndc = float2(position.x / scene.viewport.x * 2.f - 1.f,
                        1.f - position.y / scene.viewport.y * 2.f);
    float3 direction = normalize(scene.forward.xyz + ndc.x * scene.right.xyz + ndc.y * scene.up.xyz);

    VolumeMarch m    = VolumeMarch();
    m.baseStep       = kStep;
    m.unitDistance   = 1.f;
    m.maxSteps       = 128u;
    m.jitter         = jitterHash(position.xy) * kStep;
    m.textureToWorld = kTextureToWorld;

    Sunlit sunlit;
    sunlit.view = -direction;
    VolumeResult r = marchVolume(Cloud(), Droplets(), NoMacrocells(), sunlit, hookBlock.hooks,
                                 volumeRay(kWorldToTexture, scene.eye.xyz, direction, kFarAway), m);
    return float4(r.color.rgb + (1.f - r.color.a) * sky(direction), 1.f);
}
