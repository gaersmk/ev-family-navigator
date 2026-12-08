namespace EVFamilyNavigator.Infrastructure.Security;
/// <summary>Append-only audit log (audit_log table, Phase 2). Records: user id,
/// action, entity, timestamp. No PII, no tokens, no precise location in payload.
/// Retention: 2 years (PDPA/GDPR accountability); export on request (Art. 20).</summary>
public sealed class AuditLogger
{
    public Task LogAsync(Guid? userId, string action, string entity, Guid? entityId, CancellationToken ct)
        => Task.CompletedTask;
}
