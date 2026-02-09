import Foundation

struct BailoutRequest: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let circleId: UUID
    let status: Status
    let createdAt: Date
    let votesFor: Int?
    let votesAgainst: Int?
    let votedBy: [UUID]?
    let reason: String?
    
    // Optional expanded user
    let user: Profile?
    
    enum Status: String, Codable {
        case pending
        case granted
        case denied
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case circleId = "circle_id"
        case status
        case createdAt = "created_at"
        case votesFor = "votes_for"
        case votesAgainst = "votes_against"
        case votedBy = "voted_by"
        case reason
        case user
    }
}
