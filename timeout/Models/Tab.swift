import Foundation

enum Tab: String, CaseIterable {
    case home = "house"
    case circle = "person.2"
    case goals = "target"
    case settings = "gearshape"
    
    var title: String {
        switch self {
        case .home: return "Home"
        case .circle: return "Circle"
        case .goals: return "Goals"
        case .settings: return "Settings"
        }
    }
    
    var filledIcon: String {
        switch self {
        case .home: return "house.fill"
        case .circle: return "person.2.fill"
        case .goals: return "target"
        case .settings: return "gearshape.fill"
        }
    }
}
