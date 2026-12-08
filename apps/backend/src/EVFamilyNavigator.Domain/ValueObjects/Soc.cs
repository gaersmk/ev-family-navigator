namespace EVFamilyNavigator.Domain.ValueObjects;
/// <summary>State of charge, 0–100%. Clamped on construction.</summary>
public sealed record Soc(double Percent)
{
    public double Value => Math.Clamp(Percent, 0, 100);
    public static Soc From(double percent) => new(Math.Clamp(percent, 0, 100));
}
