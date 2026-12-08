namespace EVFamilyNavigator.Domain.ValueObjects;
/// <summary>WGS84 coordinate. Stored in PostGIS as geography(point,4326).</summary>
public sealed record GeoCoordinate(double Latitude, double Longitude)
{
    public bool IsValid => Latitude is >= -90 and <= 90 && Longitude is >= -180 and <= 180;
    public double DistanceMetresTo(GeoCoordinate other)
    {
        const double R = 6_371_000;
        var dLat = DegreesToRadians(other.Latitude - Latitude);
        var dLon = DegreesToRadians(other.Longitude - Longitude);
        var a = Math.Sin(dLat / 2) * Math.Sin(dLat / 2)
            + Math.Cos(DegreesToRadians(Latitude)) * Math.Cos(DegreesToRadians(other.Latitude))
            * Math.Sin(dLon / 2) * Math.Sin(dLon / 2);
        return 2 * R * Math.Asin(Math.Sqrt(a));
    }
    private static double DegreesToRadians(double d) => d * Math.PI / 180;
}
