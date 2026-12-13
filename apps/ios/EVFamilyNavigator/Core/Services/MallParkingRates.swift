import Foundation

/// Mall parking rates, researched 13 Dec 2026. Singapore: LTA OneMotoring
/// parking-rates pages (Orchard/South-CBD/Central/East/West, read
/// 13 Dec 2026; LTA warns rates may exclude GST and change without
/// notice), cross-checked EVolt evolt.sg/parking (checked 9 Oct 2026).
/// Johor Bahru: mall official pages, GetGo 26 Nov 2026, Radiant VEP
/// 2 Nov 2026, parkinginmalaysia.com. Hourly-equivalent = 3-hour
/// weekday daytime stay / 3, for cheapest ranking only — detail text
/// is the tariff. Unknown/conflicting malls are omitted, never guessed:
/// SG JCube (closed), Punggol Plaza, Bedok Point, Canberra Plaza;
/// JB AEON Mall Bukit Indah, AEON Permas Jaya, AEON Mall Kulaijaya, AEON Taman Universiti, Plaza Pelangi, Holiday Plaza, Johor Premium Outlets, Mall of Medini.
/// Update cadence: re-check quarterly and after GST/rate announcements;
/// signage at the gantry always governs.
public struct MallParkingRate: Sendable {
    public let name: String; public let aliases: [String]
    public let hourlyEquivalent: Money; public let detail: String
    public let source: String
}

