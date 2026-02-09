import Foundation

struct Circle: Codable, Identifiable {
    let id: UUID
    let name: String
    let joinCode: String
    let currentStreak: Int
    let gardenHealthScore: Int
    let createdAt: Date
    let createdBy: UUID?
    
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case joinCode = "join_code"
        case currentStreak = "current_streak"
        case gardenHealthScore = "garden_health_score"
        case createdAt = "created_at"
        case createdBy = "created_by"
    }
}
