using EVFamilyNavigator.Domain.Entities;
using Microsoft.EntityFrameworkCore;
using NetTopologySuite.Geometries;
namespace EVFamilyNavigator.Infrastructure.Persistence;
public sealed class AppDbContext(DbContextOptions<AppDbContext> options) : DbContext(options)
{
    public DbSet<User> Users => Set<User>();
    public DbSet<Vehicle> Vehicles => Set<Vehicle>();
    public DbSet<Trip> Trips => Set<Trip>();
    public DbSet<Waypoint> Waypoints => Set<Waypoint>();
    public DbSet<Route> Routes => Set<Route>();
    public DbSet<ChargingStation> ChargingStations => Set<ChargingStation>();
    public DbSet<ChargingSession> ChargingSessions => Set<ChargingSession>();
    public DbSet<ParkingFacility> ParkingFacilities => Set<ParkingFacility>();
    public DbSet<TrafficAlert> TrafficAlerts => Set<TrafficAlert>();
    public DbSet<FamilyStop> FamilyStops => Set<FamilyStop>();
    public DbSet<Review> Reviews => Set<Review>();
    public DbSet<FavoriteLocation> Favorites => Set<FavoriteLocation>();
    public DbSet<Notification> Notifications => Set<Notification>();
    protected override void OnModelCreating(ModelBuilder b)
    {
        b.HasPostgresExtension("postgis");
        b.ApplyConfigurationsFromAssembly(typeof(AppDbContext).Assembly);
        base.OnModelCreating(b);
    }
}
