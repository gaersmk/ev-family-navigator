using EVFamilyNavigator.Application.Interfaces;
using EVFamilyNavigator.Application.Services;
using EVFamilyNavigator.Infrastructure.Caching;
using EVFamilyNavigator.Infrastructure.External.Charging;
using EVFamilyNavigator.Infrastructure.External.Maps;
using EVFamilyNavigator.Infrastructure.External.Parking;
using EVFamilyNavigator.Infrastructure.Persistence;
using EVFamilyNavigator.Infrastructure.Persistence.Repositories;
using EVFamilyNavigator.Infrastructure.Security;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using System.Text;

namespace EVFamilyNavigator.Api.Configuration;

public static class ServiceRegistration
{
    public static IServiceCollection AddApiServices(this IServiceCollection services, IConfiguration cfg)
    {
        services.AddControllers().AddJsonOptions(o => {
            o.JsonSerializerOptions.PropertyNamingPolicy = System.Text.Json.JsonNamingPolicy.SnakeCaseLower;
            o.JsonSerializerOptions.Converters.Add(new System.Text.Json.Serialization.JsonStringEnumConverter());
        });
        services.AddOpenApi();
        services.AddSwaggerGen();
        services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
            .AddJwtBearer(o => {
                o.TokenValidationParameters = new TokenValidationParameters {
                    ValidateIssuer = true, ValidIssuer = cfg["Auth:Issuer"],
                    ValidateAudience = true, ValidAudience = cfg["Auth:Audience"],
                    ValidateLifetime = true, ClockSkew = TimeSpan.FromMinutes(1),
                    IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(cfg["Auth:SigningKey"] ?? throw new InvalidOperationException("Auth:SigningKey missing"))),
                };
            });
        services.AddAuthorizationBuilder()
            .AddPolicy("User", p => p.RequireRole("User"))
            .AddPolicy("FleetAdmin", p => p.RequireRole("FleetAdmin"));
        return services;
    }

    public static IServiceCollection AddApplicationServices(this IServiceCollection services)
    {
        services.AddScoped<EVPlannerService>();
        services.AddScoped<TrafficService>();
        services.AddScoped<ChargingService>();
        services.AddScoped<FamilyService>();
        services.AddScoped<ParkingService>();
        services.AddScoped<RoutingService>();
        services.AddScoped<EVFamilyNavigator.AI.Assistant.NaturalLanguageAssistant>();
        services.AddScoped<EVFamilyNavigator.AI.Planner.SmartTripPlanner>();
        services.AddScoped<EVFamilyNavigator.AI.Prediction.ChargingPredictor>();
        services.AddScoped<EVFamilyNavigator.AI.Prediction.ParkingPredictor>();
        return services;
    }

    public static IServiceCollection AddInfrastructureServices(this IServiceCollection services, IConfiguration cfg)
    {
        services.AddDbContext<AppDbContext>(o =>
            o.UseNpgsql(cfg.GetConnectionString("Default"), npg => npg.UseNetTopologySuite()));
        services.AddStackExchangeRedisCache(o => o.Configuration = cfg["Redis:ConnectionString"] ?? "localhost:6379");
        services.AddScoped<IRouteCache, RedisRouteCache>();
        services.AddScoped(typeof(IRepository<>), typeof(Repository<>));
        services.AddScoped<IUnitOfWork, UnitOfWork>();
        services.AddScoped<AppleAuthVerifier>();
        services.AddScoped<AuditLogger>();
        // Routing providers, in fallback order: Mapbox, then TomTom.
        services.AddHttpClient<IRoutingProvider, MapboxRoutingProvider>();
        services.AddHttpClient<IRoutingProvider, TomTomRoutingProvider>();
        services.AddHttpClient<OpenChargeMapProvider>();
        services.AddScoped<ILicensedChargingProvider, PlugShareAdapter>();
        services.AddScoped<ILicensedChargingProvider, PlugLahAdapter>();
        services.AddScoped<IParkingProvider, ParkopediaAdapter>();
        return services;
    }
}
