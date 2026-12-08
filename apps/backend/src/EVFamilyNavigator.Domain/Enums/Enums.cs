namespace EVFamilyNavigator.Domain.Enums;
public enum ConnectorType { CCS, NACS, CHAdeMO, Type2 }
public enum TripStatus { Planned, Active, Completed, Cancelled }
public enum WaypointKind { Origin, Destination, ChargingStop, FamilyStop, Parking, Hotel, Custom }
public enum ChargerStatus { Available, InUse, Offline, Unknown }
public enum ChargingSessionStatus { Planned, Active, Completed, Failed, Cancelled }
public enum TrafficAlertKind { Congestion, Accident, Hazard, Roadblock, Police, SpeedCamera, Construction, Flood, Closure }
public enum TrafficAlertStatus { Active, Expired, Rejected, Confirmed }
public enum FamilyStopKind { Playground, RestArea, NursingRoom, BabyChanging, FamilyRestaurant, ScenicViewpoint, Attraction, PetrolStation }
public enum ReviewTarget { ChargingStation, ParkingFacility, FamilyStop }
public enum FavoriteKind { Home, Work, ChargingStation, Parking, FamilyStop, Place }
public enum NotificationKind { ChargingComplete, LowBattery, TrafficAlert, ChargerAvailable, TripReminder, PriceDrop, FamilyStopSuggestion, System }
public enum Maneuver { TurnLeft, TurnRight, Straight, UTurn, Roundabout, Merge, Exit, Arrive, Depart, KeepLeft, KeepRight }
