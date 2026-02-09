import Foundation

struct CircleProposal: Codable, Identifiable {
    let id: UUID
    let circleId: UUID
    let userId: UUID
    let proposalType: ProposalType
    let status: Status
    let title: String
    let description: String?
    let metadata: [String: String]? // For storing type-specific data like new name
    let votesFor: Int
    let votesAgainst: Int
    let votedBy: [UUID]
    let createdAt: Date
    let expiresAt: Date?
    
    // Optional expanded user
    let user: Profile?
    
    enum ProposalType: String, Codable {
        case bailout = "bailout"           // Request to exceed screen time
        case nameChange = "name_change"     // Change circle name
        case kickMember = "kick_member"     // Remove a member
        case other = "other"
    }
    
    enum Status: String, Codable {
        case pending = "pending"
        case approved = "approved"
        case rejected = "rejected"
        case expired = "expired"
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case circleId = "circle_id"
        case userId = "user_id"
        case proposalType = "proposal_type"
        case status
        case title
        case description
        case metadata
        case votesFor = "votes_for"
        case votesAgainst = "votes_against"
        case votedBy = "voted_by"
        case createdAt = "created_at"
        case expiresAt = "expires_at"
        case user
    }
    
    // Helper to check if current user has voted
    func hasVoted(userId: UUID) -> Bool {
        votedBy.contains(userId)
    }
    
    // Get the proposed new name for name change proposals
    var proposedName: String? {
        metadata?["new_name"]
    }
    
    // Helper to attach a user profile
    func with(user: Profile) -> CircleProposal {
        return CircleProposal(
            id: self.id,
            circleId: self.circleId,
            userId: self.userId,
            proposalType: self.proposalType,
            status: self.status,
            title: self.title,
            description: self.description,
            metadata: self.metadata,
            votesFor: self.votesFor,
            votesAgainst: self.votesAgainst,
            votedBy: self.votedBy,
            createdAt: self.createdAt,
            expiresAt: self.expiresAt,
            user: user
        )
    }
}
