import Foundation
import Combine

struct CircleMember: Codable, Identifiable {
    var id: String { "\(circleId)-\(userId)" } // Composite ID for Identifiable conformance
    
    let userId: UUID
    let circleId: UUID
    let role: Role
    let joinedAt: Date
    let healthScore: Int?
    let streakDays: Int?
    
    enum Role: String, Codable {
        case admin
        case member
    }
    
    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case circleId = "circle_id"
        case role
        case joinedAt = "joined_at"
        case healthScore = "health_score"
        case streakDays = "streak_days"
    }
}
