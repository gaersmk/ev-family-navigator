namespace EVFamilyNavigator.Api.Middleware;
/// <summary>Envelope: { error: { code, message, correlation_id } }. Never leak stack traces / SQL.
/// CorrelationIdMiddleware sets X-Correlation-Id (or reuses the caller's) for tracing.</summary>
public sealed class ExceptionMiddleware(RequestDelegate next, ILogger<ExceptionMiddleware> log)
{
    public async Task InvokeAsync(HttpContext ctx)
    {
        try { await next(ctx); }
        catch (Exception ex) { log.LogError(ex, "Unhandled {CorrelationId}", ctx.TraceIdentifier); ctx.Response.StatusCode = 500; await ctx.Response.WriteAsJsonAsync(new { error = new { code = "internal_error", message = "Something went wrong.", correlation_id = ctx.TraceIdentifier } }); }
    }
}
public sealed class CorrelationIdMiddleware(RequestDelegate next)
{
    public async Task InvokeAsync(HttpContext ctx) { ctx.Response.Headers["X-Correlation-Id"] = ctx.TraceIdentifier; await next(ctx); }
}
public sealed class RateLimitMiddleware(RequestDelegate next)
{
    // Phase 12/15: Redis sliding-window, 100 req/min/user, 1000/min/IP; 429 + Retry-After.
    public async Task InvokeAsync(HttpContext ctx) => await next(ctx);
}
