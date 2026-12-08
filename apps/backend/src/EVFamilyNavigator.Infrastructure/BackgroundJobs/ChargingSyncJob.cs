namespace EVFamilyNavigator.Infrastructure.BackgroundJobs;
/// <summary>Background jobs (Hangfire / Azure Functions timer in prod):
/// - ChargingSyncJob: refresh station status from OCM + licensed providers, hourly.
/// - ReliabilityJob: recompute reliability/confidence scores from sessions, nightly.
/// - TrafficExpiryJob: expire stale traffic reports, every 5 minutes.
/// - NotificationJob: low-battery / charger-available pushes.</summary>
public sealed class ChargingSyncJob
{
    public Task RunAsync(CancellationToken ct) => Task.CompletedTask;
}
public sealed class ReliabilityJob
{
    public Task RunAsync(CancellationToken ct) => Task.CompletedTask;
}
public sealed class TrafficExpiryJob
{
    public Task RunAsync(CancellationToken ct) => Task.CompletedTask;
}
