import Foundation

struct Message: Codable, Identifiable {
    let id: UUID
    let circleId: UUID
    let userId: UUID
    let content: String
    let createdAt: Date
    
    // Optional expanded user
    let user: Profile?
    
    enum CodingKeys: String, CodingKey {
        case id
        case circleId = "circle_id"
        case userId = "user_id"
        case content
        case createdAt = "created_at"
        case user
    }
}
