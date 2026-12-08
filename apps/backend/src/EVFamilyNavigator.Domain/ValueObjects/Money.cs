namespace EVFamilyNavigator.Domain.ValueObjects;
/// <summary>Money in minor units (cents) + ISO 4217 currency. Never use double for money.</summary>
public sealed record Money(int MinorUnits, string Currency = "SGD")
{
    public static readonly Money Zero = new(0);
    public decimal Major => MinorUnits / 100m;
    public Money Add(Money other) => Currency == other.Currency ? new Money(MinorUnits + other.MinorUnits, Currency) : throw new InvalidOperationException("Currency mismatch");
}