public enum MallParkingRates {
    public static let researchedOn = "13 Dec 2026"
    public static let all: [MallParkingRate] = [
        .init(name: "ION Orchard", aliases: ["ION"], hourlyEquivalent: Money(minorUnits: 266, currency: "SGD"), detail: "Mon-Thu $2.73 1st hr, $1.31/30min; eve $3.05/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Ngee Ann City", aliases: ["Takashimaya"], hourlyEquivalent: Money(minorUnits: 240, currency: "SGD"), detail: "$2.40 1st hr, $1.20/30min; after 7pm $4/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Paragon", aliases: ["Paragon Shopping Centre"], hourlyEquivalent: Money(minorUnits: 313, currency: "SGD"), detail: "$3 1st hr, $1.60/30min, peak surcharge; eve $4.60/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Wisma Atria", aliases: ["Wisma"], hourlyEquivalent: Money(minorUnits: 313, currency: "SGD"), detail: "$2.60 1st hr, $1.70/30min; eve $5/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "313@Somerset", aliases: ["313 Somerset"], hourlyEquivalent: Money(minorUnits: 276, currency: "SGD"), detail: "Mon-Thu $3.05 1st hr, $1.31/30min", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Orchard Central", aliases: [], hourlyEquivalent: Money(minorUnits: 272, currency: "SGD"), detail: "$2.73 1st hr, $0.68/15min; eve $4.09/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "The Centrepoint", aliases: ["Centrepoint"], hourlyEquivalent: Money(minorUnits: 253, currency: "SGD"), detail: "$2.80 1st hr, $1.20/30min", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Tanglin Mall", aliases: ["Tanglin"], hourlyEquivalent: Money(minorUnits: 244, currency: "SGD"), detail: "$2.44 1st hr, $1.22/30min; eve max $3.56", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Plaza Singapura", aliases: ["Plaza Sing"], hourlyEquivalent: Money(minorUnits: 212, currency: "SGD"), detail: "$1.95 1st hr, $0.55/15min; eve $3.25/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "orchardgateway", aliases: ["Orchard Gateway"], hourlyEquivalent: Money(minorUnits: 284, currency: "SGD"), detail: "$2.40 1st hr, $1.53/30min", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Forum The Shopping Mall", aliases: ["Forum"], hourlyEquivalent: Money(minorUnits: 260, currency: "SGD"), detail: "$2.60 1st hr, $1.30/30min; eve $3.50/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Lucky Plaza", aliases: [], hourlyEquivalent: Money(minorUnits: 305, currency: "SGD"), detail: "$2.20 1st hr, $1.74/30min; eve $3.94/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Far East Plaza", aliases: [], hourlyEquivalent: Money(minorUnits: 267, currency: "SGD"), detail: "$2/hr 8am-5pm; eve $3.50/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Shaw Centre", aliases: ["Shaw House"], hourlyEquivalent: Money(minorUnits: 267, currency: "SGD"), detail: "$2 1st hr, $1.50/30min; eve $4/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Tang Plaza", aliases: ["Tangs"], hourlyEquivalent: Money(minorUnits: 300, currency: "SGD"), detail: "$3/hr, day max $18; eve $6/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "VivoCity", aliases: ["Vivo"], hourlyEquivalent: Money(minorUnits: 160, currency: "SGD"), detail: "$1.60 1st hr, $0.80/30min; weekend $2.20/$1.10", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "HarbourFront Centre", aliases: ["Harbourfront"], hourlyEquivalent: Money(minorUnits: 160, currency: "SGD"), detail: "$1.60 1st hr, $0.80/30min; eve $3.20/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Great World", aliases: ["Great World City"], hourlyEquivalent: Money(minorUnits: 196, currency: "SGD"), detail: "$1.80/hr +GST; eve $3.50+GST/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Suntec City", aliases: ["Suntec"], hourlyEquivalent: Money(minorUnits: 260, currency: "SGD"), detail: "$2.60 1st hr, $1.30/30min; eve $3/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Marina Square", aliases: [], hourlyEquivalent: Money(minorUnits: 328, currency: "SGD"), detail: "Mon-Thu first 2h $3.27, then $1.64/30min; eve $2.25", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Millenia Walk", aliases: ["Millenia"], hourlyEquivalent: Money(minorUnits: 390, currency: "SGD"), detail: "Basement $3.90/hr; eve $3/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Bugis Junction", aliases: [], hourlyEquivalent: Money(minorUnits: 260, currency: "SGD"), detail: "$2.60 1st hr, $0.65/15min; eve $3.30/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Bugis+", aliases: ["Bugis Plus"], hourlyEquivalent: Money(minorUnits: 220, currency: "SGD"), detail: "$2.20 1st hr, $0.55/15min; eve $3.30/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Funan", aliases: ["Funan Mall"], hourlyEquivalent: Money(minorUnits: 253, currency: "SGD"), detail: "$2.40 1st hr, $0.65/15min; eve $3.30/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Raffles City", aliases: ["Raffles City Shopping Centre"], hourlyEquivalent: Money(minorUnits: 260, currency: "SGD"), detail: "$2.60 1st hr, $0.65/15min; eve $3.25/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Esplanade Mall", aliases: ["Esplanade"], hourlyEquivalent: Money(minorUnits: 230, currency: "SGD"), detail: "$2.30/hr daily", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Clarke Quay", aliases: [], hourlyEquivalent: Money(minorUnits: 200, currency: "SGD"), detail: "$1.60 1st hr, $0.55/15min", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "City Square Mall", aliases: ["City Square Singapore"], hourlyEquivalent: Money(minorUnits: 218, currency: "SGD"), detail: "$2.18/hr; eve $3.27/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Chinatown Point", aliases: [], hourlyEquivalent: Money(minorUnits: 392, currency: "SGD"), detail: "$3.92/hr incl GST; eve $3.82/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Tiong Bahru Plaza", aliases: [], hourlyEquivalent: Money(minorUnits: 180, currency: "SGD"), detail: "$1.40 1st hr, $1/30min; eve $3.30/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "PLQ Mall", aliases: ["Paya Lebar Quarter"], hourlyEquivalent: Money(minorUnits: 234, currency: "SGD"), detail: "$2.34/hr; eve $3.06/entry; 10min grace", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Kallang Wave Mall", aliases: ["Singapore Sports Hub"], hourlyEquivalent: Money(minorUnits: 126, currency: "SGD"), detail: "$0.021/min daily", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Jem", aliases: ["JEM Jurong"], hourlyEquivalent: Money(minorUnits: 219, currency: "SGD"), detail: "Mon-Thu $2.18 1st hr, $0.55/15min; eve $3.27", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Westgate", aliases: ["Westgate Jurong East"], hourlyEquivalent: Money(minorUnits: 200, currency: "SGD"), detail: "$1.60 1st hr, $0.55/15min; eve $3.25/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "IMM", aliases: ["IMM Building"], hourlyEquivalent: Money(minorUnits: 107, currency: "SGD"), detail: "Weekday 1st hr free, 2nd hr $1.20, then $0.40/15min", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Jurong Point", aliases: [], hourlyEquivalent: Money(minorUnits: 160, currency: "SGD"), detail: "$1.60 1st hr, $0.80/30min; 10min grace", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "West Mall", aliases: ["Bukit Batok West Mall"], hourlyEquivalent: Money(minorUnits: 167, currency: "SGD"), detail: "Mon-Fri first 2h $2.20, then $0.70/30min; eve $2.95", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "The Clementi Mall", aliases: ["Clementi Mall"], hourlyEquivalent: Money(minorUnits: 170, currency: "SGD"), detail: "$1.70/hr daily", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "The Star Vista", aliases: ["Star Vista"], hourlyEquivalent: Money(minorUnits: 190, currency: "SGD"), detail: "$1.90/hr; night $2/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "One Holland Village", aliases: [], hourlyEquivalent: Money(minorUnits: 219, currency: "SGD"), detail: "$2.18 1st hr, $0.55/15min; eve $3.27/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "hillV2", aliases: ["Hillview"], hourlyEquivalent: Money(minorUnits: 174, currency: "SGD"), detail: "$1.53 1st hr, $0.92/30min", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Bukit Timah Plaza", aliases: [], hourlyEquivalent: Money(minorUnits: 165, currency: "SGD"), detail: "$1.65/hr; eve $2.85/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Queensway Shopping Centre", aliases: ["Queensway"], hourlyEquivalent: Money(minorUnits: 292, currency: "SGD"), detail: "$1.92 1st hr, $1.71/30min; eve $3.53/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Anchorpoint", aliases: [], hourlyEquivalent: Money(minorUnits: 146, currency: "SGD"), detail: "1st hr $1.98, 2nd $1.40, then $1/hr; eve $2.98", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Alexandra Retail Centre", aliases: ["ARC Alexandra"], hourlyEquivalent: Money(minorUnits: 250, currency: "SGD"), detail: "$2.50/hr; free eve/weekend daytime periods", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "West Coast Plaza", aliases: [], hourlyEquivalent: Money(minorUnits: 152, currency: "SGD"), detail: "$1.53 1st hr, $0.38/15min; eve $2.29/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Junction 10", aliases: ["Bukit Panjang Junction 10"], hourlyEquivalent: Money(minorUnits: 145, currency: "SGD"), detail: "$1.31 1st hr, $0.38/15min", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Lot One", aliases: ["Lot One Shoppers Mall"], hourlyEquivalent: Money(minorUnits: 165, currency: "SGD"), detail: "$1.35 1st hr, $0.45/15min; eve $2.65/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Bukit Panjang Plaza", aliases: [], hourlyEquivalent: Money(minorUnits: 167, currency: "SGD"), detail: "$1.40 1st hr, $0.45/15min; eve $2.75/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Hillion Mall", aliases: ["Hillion"], hourlyEquivalent: Money(minorUnits: 177, currency: "SGD"), detail: "$1.48 1st hr, $0.48/15min; eve $2.85/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "YewTee Point", aliases: ["Yew Tee Point"], hourlyEquivalent: Money(minorUnits: 182, currency: "SGD"), detail: "$1.53 1st hr, $0.98/30min", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Causeway Point", aliases: ["Woodlands Causeway Point"], hourlyEquivalent: Money(minorUnits: 153, currency: "SGD"), detail: "$1.40 1st hr, $0.80/30min; 10min grace", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Woods Square", aliases: [], hourlyEquivalent: Money(minorUnits: 130, currency: "SGD"), detail: "$1.31 1st hr, $0.65/30min", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Northpoint City", aliases: ["Northpoint Yishun"], hourlyEquivalent: Money(minorUnits: 153, currency: "SGD"), detail: "$1.40 1st hr, $0.80/30min; 10min grace", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Sun Plaza", aliases: ["Sembawang Sun Plaza"], hourlyEquivalent: Money(minorUnits: 157, currency: "SGD"), detail: "$1.50 1st hr, $0.80/30min; eve $2.70/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Sembawang Shopping Centre", aliases: [], hourlyEquivalent: Money(minorUnits: 167, currency: "SGD"), detail: "$1.53 1st hr, $0.87/30min", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "AMK Hub", aliases: ["Ang Mo Kio Hub"], hourlyEquivalent: Money(minorUnits: 170, currency: "SGD"), detail: "$1.70/hr", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Junction 8", aliases: ["Bishan Junction 8"], hourlyEquivalent: Money(minorUnits: 165, currency: "SGD"), detail: "$1.35 1st hr, $0.45/15min; eve $2.65/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Thomson Plaza", aliases: [], hourlyEquivalent: Money(minorUnits: 140, currency: "SGD"), detail: "$1.40/hr; night $5/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Lentor Modern", aliases: [], hourlyEquivalent: Money(minorUnits: 107, currency: "SGD"), detail: "Promo $1.20 1st hr, $0.50/30min till 31 Dec 2026", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "NEX", aliases: ["Nex Serangoon"], hourlyEquivalent: Money(minorUnits: 150, currency: "SGD"), detail: "$1.50/hr", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Compass One", aliases: ["CompassOne Sengkang"], hourlyEquivalent: Money(minorUnits: 157, currency: "SGD"), detail: "$1.50 1st hr, $0.80/30min", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Rivervale Mall", aliases: [], hourlyEquivalent: Money(minorUnits: 128, currency: "SGD"), detail: "$1.28/hr", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "The Seletar Mall", aliases: ["Seletar Mall"], hourlyEquivalent: Money(minorUnits: 157, currency: "SGD"), detail: "Mon-Thu $1.50 1st hr, $0.80/30min", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Waterway Point", aliases: ["Punggol Waterway Point"], hourlyEquivalent: Money(minorUnits: 157, currency: "SGD"), detail: "$1.50 1st hr, $0.80/30min; 10min grace", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Hougang Mall", aliases: [], hourlyEquivalent: Money(minorUnits: 172, currency: "SGD"), detail: "$1.35 1st hr, $0.95/30min; eve $2.25/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Velocity @ Novena Square", aliases: ["Novena Square Velocity"], hourlyEquivalent: Money(minorUnits: 240, currency: "SGD"), detail: "$2.40/hr; eve $2.60/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Square 2", aliases: ["Square2 Novena"], hourlyEquivalent: Money(minorUnits: 240, currency: "SGD"), detail: "$2.40/hr; eve $2.73/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "United Square", aliases: ["United Square Novena"], hourlyEquivalent: Money(minorUnits: 240, currency: "SGD"), detail: "$2.40/hr; eve $2.60/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Tampines Mall", aliases: [], hourlyEquivalent: Money(minorUnits: 165, currency: "SGD"), detail: "$1.35 1st hr, $0.45/15min; eve $2.65/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Century Square", aliases: ["Century Square Tampines"], hourlyEquivalent: Money(minorUnits: 138, currency: "SGD"), detail: "$1.35 1st hr, $0.70/30min; eve $2.60/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Tampines 1", aliases: [], hourlyEquivalent: Money(minorUnits: 173, currency: "SGD"), detail: "$1.40 1st hr, $0.95/30min; eve $2.70/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Our Tampines Hub", aliases: ["OTH Tampines"], hourlyEquivalent: Money(minorUnits: 120, currency: "SGD"), detail: "$0.02/min; free weekday lunch; eve $2.40/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Pasir Ris Mall", aliases: [], hourlyEquivalent: Money(minorUnits: 165, currency: "SGD"), detail: "$1.36 1st hr, $0.90/30min incl GST; eve $2.67", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "White Sands", aliases: ["White Sands Pasir Ris"], hourlyEquivalent: Money(minorUnits: 165, currency: "SGD"), detail: "$1.35 1st hr, $0.90/30min; eve $2.45/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Downtown East", aliases: ["Pasir Ris Downtown East"], hourlyEquivalent: Money(minorUnits: 168, currency: "SGD"), detail: "Mon-Thu $0.028/min, cap $16; eve $2.45/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Eastpoint Mall", aliases: ["Eastpoint Simei"], hourlyEquivalent: Money(minorUnits: 130, currency: "SGD"), detail: "$1.30/hr; 10min grace", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Bedok Mall", aliases: [], hourlyEquivalent: Money(minorUnits: 158, currency: "SGD"), detail: "$1.55 1st hr, $0.40/15min; eve $2.60/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Parkway Parade", aliases: ["Parkway"], hourlyEquivalent: Money(minorUnits: 176, currency: "SGD"), detail: "$1.75 1st hr, $0.44/15min; eve $3.49/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "i12 Katong", aliases: [], hourlyEquivalent: Money(minorUnits: 122, currency: "SGD"), detail: "Weekday daytime $0.32/15min; eve $3.08/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Changi City Point", aliases: ["Expo Changi City Point"], hourlyEquivalent: Money(minorUnits: 220, currency: "SGD"), detail: "$2 1st hr, $1.15/30min; eve $2.72/entry", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "Jewel Changi Airport", aliases: ["Jewel Changi"], hourlyEquivalent: Money(minorUnits: 260, currency: "SGD"), detail: "General parking $0.65/15min", source: "LTA OneMotoring, read 13 Dec 2026"),
        .init(name: "The Mall, Mid Valley Southkey", aliases: ["Mid Valley Southkey"], hourlyEquivalent: Money(minorUnits: 100, currency: "MYR"), detail: "Weekday first 3h RM3, then RM1/h; weekend first 3h RM4", source: "Mall/GetGo/Radiant, Nov-Dec 2026"),
        .init(name: "Paradigm Mall Johor Bahru", aliases: ["Paradigm JB"], hourlyEquivalent: Money(minorUnits: 73, currency: "MYR"), detail: "Normal Mon-Thu first 3h RM2.20, then RM1.10/h; Fri-Sun RM3.30", source: "Mall/GetGo/Radiant, Nov-Dec 2026"),
        .init(name: "AEON Mall Tebrau City", aliases: ["AEON Tebrau"], hourlyEquivalent: Money(minorUnits: 33, currency: "MYR"), detail: "RM1/entry non-member; member first 2h free", source: "Mall/GetGo/Radiant, Nov-Dec 2026"),
        .init(name: "AEON Mall Bandar Dato' Onn", aliases: ["AEON Dato Onn"], hourlyEquivalent: Money(minorUnits: 33, currency: "MYR"), detail: "First 15min free, then RM1 flat; member first 2h free", source: "Mall/GetGo/Radiant, Nov-Dec 2026"),
        .init(name: "KSL City Mall", aliases: ["KSL City"], hourlyEquivalent: Money(minorUnits: 220, currency: "MYR"), detail: "RM2/h +10% surcharge (sources conflict; check board)", source: "Mall/GetGo/Radiant, Nov-Dec 2026"),
        .init(name: "Johor Bahru City Square", aliases: ["City Square JB"], hourlyEquivalent: Money(minorUnits: 200, currency: "MYR"), detail: "RM2/h, 15min grace", source: "Mall/GetGo/Radiant, Nov-Dec 2026"),
        .init(name: "KOMTAR JBCC", aliases: ["Komtar JBCC"], hourlyEquivalent: Money(minorUnits: 212, currency: "MYR"), detail: "First hr RM2, then RM2/h excl SST; max RM26", source: "Mall/GetGo/Radiant, Nov-Dec 2026"),
        .init(name: "Toppen Shopping Centre", aliases: ["Toppen Tebrau"], hourlyEquivalent: Money(minorUnits: 67, currency: "MYR"), detail: "Mon-Fri first 3h RM2, then RM1/h; weekend RM3", source: "Mall/GetGo/Radiant, Nov-Dec 2026"),
        .init(name: "IKEA Tebrau", aliases: ["IKEA Toppen"], hourlyEquivalent: Money(minorUnits: 67, currency: "MYR"), detail: "Shared Toppen: Mon-Thu first 3h RM2, then RM1/h", source: "Mall/GetGo/Radiant, Nov-Dec 2026"),
        .init(name: "Sutera Mall", aliases: ["Sutera Mall Skudai"], hourlyEquivalent: Money(minorUnits: 110, currency: "MYR"), detail: "Zones A-C first 2h RM2.20, then RM1.10/h", source: "Mall/GetGo/Radiant, Nov-Dec 2026"),
        .init(name: "R&F Mall", aliases: ["R&F Mall JB"], hourlyEquivalent: Money(minorUnits: 100, currency: "MYR"), detail: "Phase 2 RM1/h first 4h, then RM2/h", source: "Mall/GetGo/Radiant, Nov-Dec 2026"),
        .init(name: "Angsana Johor Bahru Mall", aliases: ["Angsana Mall Plaza Angsana"], hourlyEquivalent: Money(minorUnits: 83, currency: "MYR"), detail: "RM2.50/entry weekday, RM3 weekend; 15min grace", source: "Mall/GetGo/Radiant, Nov-Dec 2026"),
        .init(name: "Beletime Danga Bay", aliases: ["Danga Bay"], hourlyEquivalent: Money(minorUnits: 0, currency: "MYR"), detail: "First 4h free, then RM2/h", source: "Mall/GetGo/Radiant, Nov-Dec 2026"),
        .init(name: "Sunway Big Box Retail Park", aliases: ["Sunway Big Box"], hourlyEquivalent: Money(minorUnits: 0, currency: "MYR"), detail: "Parking fee waived until further notice", source: "Mall/GetGo/Radiant, Nov-Dec 2026"),
        .init(name: "Eco Galleria", aliases: ["Eko Galleria"], hourlyEquivalent: Money(minorUnits: 0, currency: "MYR"), detail: "Free parking", source: "Mall/GetGo/Radiant, Nov-Dec 2026"),
        .init(name: "Pelangi Leisure Mall", aliases: ["Pelangi Leisure"], hourlyEquivalent: Money(minorUnits: 100, currency: "MYR"), detail: "RM1/h", source: "Mall/GetGo/Radiant, Nov-Dec 2026"),
        .init(name: "SKS City Mall", aliases: ["SKS City Mall JBCC"], hourlyEquivalent: Money(minorUnits: 200, currency: "MYR"), detail: "RM2/h (single source; check board)", source: "Mall/GetGo/Radiant, Nov-Dec 2026"),
        .init(name: "LEGOLAND Malaysia Resort", aliases: ["Legoland JB"], hourlyEquivalent: Money(minorUnits: 333, currency: "MYR"), detail: "RM10/entry Zones 1-2", source: "Mall/GetGo/Radiant, Nov-Dec 2026"),
    ]

