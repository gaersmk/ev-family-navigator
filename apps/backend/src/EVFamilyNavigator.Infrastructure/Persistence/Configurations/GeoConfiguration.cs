using System.Text.Json;
using EVFamilyNavigator.Domain.Entities;
using EVFamilyNavigator.Domain.ValueObjects;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Microsoft.EntityFrameworkCore.Storage.ValueConversion;
using NetTopologySuite.Geometries;
namespace EVFamilyNavigator.Infrastructure.Persistence.Configurations;

/// <summary>Geo is stored as PostGIS geography(point,4326). The domain keeps a
/// plain GeoCoordinate record; EF converts it to/from NetTopologySuite Point.
/// Lists (chargers, legs) are stored as JSONB with a System.Text.Json converter.</summary>
public static class GeoMapping
{
    public static readonly ValueConverter<GeoCoordinate, Point> CoordinateToPoint =
        new(c => new Point(c.Longitude, c.Latitude) { SRID = 4326 }, p => new GeoCoordinate(p.Y, p.X));
    public static readonly ValueConverter<GeoCoordinate?, Point> NullableCoordinateToPoint =
        new((GeoCoordinate? c) => c == null ? new Point(0, 0) { SRID = 4326 } : new Point(c.Longitude, c.Latitude) { SRID = 4326 },
            (Point p) => new GeoCoordinate(p.Y, p.X));
    public static ValueConverter<List<T>, string> JsonList<T>() =>
        new(v => JsonSerializer.Serialize(v, (JsonSerializerOptions?)null),
            v => JsonSerializer.Deserialize<List<T>>(v, (JsonSerializerOptions?)null) ?? new List<T>());
    public static Point ToPoint(GeoCoordinate c) => new(c.Longitude, c.Latitude) { SRID = 4326 };
    public static GeoCoordinate ToCoord(Point p) => new(p.Y, p.X);
}
public sealed class ChargingStationConfiguration : IEntityTypeConfiguration<ChargingStation>
{
    public void Configure(EntityTypeBuilder<ChargingStation> e)
    {
        e.ToTable("charging_stations");
        e.HasIndex("Source", "ExternalId").IsUnique();
        e.Property(x => x.Location).HasConversion(GeoMapping.CoordinateToPoint).HasColumnType("geography (point, 4326)");
        e.Property(x => x.Chargers).HasConversion(GeoMapping.JsonList<Charger>()).HasColumnType("jsonb");
        e.Property(x => x.Amenities).HasColumnType("text[]");
        e.Ignore(x => x.MaxKw);
    }
}
public sealed class ParkingConfiguration : IEntityTypeConfiguration<ParkingFacility>
{
    public void Configure(EntityTypeBuilder<ParkingFacility> e)
    {
        e.ToTable("parking_facilities");
        e.Property(x => x.Location).HasConversion(GeoMapping.CoordinateToPoint).HasColumnType("geography (point, 4326)");
    }
}
public sealed class TrafficAlertConfiguration : IEntityTypeConfiguration<TrafficAlert>
{
    public void Configure(EntityTypeBuilder<TrafficAlert> e)
    {
        e.ToTable("traffic_reports");
        e.Property(x => x.Location).HasConversion(GeoMapping.CoordinateToPoint).HasColumnType("geography (point, 4326)");
    }
}
public sealed class FamilyStopConfiguration : IEntityTypeConfiguration<FamilyStop>
{
    public void Configure(EntityTypeBuilder<FamilyStop> e)
    {
        e.ToTable("family_stops");
        e.Property(x => x.Location).HasConversion(GeoMapping.CoordinateToPoint).HasColumnType("geography (point, 4326)");
    }
}
public sealed class FavoriteConfiguration : IEntityTypeConfiguration<FavoriteLocation>
{
    public void Configure(EntityTypeBuilder<FavoriteLocation> e)
    {
        e.ToTable("favorite_locations");
        e.Property(x => x.Location).HasConversion(GeoMapping.CoordinateToPoint).HasColumnType("geography (point, 4326)");
    }
}
public sealed class RouteConfiguration : IEntityTypeConfiguration<Route>
{
    public void Configure(EntityTypeBuilder<Route> e)
    {
        e.ToTable("routes");
        e.Property(x => x.Legs).HasConversion(GeoMapping.JsonList<RouteLeg>()).HasColumnType("jsonb");
    }
}
public sealed class TripConfiguration : IEntityTypeConfiguration<Trip>
{
    public void Configure(EntityTypeBuilder<Trip> e)
    {
        e.ToTable("trips");
        e.Property(x => x.Status).HasConversion<string>();
        e.Property(x => x.ChildAges).HasColumnType("int[]");
        e.HasOne(x => x.Vehicle).WithMany().HasForeignKey(x => x.VehicleId).OnDelete(DeleteBehavior.Restrict);
        e.HasOne(x => x.Route).WithOne(x => x.Trip).HasForeignKey<Route>(x => x.TripId).OnDelete(DeleteBehavior.Cascade);
        e.HasMany(x => x.Waypoints).WithOne(x => x.Trip).HasForeignKey(x => x.TripId).OnDelete(DeleteBehavior.Cascade);
    }
}
public sealed class UserConfiguration : IEntityTypeConfiguration<User>
{
    public void Configure(EntityTypeBuilder<User> e)
    {
        e.ToTable("users");
        e.HasIndex(x => x.AppleSub).IsUnique();
        e.Property(x => x.ChildAges).HasColumnType("int[]");
        e.Property(x => x.PreferredConnectors).HasConversion(v => string.Join(",", v), v => v.Split(',', StringSplitOptions.RemoveEmptyEntries).Select(Enum.Parse<EVFamilyNavigator.Domain.Enums.ConnectorType>).ToList());
        e.Property(x => x.Home).HasConversion(GeoMapping.NullableCoordinateToPoint).HasColumnType("geography (point, 4326)");
    }
}
public sealed class VehicleConfiguration : IEntityTypeConfiguration<Vehicle>
{
    public void Configure(EntityTypeBuilder<Vehicle> e)
    {
        e.ToTable("vehicles");
        e.Property(x => x.ConnectorTypes).HasConversion(v => string.Join(",", v), v => v.Split(',', StringSplitOptions.RemoveEmptyEntries).Select(Enum.Parse<EVFamilyNavigator.Domain.Enums.ConnectorType>).ToList());
        e.Ignore(x => x.EffectiveBatteryKwh);
    }
}
public sealed class WaypointConfiguration : IEntityTypeConfiguration<Waypoint>
{
    public void Configure(EntityTypeBuilder<Waypoint> e)
    {
        e.ToTable("waypoints");
        e.Property(x => x.Coordinate).HasConversion(GeoMapping.CoordinateToPoint).HasColumnType("geography (point, 4326)");
    }
}
