using EVFamilyNavigator.Api.Configuration;
using EVFamilyNavigator.Api.Middleware;
using EVFamilyNavigator.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

var builder = WebApplication.CreateBuilder(args);

// Config: no secrets in code — Azure Key Vault / env vars in prod, User Secrets locally.
builder.Services.AddApiServices(builder.Configuration);
builder.Services.AddApplicationServices();
builder.Services.AddInfrastructureServices(builder.Configuration);
builder.Services.AddHealthChecks()
    .AddDbContextCheck<AppDbContext>();

var app = builder.Build();
app.UseMiddleware<CorrelationIdMiddleware>();
app.UseMiddleware<ExceptionMiddleware>();
app.UseMiddleware<RateLimitMiddleware>(); // per-user + per-IP, 429 with Retry-After
app.UseAuthentication();
app.UseAuthorization();
app.MapHealthChecks("/health");
app.MapControllers();
app.MapOpenApi("/openapi.json"); // OpenAPI 3.1, see docs/api/openapi.yaml (source of truth)
app.UseSwagger();
if (app.Environment.IsDevelopment()) { app.UseSwaggerUI(); }

// Apply migrations at startup only in dev; in prod use `dotnet ef database update` in release pipeline.
if (app.Environment.IsDevelopment())
{
    using var scope = app.Services.CreateScope();
    await scope.ServiceProvider.GetRequiredService<AppDbContext>().Database.MigrateAsync();
}
app.Run();
