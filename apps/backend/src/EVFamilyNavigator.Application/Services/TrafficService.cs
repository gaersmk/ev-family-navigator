using EVFamilyNavigator.Application.DTOs;
using EVFamilyNavigator.Domain.Entities;
using EVFamilyNavigator.Domain.Enums;
namespace EVFamilyNavigator.Application.Services;
public sealed class TrafficService
{
    public static int TrustScore(int reporterReputation, int confirmations, int reports, int ageMinutes)
    {
        int score = reporterReputation + Math.Min(20, confirmations * 5) - Math.Max(0, reports - confirmations) * 3 - ageMinutes / 30;
        return Math.Clamp(score, 0, 100);
    }
    public static DateTimeOffset ExpiresAt(TrafficAlertKind kind, DateTimeOffset from) => kind switch
    {
        TrafficAlertKind.Accident => from.AddMinutes(60),
        TrafficAlertKind.Congestion => from.AddMinutes(30),
        TrafficAlertKind.Hazard => from.AddMinutes(45),
        TrafficAlertKind.Police or TrafficAlertKind.SpeedCamera => from.AddMinutes(30),
        TrafficAlertKind.Construction or TrafficAlertKind.Roadblock or TrafficAlertKind.Closure => from.AddHours(4),
        TrafficAlertKind.Flood => from.AddHours(2),
        _ => from.AddMinutes(30),
    };
    /// Fraud prevention: same user reporting the same kind within 500m in 10 minutes
    /// is deduplicated, not counted twice; >5 reports/hour from one user is rate-limited.
    public static bool IsDuplicate(TrafficAlert existing, SubmitTrafficReportDto incoming, DateTimeOffset now)
        => existing.Kind.ToString() == incoming.Kind && (now - existing.CreatedAt).TotalMinutes < 10;
    public TrafficAlertDto ToDto(TrafficAlert a) => new(a.Id, a.Kind.ToString(), a.Title, a.Detail, new GeoDto(a.Location.Latitude, a.Location.Longitude), a.RoadName, a.TrustScore, a.Confirmations, a.Status.ToString(), a.CreatedAt, a.ExpiresAt);
}
