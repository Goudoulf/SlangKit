// Copyright 2026 Sankhesh Jhaveri
// SPDX-License-Identifier: BSD-3-Clause

module slangkit_intersect;

public static const int kIntersectInterfaceVersion = 1;
public static const int kIntersectInterfaceRevision = 0;

public static const uint kCapStart = 1u;
public static const uint kCapEnd   = 2u;

public static const float kNoHit = 3.4e38f;

public struct Ray
{
    public float3 origin    = float3(0.f);
    public float3 direction = float3(0.f, 0.f, -1.f);
    public float  tMax      = kNoHit;

    public float3 at(float t) { return origin + t * direction; }
};

public struct Hit
{
    public float  t      = kNoHit;
    public float3 normal = float3(0.f, 0.f, 1.f);
    public float  u      = 0.f;

    public bool found() { return t < kNoHit; }
};

public float2 pixelToNdc(float2 pixel, float2 viewport)
{
    return float2(pixel.x / viewport.x * 2.f - 1.f, 1.f - pixel.y / viewport.y * 2.f);
}

public Ray unprojectRay(float4x4 clipToSpace, float2 ndc)
{
    float4 a    = mul(clipToSpace, float4(ndc, 0.f, 1.f));
    float4 b    = mul(clipToSpace, float4(ndc, 1.f, 1.f));
    Ray    ray  = Ray();
    ray.origin  = a.xyz / a.w;
    float3 span = b.xyz / b.w - ray.origin;
    ray.tMax      = length(span);
    ray.direction = span / ray.tMax;
    return ray;
}

bool closer(Ray ray, Hit hit, float t)
{
    return t >= 0.f && t < min(ray.tMax, hit.t);
}

public bool intersectSphere(Ray ray, float3 center, float radius, inout Hit hit)
{
    float3 f    = ray.origin - center;
    float  b    = -dot(f, ray.direction);
    float3 l    = f + b * ray.direction;
    float  disc = radius * radius - dot(l, l);
    if (radius <= 0.f || disc < 0.f)
        return false;
    float q  = b + (b >= 0.f ? 1.f : -1.f) * sqrt(disc);
    float t0 = q != 0.f ? (dot(f, f) - radius * radius) / q : 0.f;
    float t  = min(t0, q) >= 0.f ? min(t0, q) : max(t0, q);
    if (!closer(ray, hit, t))
        return false;
    hit.t      = t;
    hit.normal = (f + t * ray.direction) / radius;
    hit.u      = 0.f;
    return true;
}

public bool intersectCone(Ray ray, float3 p0, float r0, float3 p1, float r1, inout Hit hit)
{
    float3 d  = ray.direction;
    float3 ba = p1 - p0;
    float3 oa = ray.origin - p0;
    float  m0 = dot(ba, ba);
    if (m0 <= 0.f || max(r0, r1) <= 0.f)
        return false;
    float m1 = dot(oa, ba);
    float m2 = dot(d, ba);
    float m3 = dot(d, oa);
    float m5 = dot(oa, oa);
    float rr = r0 - r1;
    float hy = m0 + rr * rr;
    float k2 = m0 * m0 - m2 * m2 * hy;
    float k1 = m0 * m0 * m3 - m1 * m2 * hy + m0 * r0 * rr * m2;
    float k0 = m0 * m0 * m5 - m1 * m1 * hy + m0 * r0 * (2.f * rr * m1 - m0 * r0);
    float t0, t1;
    if (abs(k2) > 1e-6f * m0 * m0) {
        float h = k1 * k1 - k2 * k0;
        if (h < 0.f)
            return false;
        float sh = sqrt(h);
        t0 = (-k1 - sh) / k2;
        t1 = (-k1 + sh) / k2;
    } else if (abs(k1) > 0.f) {
        t0 = t1 = -0.5f * k0 / k1;
    } else {
        return false;
    }
    bool found = false;
    for (uint i = 0u; i < 2u; i++) {
        float t = i == 0u ? t0 : t1;
        float y = m1 + t * m2;
        if (!closer(ray, hit, t) || y < 0.f || y > m0)
            continue;
        hit.t      = t;
        hit.normal = normalize(m0 * (m0 * (oa + t * d) + rr * ba * r0) - ba * hy * y);
        hit.u      = y / m0;
        found      = true;
    }
    return found;
}

public bool intersectDisc(Ray ray, float3 center, float3 normal, float radius, inout Hit hit)
{
    float denom = dot(ray.direction, normal);
    if (radius <= 0.f || denom == 0.f)
        return false;
    float  t = dot(center - ray.origin, normal) / denom;
    float3 x = ray.at(t) - center;
    if (!closer(ray, hit, t) || dot(x, x) > radius * radius)
        return false;
    hit.t      = t;
    hit.normal = normal;
    hit.u      = 0.f;
    return true;
}

public bool intersectCappedCone(
    Ray ray, float3 p0, float r0, float3 p1, float r1, uint caps, inout Hit hit)
{
    bool   found = intersectCone(ray, p0, r0, p1, r1, hit);
    float3 ba    = p1 - p0;
    if (dot(ba, ba) <= 0.f)
        return found;
    float3 axis = normalize(ba);
    if ((caps & kCapStart) != 0u && intersectDisc(ray, p0, -axis, r0, hit))
        found = true;
    if ((caps & kCapEnd) != 0u && intersectDisc(ray, p1, axis, r1, hit)) {
        hit.u = 1.f;
        found = true;
    }
    return found;
}

public bool intersectCurveSegment(
    Ray ray, float3 p0, float r0, float3 p1, float r1, inout Hit hit)
{
    bool found = intersectCone(ray, p0, r0, p1, r1, hit);
    if (intersectSphere(ray, p0, r0, hit))
        found = true;
    if (intersectSphere(ray, p1, r1, hit)) {
        hit.u = 1.f;
        found = true;
    }
    return found;
}