    private static func normalize(_ s: String) -> String {
        s.lowercased().unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }
            .map(String.init).joined()
    }
    /// Longest normalized name/alias contained in (or containing) the
    /// facility name wins, so "City Square Mall" (SG) beats shorter hits.
    public static func match(facilityName: String) -> MallParkingRate? {
        let target = normalize(facilityName)
        guard !target.isEmpty else { return nil }
        var best: (Int, MallParkingRate)?
        for rate in all {
            for candidate in [rate.name] + rate.aliases where !candidate.isEmpty {
                let key = normalize(candidate)
                guard !key.isEmpty else { continue }
                // Short names (Jem, IMM, NEX) match exactly only, to
                // avoid false substring hits; longer names may contain.
                let hit = target == key || (key.count >= 4 && target.count >= 4
                    && (target.contains(key) || key.contains(target)))
                if hit {
                    if best == nil || key.count > best!.0 { best = (key.count, rate) }
                }
            }
        }
        return best?.1
    }
    /// Enrich a facility with a matched mall rate when it has no known
    /// rate, or its rate is the unknown-mall placeholder.
    public static func enrich(_ facility: ParkingFacility) -> ParkingFacility {
        guard facility.hourlyRate == nil, let rate = match(facilityName: facility.name) else { return facility }
        var f = facility
        f.hourlyRate = rate.hourlyEquivalent
        f.restrictions = "\(rate.detail). Mall rate, check signage (\(rate.source))."
        return f
    }
    public static func enrichAll(_ facilities: [ParkingFacility]) -> [ParkingFacility] {
        facilities.map(enrich)
    }
}

