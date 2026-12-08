using EVFamilyNavigator.Application.DTOs;
using EVFamilyNavigator.Application.Services;
using Microsoft.Extensions.Caching.Distributed;
using System.Text.Json;
namespace EVFamilyNavigator.Infrastructure.Caching;
/// <summary>Redis-backed route cache (IDistributedCache). 15-minute TTL, matching
/// the iOS in-memory cache, so a replanned trip reuses the same route.</summary>
public sealed class RedisRouteCache(IDistributedCache cache) : IRouteCache
{
    public async Task<RouteDto?> GetAsync(string key, CancellationToken ct)
    {
        var raw = await cache.GetStringAsync(key, ct);
        return raw is null ? null : JsonSerializer.Deserialize<RouteDto>(raw);
    }
    public async Task PutAsync(string key, RouteDto route, TimeSpan ttl, CancellationToken ct)
    {
        await cache.SetStringAsync(key, JsonSerializer.Serialize(route), new DistributedCacheEntryOptions { AbsoluteExpirationRelativeToNow = ttl }, ct);
    }
}
