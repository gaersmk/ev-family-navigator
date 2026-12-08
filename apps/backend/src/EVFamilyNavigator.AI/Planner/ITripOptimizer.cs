namespace EVFamilyNavigator.AI.Planner;
/// <summary>AI architecture (Phase 11). Planner is deterministic first (physics + graph search),
/// ML second (learned preferences / congestion). LLM is a thin intent layer on top — it never
/// invents stations, prices or routes; it only calls typed tools and the planner verifies output.</summary>
public interface ITripOptimizer { Task<OptimizedPlan> OptimizeAsync(PlanInput input, CancellationToken ct); }
public sealed record PlanInput(Guid VehicleId, double StartSoc, double MinArrivalSoc, IReadOnlyList<int> ChildAges, bool AvoidTolls);
public sealed record OptimizedPlan(IReadOnlyList<PlannedStop> Stops, double ArrivalSoc, int TotalMinutes, double FamilyComfortScore);
public sealed record PlannedStop(Guid StationId, int ArriveSoc, int DepartSoc, int Minutes);
public interface IChargingPredictor { Task<double> PredictWaitMinutesAsync(Guid stationId, DateTimeOffset at, CancellationToken ct); }
public interface IParkingPredictor { Task<double> PredictOccupancyAsync(Guid facilityId, DateTimeOffset at, CancellationToken ct); }
public interface INaturalLanguageAssistant { Task<AssistantAction> InterpretAsync(string utterance, Guid userId, CancellationToken ct); }
public sealed record AssistantAction(string Tool, IReadOnlyDictionary<string, string> Args);
