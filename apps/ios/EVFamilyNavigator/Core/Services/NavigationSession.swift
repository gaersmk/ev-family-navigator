import Foundation
import CoreLocation
import AVFoundation

/// Live turn-by-turn navigation: GPS follow, progress along the route
/// polyline, current/next instruction, distance to manoeuvre, voice prompts,
/// arrival detection, and off-route detection (caller reroutes).
@MainActor
public final class NavigationSession: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published public private(set) var trip: Trip?
    @Published public private(set) var isActive = false
    @Published public private(set) var currentInstruction: RouteInstruction?
    @Published public private(set) var nextInstruction: RouteInstruction?
    @Published public private(set) var distanceToNextMetres: Double = 0
    @Published public private(set) var remainingMetres: Double = 0
    @Published public private(set) var remainingMinutes: Int = 0
    @Published public private(set) var speedKph: Double = 0
    /// Smoothed display heading (degrees, unwrapped to avoid 359->0 spin):
    /// GPS course when moving, compass when stationary/slow.
    @Published public private(set) var heading: Double = 0
    private var compassHeading: Double?
    private var courseHeading: Double?
    @Published public private(set) var coordinate: GeoCoordinate?
    @Published public private(set) var hasArrived = false
    @Published public var showChildReminder = false
    /// Called when the driver is off-route; caller should replan from here.
    public var onOffRoute: ((GeoCoordinate) -> Void)?

    private let manager = CLLocationManager()
    private let speaker = AVSpeechSynthesizer()
    private var polyline: [GeoCoordinate] = []
    private var cumulative: [Double] = []
    private var instructions: [RouteInstruction] = []
    private var stepBoundaries: [Double] = []
    private var currentStepIndex = 0
    private var warnedStepIndex = -1
    private var lastRerouteAt: Date = .distantPast
    private var offRouteCount = 0
    private var lastOverSpeedAt: Date = .distantPast
    private var sustainedFastFixes = 0

    public init(etaService: ETAService, rerouteService: TrafficRerouteService) {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.distanceFilter = 5
        manager.headingFilter = 2
    }

    public func start(trip: Trip) {
        self.trip = trip
        isActive = true
        hasArrived = false
        showChildReminder = false
        currentStepIndex = 0
        warnedStepIndex = -1
        offRouteCount = 0
        sustainedFastFixes = 0
        polyline = trip.route?.polyline ?? []
        instructions = trip.route?.legs.flatMap { $0.instructions } ?? []
        cumulative = [0]
        for i in 1..<max(polyline.count, 1) {
            cumulative.append(cumulative[i - 1] + polyline[i - 1].distance(to: polyline[i]))
        }
        var acc = 0.0
        stepBoundaries = instructions.map { acc += $0.distanceMetres; return acc }
        remainingMetres = trip.route?.distanceMetres ?? cumulative.last ?? 0
        remainingMinutes = trip.totalMinutes ?? trip.drivingMinutes ?? 0
        updateInstruction(travelled: 0)
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
        manager.startUpdatingHeading()
        speak("Starting navigation to \(trip.destination.name). \(instructions.first?.text ?? "")")
    }

    public func end() {
        isActive = false
        trip = nil
        currentInstruction = nil
        nextInstruction = nil
        manager.stopUpdatingLocation()
        manager.stopUpdatingHeading()
        speaker.stopSpeaking(at: .immediate)
    }

    private func updateInstruction(travelled: Double) {
        guard !instructions.isEmpty else { return }
        var idx = stepBoundaries.firstIndex(where: { $0 > travelled }) ?? instructions.count - 1
        idx = max(idx, currentStepIndex)
        if idx != currentStepIndex {
            currentStepIndex = idx
            speak(instructions[idx].text)
        }
        currentInstruction = instructions[currentStepIndex]
        nextInstruction = currentStepIndex + 1 < instructions.count ? instructions[currentStepIndex + 1] : nil
        distanceToNextMetres = max(0, (stepBoundaries[currentStepIndex]) - travelled)
        let lessChatty = UserDefaults.standard.bool(forKey: "lessChattyVoice")
        if !lessChatty, distanceToNextMetres < 350, distanceToNextMetres > 80, warnedStepIndex != currentStepIndex,
           let next = nextInstruction {
            warnedStepIndex = currentStepIndex
            speak("In \(Int(distanceToNextMetres / 50) * 50) metres, \(next.text)")
        }
    }

    private func checkOverSpeed(here: GeoCoordinate) {
        guard UserDefaults.standard.object(forKey: "overSpeedVoice") as? Bool ?? true else { return }
        let limit = SpeedLimitEstimator.estimate(
            instruction: currentInstruction?.text, coordinate: here).kph
        if speedKph > Double(limit) + 5, Date().timeIntervalSince(lastOverSpeedAt) > 60 {
            lastOverSpeedAt = Date()
            speak("Over the estimated speed limit of \(limit).")
        }
    }

    private func speak(_ text: String) {
        guard UserDefaults.standard.object(forKey: "voiceGuidance") as? Bool ?? true else { return }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let utterance = AVSpeechUtterance(string: trimmed)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-SG") ?? AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = 0.52
        speaker.speak(utterance)
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        Task { @MainActor in self.handle(loc) }
    }
    nonisolated public func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let h = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        Task { @MainActor in
            guard h >= 0 else { return }
            self.compassHeading = h
            if self.speedKph < 10 { self.updateDisplayHeading(target: h) }
        }
    }

    /// Shortest-arc smoothing; heading stays unwrapped so the puck/camera
    /// never spin the long way across north.
    private func updateDisplayHeading(target: Double) {
        var delta = (target - heading).truncatingRemainder(dividingBy: 360)
        if delta > 180 { delta -= 360 }
        if delta < -180 { delta += 360 }
        heading += delta * 0.4
    }

    private func handle(_ loc: CLLocation) {
        guard isActive, let trip else { return }
        let here = GeoCoordinate(latitude: loc.coordinate.latitude, longitude: loc.coordinate.longitude)
        coordinate = here
        if loc.speed >= 0 { speedKph = loc.speed * 3.6 }
        checkOverSpeed(here: here)
        if loc.course >= 0 { courseHeading = loc.course }
        if loc.speed >= 3, let course = courseHeading {
            updateDisplayHeading(target: course)
        } else if let compass = compassHeading {
            updateDisplayHeading(target: compass)
        }
        // Arrival
        if here.distance(to: trip.destination.coordinate) < 60 {
            if !hasArrived {
                hasArrived = true
                speak("You have arrived at \(trip.destination.name).")
                if UserDefaults.standard.bool(forKey: "childReminder") {
                    showChildReminder = true
                    speak("Check the back seat before you leave the car.")
                }
            }
            remainingMetres = 0
            remainingMinutes = 0
            return
        }
        guard polyline.count > 1 else { return }
        // Nearest point on polyline (vertex approximation, dense enough from MapKit)
        var bestIndex = 0
        var bestDistance = Double.greatestFiniteMagnitude
        for (i, p) in polyline.enumerated() {
            let d = here.distance(to: p)
            if d < bestDistance { bestDistance = d; bestIndex = i }
        }
        let travelled = cumulative[bestIndex]
        let total = cumulative.last ?? 0
        remainingMetres = max(0, total - travelled)
        // Remaining time: planned duration scaled by distance fraction.
        // Speed-based estimate only when actually moving >30 km/h for
        // several fixes — at standstill max(speed,30) gave 353 km/30 = 706 min.
        sustainedFastFixes = speedKph > 30 ? sustainedFastFixes + 1 : 0
        let plannedTotal = Double(trip.totalMinutes ?? trip.drivingMinutes ?? 0)
        let fraction = total > 0 ? remainingMetres / total : 0
        if sustainedFastFixes >= 3, speedKph > 30 {
            let speedBased = remainingMetres / 1000 / speedKph * 60
            let planned = plannedTotal * fraction
            // Blend, bounded near plan so a fast stretch can't promise
            // an unrealistic arrival (traffic/charging still ahead).
            remainingMinutes = Int(max(planned * 0.7, min(speedBased, planned * 1.5)).rounded())
        } else if plannedTotal > 0 {
            remainingMinutes = Int((plannedTotal * fraction).rounded())
        } else {
            remainingMinutes = Int((remainingMetres / 1000 / 80 * 60).rounded())
        }
        updateInstruction(travelled: travelled)
        // Off-route: >70 m from route for 3 consecutive fixes, reroute at most every 30 s
        if bestDistance > 70 {
            offRouteCount += 1
            if offRouteCount >= 3, Date().timeIntervalSince(lastRerouteAt) > 30 {
                lastRerouteAt = Date()
                offRouteCount = 0
                speak("Rerouting.")
                onOffRoute?(here)
            }
        } else {
            offRouteCount = 0
        }
    }
}
