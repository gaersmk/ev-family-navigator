import Foundation

enum DisplayFormat {
    static func duration(minutes: Int?) -> String {
        guard let minutes else { return "—" }
        if minutes < 60 { return "\(minutes) min" }
        let h = minutes / 60, m = minutes % 60
        return m == 0 ? "\(h)h" : "\(h)h \(m)m"
    }

    /// Title-case user-typed place names, preserving acronyms (KL, JB, SG, IKEA…)
    /// and already-capitalised words.
    static func placeName(_ raw: String) -> String {
        let acronyms: Set<String> = ["KL", "JB", "SG", "MY", "IKEA", "AEON", "KSL", "R&R", "ERP", "PLUS", "EV", "DC", "AC", "CCS", "HDB", "URA", "LTA", "MRT", "LRT", "KTM", "CIQ", "SGH", "NNI", "NUH", "NTU", "NUS", "SMU", "ITE"]
        let small: Set<String> = ["a", "an", "the", "of", "at", "in", "on", "to", "and", "&"]
        return raw.split(separator: " ").enumerated().map { index, word in
            let w = String(word)
            let upper = w.uppercased()
            if acronyms.contains(upper) { return upper }
            if w == upper && w.count <= 4 && w.contains(where: { $0.isLetter }) { return w }
            let lower = w.lowercased()
            if index > 0 && small.contains(lower) { return lower }
            return lower.prefix(1).uppercased() + lower.dropFirst()
        }.joined(separator: " ")
    }
}

extension WaypointKind {
    var displayLabel: String {
        switch self {
        case .origin: return "Start"
        case .destination: return "Destination"
        case .chargingStop: return "Charging stop"
        case .familyStop: return "Family stop"
        case .parking: return "Parking"
        case .hotel: return "Hotel"
        case .custom: return "Stop"
        }
    }
    var systemImage: String {
        switch self {
        case .origin: return "location.circle.fill"
        case .destination: return "flag.checkered"
        case .chargingStop: return "bolt.circle.fill"
        case .familyStop: return "figure.2.and.child.holdinghands"
        case .parking: return "parkingsign.circle.fill"
        case .hotel: return "bed.double.fill"
        case .custom: return "mappin.circle.fill"
        }
    }
}

extension TripStatus {
    var displayLabel: String {
        switch self {
        case .planned: return "Planned"
        case .active: return "In progress"
        case .completed: return "Completed"
        case .cancelled: return "Cancelled"
        }
    }
}

extension ChargerStatus {
    var displayLabel: String {
        switch self {
        case .available: return "Available"
        case .inUse: return "In use"
        case .offline: return "Offline"
        case .unknown: return "Status unknown"
        }
    }
}
