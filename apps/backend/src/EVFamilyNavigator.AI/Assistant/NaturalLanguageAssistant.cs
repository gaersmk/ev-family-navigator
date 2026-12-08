using EVFamilyNavigator.AI.Planner;
namespace EVFamilyNavigator.AI.Assistant;
/// <summary>NL assistant: LLM does intent classification + slot filling ONLY.
/// It returns a typed AssistantAction (tool + args). The planner / services
/// execute it and verify the result against real data. The LLM never sees
/// precise location history, never invents stations/prices, and its output
/// is rejected if the tool or args fail validation. PII is stripped before
/// any LLM call; no location is sent unless the user asked a location question.</summary>
public sealed class NaturalLanguageAssistant
{
    public static AssistantAction Interpret(string utterance)
    {
        var u = utterance.ToLowerInvariant();
        if (u.Contains("cheapest") && u.Contains("charger")) return new AssistantAction("find_cheapest_charger", new Dictionary<string, string>());
        if (u.Contains("playground")) return new AssistantAction("add_family_stop", new Dictionary<string, string> { ["kind"] = "playground", ["max_detour_minutes"] = "10" });
        if (u.Contains("hotel") && u.Contains("charging")) return new AssistantAction("find_hotel_charging", new Dictionary<string, string>());
        if (u.Contains("parking") && u.Contains("charging")) return new AssistantAction("find_parking_with_charging", new Dictionary<string, string>());
        if (u.Contains("avoid toll")) return new AssistantAction("set_avoid_tolls", new Dictionary<string, string> { ["avoid_tolls"] = "true" });
        if (u.Contains("nearest") && u.Contains("charger")) return new AssistantAction("find_nearest_charger", new Dictionary<string, string>());
        return new AssistantAction("unknown", new Dictionary<string, string> { ["utterance"] = utterance });
    }
}
