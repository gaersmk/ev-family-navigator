using EVFamilyNavigator.Application.Services;
using EVFamilyNavigator.Domain.Entities;
using EVFamilyNavigator.Domain.Enums;
using Xunit;
namespace EVFamilyNavigator.Domain.Tests;
public sealed class BatteryPredictionTests
{
    private static Vehicle Vehicle() => new() { Make = "Test", Model = "EV", BatteryKwh = 60, UsableBatteryKwh = 57, EfficiencyWhPerKm = 160, ConnectorTypes = [ConnectorType.CCS], MaxChargeKw = 120 };
    [Fact] public void ArrivalSoc_DropsWithDistance()
    {
        var svc = new EVPlannerService();
        double arrival = svc.ArrivalSocPercent(80, 100, 160, Vehicle());
        Assert.InRange(arrival, 50, 55);
    }
    [Fact] public void ChargeMinutes_TapersAbove80()
    {
        var svc = new EVPlannerService();
        int fast = svc.ChargeMinutes(10, 50, 120, 57);
        int slow = svc.ChargeMinutes(80, 95, 120, 57);
        Assert.True(slow > fast / 2);
    }
    [Fact] public void ChargeMinutes_ZeroWhenTargetBelowStart()
    {
        var svc = new EVPlannerService();
        Assert.Equal(0, svc.ChargeMinutes(80, 60, 120, 57));
    }
}
