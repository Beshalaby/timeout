import Foundation
import Supabase
import Combine

class SupabaseManager: ObservableObject {
    static let shared = SupabaseManager()
    
    // REPLACE WITH YOUR ACTUAL SUPABASE CREDENTIALS
    private let supabaseUrl = URL(string: "https://uwycpldiziehsmthwftu.supabase.co")!
    private let supabaseKey = "sb_publishable_f6iuqBWoS3Jxsta4lR0n9Q_UmKzrNLt"
    
    let client: SupabaseClient
    
    // Published properties for UI updates if needed
    @Published var session: Session?
    @Published var user: User?
    
    private init() {
        self.client = SupabaseClient(
            supabaseURL: supabaseUrl,
            supabaseKey: supabaseKey
        )
    }
    
    // MARK: - Auth
    
    func signUp(email: String, password: String, data: [String: AnyJSON] = [:]) async throws -> AuthResponse {
        return try await client.auth.signUp(email: email, password: password, data: data)
    }
    
    func signIn(email: String, password: String) async throws -> Session {
        return try await client.auth.signIn(email: email, password: password)
    }
    
    func signOut() async throws {
        try await client.auth.signOut()
    }
    
    // Using explicit enum type often fails if module is not imported.
    // We default to signup type.
    func verifyOtp(email: String, token: String) async throws -> AuthResponse {
        return try await client.auth.verifyOTP(email: email, token: token, type: .signup)
    }
    
    func signInWithGoogle() async throws -> URL {
        // This returns the URL that the view should open in a SafariView or external browser
        let url = try await client.auth.getOAuthSignInURL(provider: .google, redirectTo: URL(string: "com.monsterstudio.timeout://login-callback"))
        return url
    }
    
    func resetPassword(email: String) async throws {
        try await client.auth.resetPasswordForEmail(email, redirectTo: URL(string: "com.monsterstudio.timeout://reset-callback"))
    }
    
    func getCurrentSession() async -> Session? {
        do {
            return try await client.auth.session
        } catch {
            return nil
        }
    }
    
    func getCurrentUser() async -> User? {
        do {
            let session = try await client.auth.session
            return session.user
        } catch {
            return nil
        }
    }
    
    func deleteAccount() async throws {
        try await client.rpc("delete_account").execute()
    }
    
    // MARK: - Profiles
    
    func getOrCreateProfile(userId: UUID, username: String? = nil) async throws -> Profile {
        do {
            let profile: Profile = try await client
                .from("profiles")
                .select()
                .eq("id", value: userId)
                .single()
                .execute()
                .value
            return profile
        } catch {
            struct ProfileInsert: Encodable {
                let id: UUID
                let username: String?
                let current_mood: String
            }
            
            let insertData = ProfileInsert(id: userId, username: username, current_mood: "neutral")
            
            let created: Profile = try await client
                .from("profiles")
                .insert(insertData)
                .select()
                .single()
                .execute()
                .value
            return created
        }
    }
    
    func updateProfile(userId: UUID, updates: [String: AnyJSON]) async throws -> Profile {
        var finalUpdates = updates
        finalUpdates["updated_at"] = .string(ISO8601DateFormatter().string(from: Date()))
        
        let profile: Profile = try await client
            .from("profiles")
            .update(finalUpdates)
            .eq("id", value: userId)
            .select()
            .single()
            .execute()
            .value
        return profile
    }
    
    func updateDailyStats(userId: UUID, usageSeconds: Int, limitMinutes: Int) async throws {
        let updates: [String: AnyJSON] = [
            "current_usage_seconds": .integer(usageSeconds),
            "daily_limit_minutes": .integer(limitMinutes),
            "updated_at": .string(ISO8601DateFormatter().string(from: Date()))
        ]
        
        // We execute this separately from profile update to avoid race conditions or full profile payload requires
        // We use try? to avoid crashing if columns are missing (though throw is better for debug)
        do {
            try await client.from("profiles").update(updates).eq("id", value: userId).execute()
        } catch {
            print("Failed to update daily stats (maybe columns missing?): \(error)")
            throw error
        }
    }
    
    func updateUserStreak(userId: UUID, streak: Int) async throws {
        let now = ISO8601DateFormatter().string(from: Date())
        
        let updates: [String: AnyJSON] = [
            "current_streak": .integer(streak),
            "last_streak_date": .string(now),
            "updated_at": .string(now)
        ]
        
        do {
            try await client.from("profiles").update(updates).eq("id", value: userId).execute()
        } catch {
            print("Failed to update user streak (maybe columns missing?): \(error)")
            throw error
        }
    }
    
    func updateUsername(userId: UUID, newUsername: String) async throws -> Profile {
        let now = ISO8601DateFormatter().string(from: Date())
        
        struct UsernameUpdate: Encodable {
            let username: String
            let username_changed_at: String
            let updated_at: String
        }
        
        let updateData = UsernameUpdate(
            username: newUsername,
            username_changed_at: now,
            updated_at: now
        )
        
        let profile: Profile = try await client
            .from("profiles")
            .update(updateData)
            .eq("id", value: userId)
            .select()
            .single()
            .execute()
            .value
        return profile
    }
    
    func getProfile(userId: UUID) async throws -> Profile {
        let profile: Profile = try await client
            .from("profiles")
            .select()
            .eq("id", value: userId)
            .single()
            .execute()
            .value
        return profile
    }
    
    // MARK: - Circles
    
    func createCircle(name: String, userId: UUID) async throws -> Circle {
        let joinCode = generateInviteCode()
        
        struct CircleInsert: Encodable {
            let name: String
            let join_code: String
            let created_by: UUID
        }
        
        let circle: Circle = try await client
            .from("circles")
            .insert(CircleInsert(name: name, join_code: joinCode, created_by: userId))
            .select()
            .single()
            .execute()
            .value
            
        struct MemberInsert: Encodable {
            let circle_id: UUID
            let user_id: UUID
            let role: String
            let health_score: Int
        }
        
        _ = try await client
            .from("circle_members")
            .insert(MemberInsert(circle_id: circle.id, user_id: userId, role: "admin", health_score: 100))
            .execute()
            
        return circle
    }
    
    func joinCircle(joinCode: String, userId: UUID) async throws -> (Circle, CircleMember) {
        let circle: Circle = try await client
            .from("circles")
            .select()
            .eq("join_code", value: joinCode.uppercased())
            .single()
            .execute()
            .value
            
        struct MemberInsert: Encodable {
            let circle_id: UUID
            let user_id: UUID
            let health_score: Int
        }
        
        let member: CircleMember = try await client
            .from("circle_members")
            .insert(MemberInsert(circle_id: circle.id, user_id: userId, health_score: 100))
            .select()
            .single()
            .execute()
            .value
            
        return (circle, member)
    }
    
    func getMyCircles(userId: UUID) async throws -> [CircleMember] {
        print("DEBUG: getMyCircles() called for userId: \(userId)")
        
        struct CircleMemberWithCircle: Decodable {
            let userId: UUID
            let circleId: UUID
            let role: CircleMember.Role
            let joinedAt: Date
            let healthScore: Int?
            let streakDays: Int?
            let circle: Circle?
            
            enum CodingKeys: String, CodingKey {
                case userId = "user_id"
                case circleId = "circle_id"
                case role
                case joinedAt = "joined_at"
                case healthScore = "health_score"
                case streakDays = "streak_days"
                case circle
            }
        }
        
        let members: [CircleMember] = try await client
            .from("circle_members")
            .select("*, circle:circles(*)")
            .eq("user_id", value: userId)
            .execute()
            .value
        
        print("DEBUG: getMyCircles() returned \(members.count) memberships")
        for member in members {
            print("DEBUG:   - Circle ID: \(member.circleId), User ID: \(member.userId), Role: \(member.role)")
        }
            
        return members
    }
    
    func getCircleMembers(circleId: UUID) async throws -> [CircleMember] {
        let members: [CircleMember] = try await client
            .from("circle_members")
            .select()
            .eq("circle_id", value: circleId)
            .execute()
            .value
        return members
    }
    
    func getCircleById(circleId: UUID) async throws -> Circle {
        let circle: Circle = try await client
            .from("circles")
            .select()
            .eq("id", value: circleId)
            .single()
            .execute()
            .value
        return circle
    }
    
    func leaveCircle(userId: UUID, circleId: UUID) async throws {
        print("DEBUG: Attempting to leave circle: user=\(userId), circle=\(circleId)")
        
        // First verify the membership exists
        let beforeMembers: [CircleMember] = try await client
            .from("circle_members")
            .select()
            .eq("user_id", value: userId)
            .eq("circle_id", value: circleId)
            .execute()
            .value
        print("DEBUG: Memberships found before delete: \(beforeMembers.count)")
        
        // Perform the delete
        try await client
            .from("circle_members")
            .delete()
            .eq("user_id", value: userId)
            .eq("circle_id", value: circleId)
            .execute()
        print("DEBUG: Delete executed")
        
        // Verify the membership was actually deleted
        let afterMembers: [CircleMember] = try await client
            .from("circle_members")
            .select()
            .eq("user_id", value: userId)
            .eq("circle_id", value: circleId)
            .execute()
            .value
        print("DEBUG: Memberships found after delete: \(afterMembers.count)")
        
        if !afterMembers.isEmpty {
            print("DEBUG: ERROR - Membership still exists after delete! RLS policy may be blocking deletion.")
            throw NSError(domain: "SupabaseManager", code: 403, userInfo: [
                NSLocalizedDescriptionKey: "Failed to delete membership - the record still exists. This is likely due to a database permission (RLS policy) issue."
            ])
        }
        
        print("DEBUG: Successfully left circle - membership verified deleted")
    }
    
    func deleteCircle(circleId: UUID) async throws {
        try await client
            .from("circles")
            .delete()
            .eq("id", value: circleId)
            .execute()
    }
    
    // Manual cascade helpers
    func deleteAllMessages(circleId: UUID) async throws {
        try await client.from("messages").delete().eq("circle_id", value: circleId).execute()
    }
    
    func deleteUserMessages(userId: UUID, circleId: UUID) async throws {
        try await client.from("messages")
            .delete()
            .eq("user_id", value: userId)
            .eq("circle_id", value: circleId)
            .execute()
    }
    
    func deleteAllMembers(circleId: UUID) async throws {
        try await client.from("circle_members").delete().eq("circle_id", value: circleId).execute()
    }
    
    func deleteAllBailoutRequests(circleId: UUID) async throws {
        try await client.from("bailout_requests").delete().eq("circle_id", value: circleId).execute()
    }
    
    func updateCircleStreak(circleId: UUID, streak: Int) async throws -> Circle {
        let circle: Circle = try await client
            .from("circles")
            .update(["current_streak": streak])
            .eq("id", value: circleId)
            .select()
            .single()
            .execute()
            .value
        return circle
    }
    
    func updateCircleName(circleId: UUID, name: String) async throws -> Circle {
        struct CircleNameUpdate: Encodable {
            let name: String
        }
        
        let circle: Circle = try await client
            .from("circles")
            .update(CircleNameUpdate(name: name))
            .eq("id", value: circleId)
            .select()
            .single()
            .execute()
            .value
        return circle
    }
    
    func getCircleMembersWithProfiles(circleId: UUID) async throws -> [(member: CircleMember, profile: Profile)] {
        // 1. Fetch raw members without embedding
        let members: [CircleMember] = try await client
            .from("circle_members")
            .select() // No embedding
            .eq("circle_id", value: circleId)
            .execute()
            .value
            
        if members.isEmpty { return [] }
        
        // 2. Collect unique user IDs
        let userIds = Array(Set(members.map { $0.userId }))
        
        // 3. Fetch profiles
        let profiles: [Profile] = try await client
            .from("profiles")
            .select()
            .in("id", values: userIds)
            .execute()
            .value
            
        // 4. Map together
        let profilesDict = Dictionary(uniqueKeysWithValues: profiles.map { ($0.id, $0) })
        
        return members.compactMap { member in
            guard let profile = profilesDict[member.userId] else { return nil }
            return (member: member, profile: profile)
        }
    }
    
    // MARK: - Bailouts
    
    func requestBailout(userId: UUID, circleId: UUID, reason: String?) async throws -> BailoutRequest {
        struct BailoutInsert: Encodable {
            let user_id: UUID
            let circle_id: UUID
            let status: String
            let votes_for: Int
            let votes_against: Int
            let voted_by: [String]
            let reason: String?
        }
        
        let insertData = BailoutInsert(
            user_id: userId, 
            circle_id: circleId, 
            status: "pending", 
            votes_for: 0, 
            votes_against: 0, 
            voted_by: [], 
            reason: reason
        )
        
        let request: BailoutRequest = try await client
            .from("bailout_requests")
            .insert(insertData)
            .select()
            .single()
            .execute()
            .value
        return request
    }
    
    func voteOnBailout(requestId: UUID, userId: UUID, approve: Bool) async throws -> BailoutRequest {
        let request: BailoutRequest = try await client
            .from("bailout_requests")
            .select()
            .eq("id", value: requestId)
            .single()
            .execute()
            .value
            
        if let votedBy = request.votedBy, votedBy.contains(userId) {
            throw NSError(domain: "SupabaseManager", code: 400, userInfo: [NSLocalizedDescriptionKey: "Already voted"])
        }
        
        let currentVotesFor = request.votesFor ?? 0
        let currentVotesAgainst = request.votesAgainst ?? 0
        var currentVotedBy = request.votedBy ?? []
        currentVotedBy.append(userId)
        
        struct VoteUpdate: Encodable {
            let votes_for: Int
            let votes_against: Int
            let voted_by: [UUID]
        }
        
        let updateData = VoteUpdate(
            votes_for: approve ? currentVotesFor + 1 : currentVotesFor,
            votes_against: approve ? currentVotesAgainst : currentVotesAgainst + 1,
            voted_by: currentVotedBy
        )
        
        let updated: BailoutRequest = try await client
            .from("bailout_requests")
            .update(updateData)
            .eq("id", value: requestId)
            .select()
            .single()
            .execute()
            .value
            
        return updated
    }
    
    func getPendingBailouts(circleId: UUID) async throws -> [BailoutRequest] {
        // 1. Fetch requests without embedding
        let requests: [BailoutRequest] = try await client
            .from("bailout_requests")
            .select() // No embedding
            .eq("circle_id", value: circleId)
            .eq("status", value: "pending")
            .order("created_at", ascending: false)
            .execute()
            .value
            
        if requests.isEmpty { return [] }
        
        // 2. Collect unique user IDs
        let userIds = Array(Set(requests.map { $0.userId }))
        
        // 3. Fetch profiles
        let profiles: [Profile] = try await client
            .from("profiles")
            .select()
            .in("id", values: userIds)
            .execute()
            .value
            
        // 4. Attach profiles
        let profilesDict = Dictionary(uniqueKeysWithValues: profiles.map { ($0.id, $0) })
        
        return requests.map { request in
            if let profile = profilesDict[request.userId] {
                // Reconstruct BailoutRequest with the user attached
                return BailoutRequest(
                    id: request.id,
                    userId: request.userId,
                    circleId: request.circleId,
                    status: request.status,
                    createdAt: request.createdAt,
                    votesFor: request.votesFor,
                    votesAgainst: request.votesAgainst,
                    votedBy: request.votedBy,
                    reason: request.reason,
                    user: profile
                )
            }
            return request
        }
    }
    
    func resolveBailoutRequest(requestId: UUID, status: BailoutRequest.Status) async throws -> BailoutRequest {
        let updated: BailoutRequest = try await client
            .from("bailout_requests")
            .update(["status": status.rawValue])
            .eq("id", value: requestId)
            .select()
            .single()
            .execute()
            .value
        return updated
    }
    
    // MARK: - Circle Proposals
    
    func createProposal(
        circleId: UUID,
        userId: UUID,
        type: CircleProposal.ProposalType,
        title: String,
        description: String?,
        metadata: [String: String]? = nil
    ) async throws -> CircleProposal {
        struct ProposalInsert: Encodable {
            let circle_id: UUID
            let user_id: UUID
            let proposal_type: String
            let status: String
            let title: String
            let description: String?
            let metadata: [String: String]?
            let votes_for: Int
            let votes_against: Int
            let voted_by: [UUID]
        }
        
        // Auto-vote logic: Creator automatically votes YES
        var initialMetadata = metadata ?? [:]
        initialMetadata["approvers"] = userId.uuidString
        
        let insertData = ProposalInsert(
            circle_id: circleId,
            user_id: userId,
            proposal_type: type.rawValue,
            status: "pending",
            title: title,
            description: description,
            metadata: initialMetadata,
            votes_for: 1, // Start with 1 vote
            votes_against: 0,
            voted_by: [userId] // Creator has voted
        )
        
        let proposal: CircleProposal = try await client
            .from("circle_proposals")
            .insert(insertData)
            .select() // Remove embedding
            .single()
            .execute()
            .value
            
        // Manually fetch profile to attach
        let profile = try await getProfile(userId: userId)
        return proposal.with(user: profile)
    }
    
    func getRecentProposals(circleId: UUID) async throws -> [CircleProposal] {
        let proposals: [CircleProposal] = try await client
            .from("circle_proposals")
            .select() // Remove embedding
            .eq("circle_id", value: circleId)
            .order("created_at", ascending: false)
            .limit(20) // Limit to last 20
            .execute()
            .value
            
        // Manually fetch profiles
        let userIds = Array(Set(proposals.map { $0.userId }))
        
        if userIds.isEmpty {
            return proposals
        }
        
        let profiles: [Profile] = try await client
            .from("profiles")
            .select()
            .in("id", values: userIds)
            .execute()
            .value
            
        // Attach profiles
        let profilesDict = Dictionary(uniqueKeysWithValues: profiles.map { ($0.id, $0) })
        return proposals.map { proposal in
            if let profile = profilesDict[proposal.userId] {
                return proposal.with(user: profile)
            }
            return proposal
        }
    }
    
    func voteOnProposal(proposalId: UUID, userId: UUID, approve: Bool) async throws -> CircleProposal {
        // Get current proposal
        let proposal: CircleProposal = try await client
            .from("circle_proposals")
            .select() // Remove embedding
            .eq("id", value: proposalId)
            .single()
            .execute()
            .value
        
        // Check if already voted
        if proposal.votedBy.contains(userId) {
            throw NSError(domain: "SupabaseManager", code: 400, userInfo: [NSLocalizedDescriptionKey: "You have already voted on this proposal"])
        }
        
        var newVotedBy = proposal.votedBy
        newVotedBy.append(userId)
        
        // Update metadata to track vote direction
        var currentMetadata = proposal.metadata ?? [:]
        
        if approve {
            var currentApprovers = currentMetadata["approvers"]?.components(separatedBy: ",") ?? []
            currentApprovers.append(userId.uuidString)
            currentMetadata["approvers"] = currentApprovers.joined(separator: ",")
        } else {
            var currentRejectors = currentMetadata["rejectors"]?.components(separatedBy: ",") ?? []
            currentRejectors.append(userId.uuidString)
            currentMetadata["rejectors"] = currentRejectors.joined(separator: ",")
        }
        
        struct VoteUpdate: Encodable {
            let votes_for: Int
            let votes_against: Int
            let voted_by: [UUID]
            let metadata: [String: String]
        }
        
        let updateData = VoteUpdate(
            votes_for: approve ? proposal.votesFor + 1 : proposal.votesFor,
            votes_against: approve ? proposal.votesAgainst : proposal.votesAgainst + 1,
            voted_by: newVotedBy,
            metadata: currentMetadata
        )
        
        let updated: CircleProposal = try await client
            .from("circle_proposals")
            .update(updateData)
            .eq("id", value: proposalId)
            .select() // Remove embedding
            .single()
            .execute()
            .value
        
        // Fetch and attach profile
        let profile = try await getProfile(userId: updated.userId)
        return updated.with(user: profile)
    }
    
    func removeVote(proposalId: UUID, userId: UUID) async throws -> CircleProposal {
        // Get current proposal
        let proposal: CircleProposal = try await client
            .from("circle_proposals")
            .select() // Remove embedding
            .eq("id", value: proposalId)
            .single()
            .execute()
            .value
            
        // Check if user voted
        guard proposal.votedBy.contains(userId) else {
            throw NSError(domain: "SupabaseManager", code: 400, userInfo: [NSLocalizedDescriptionKey: "User has not voted on this proposal"])
        }
        
        // Determine original vote
        guard let metadata = proposal.metadata else {
            // Legacy vote - cannot remove safely because we don't know direction
            throw NSError(domain: "SupabaseManager", code: 400, userInfo: [NSLocalizedDescriptionKey: "Cannot remove legacy vote (unknown direction)"])
        }
        
        let approvers = metadata["approvers"]?.components(separatedBy: ",") ?? []
        let rejectors = metadata["rejectors"]?.components(separatedBy: ",") ?? []
        let uid = userId.uuidString
        
        let wasApproval = approvers.contains(uid)
        let wasRejection = rejectors.contains(uid)
        
        guard wasApproval || wasRejection else {
             throw NSError(domain: "SupabaseManager", code: 400, userInfo: [NSLocalizedDescriptionKey: "Cannot remove vote (direction not found in metadata)"])
        }
        
        // Calculate new values
        let newVotesFor = wasApproval ? max(0, proposal.votesFor - 1) : proposal.votesFor
        let newVotesAgainst = wasRejection ? max(0, proposal.votesAgainst - 1) : proposal.votesAgainst
        let newVotedBy = proposal.votedBy.filter { $0 != userId }
        
        // Update metadata
        var newMetadata = metadata
        if wasApproval {
            newMetadata["approvers"] = approvers.filter { $0 != uid }.joined(separator: ",")
        }
        if wasRejection {
             newMetadata["rejectors"] = rejectors.filter { $0 != uid }.joined(separator: ",")
        }
        
        struct RemoveVoteUpdate: Encodable {
            let votes_for: Int
            let votes_against: Int
            let voted_by: [UUID]
            let metadata: [String: String]
        }
        
        let updateData = RemoveVoteUpdate(
            votes_for: newVotesFor,
            votes_against: newVotesAgainst,
            voted_by: newVotedBy,
            metadata: newMetadata
        )
        
        let updated: CircleProposal = try await client
             .from("circle_proposals")
             .update(updateData)
             .eq("id", value: proposalId)
             .select() // Remove embedding
             .single()
             .execute()
             .value
             
        // Fetch and attach profile
        let profile = try await getProfile(userId: updated.userId)
        return updated.with(user: profile)
    }
    
    func resolveProposal(proposalId: UUID, status: CircleProposal.Status) async throws -> CircleProposal {
        struct StatusUpdate: Encodable {
            let status: String
        }
        
        let updated: CircleProposal = try await client
            .from("circle_proposals")
            .update(StatusUpdate(status: status.rawValue))
            .eq("id", value: proposalId)
            .select() // Remove embedding
            .single()
            .execute()
            .value
            
        // Fetch and attach profile
        let profile = try await getProfile(userId: updated.userId)
        return updated.with(user: profile)
    }
    
    func executeProposal(proposal: CircleProposal) async throws {
        // Execute the proposal based on its type
        switch proposal.proposalType {
        case .nameChange:
            if let newName = proposal.metadata?["new_name"] {
                _ = try await updateCircleName(circleId: proposal.circleId, name: newName)
            }
        case .bailout:
            // Grant the requested time by increasing the user's daily limit
            if let amountString = proposal.metadata?["amount"],
               let amount = Int(amountString) {
                let profile = try await getProfile(userId: proposal.userId)
                let currentLimit = profile.dailyLimitMinutes ?? 120
                let newLimit = currentLimit + amount
                let updates: [String: AnyJSON] = [
                    "daily_limit_minutes": .integer(newLimit),
                    "updated_at": .string(ISO8601DateFormatter().string(from: Date()))
                ]
                try await client.from("profiles").update(updates).eq("id", value: proposal.userId).execute()
                print("DEBUG: Bailout executed - increased daily limit by \(amount)m to \(newLimit)m for user \(proposal.userId)")
            }
        case .kickMember:
            if let memberIdString = proposal.metadata?["member_id"],
               let memberId = UUID(uuidString: memberIdString) {
                try await leaveCircle(userId: memberId, circleId: proposal.circleId)
            }
        case .other:
            break
        }
    }
    
    // MARK: - Time Borrowing
    
    func requestBorrow(userId: UUID, circleId: UUID, amountMinutes: Int) async throws -> CircleProposal {
        let title = "Requesting \(amountMinutes)m"
        let description = "I need more time today!"
        let metadata = ["amount": "\(amountMinutes)"]
        
        return try await createProposal(
            circleId: circleId,
            userId: userId,
            type: .bailout,
            title: title,
            description: description,
            metadata: metadata
        )
    }
    
    func lendTime(proposal: CircleProposal, lenderId: UUID) async throws {
        guard proposal.proposalType == .bailout,
              let amountString = proposal.metadata?["amount"],
              let amount = Int(amountString) else {
            throw NSError(domain: "SupabaseManager", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid borrow request"])
        }
        
        let params: [String: AnyJSON] = [
            "sender_id": .string(lenderId.uuidString),
            "receiver_id": .string(proposal.userId.uuidString),
            "amount": .integer(amount),
            "proposal_id": .string(proposal.id.uuidString)
        ]
        
        try await client.rpc("transfer_time", params: params).execute()
    }
    
    // MARK: - Messages
    
    func sendMessage(circleId: UUID, userId: UUID, content: String) async throws -> Message {
        let insertData: [String: AnyJSON] = [
            "circle_id": .string(circleId.uuidString),
            "user_id": .string(userId.uuidString),
            "content": .string(content)
        ]
        let msg: Message = try await client
            .from("messages")
            .insert(insertData)
            .select("*, user:profiles(*)")
            .single()
            .execute()
            .value
        return msg
    }
    
    func getMessages(circleId: UUID, limit: Int = 50, before: Date? = nil) async throws -> [Message] {
        // 1. Fetch raw messages without embedding
        // Start chain with filters
        var query = client
            .from("messages")
            .select() // No embedding to avoid relationship errors
            .eq("circle_id", value: circleId)
            
        if let beforeDate = before {
            // If pagination cursor provided, get messages OLDER than this date
             query = query.lt("created_at", value: ISO8601DateFormatter().string(from: beforeDate))
        }
        
        // Apply modifiers (order, limit) at the end
        let messages: [Message] = try await query
            .order("created_at", ascending: false)
            .limit(limit)
            .execute()
            .value
            
        if messages.isEmpty { return [] }
        
        // 2. Collect unique user IDs
        let userIds = Array(Set(messages.map { $0.userId }))
        
        // 3. Fetch profiles for these users
        let profiles: [Profile] = try await client
            .from("profiles")
            .select()
            .in("id", values: userIds)
            .execute()
            .value
            
        // 4. Attach profiles to messages manually
        let profilesDict = Dictionary(uniqueKeysWithValues: profiles.map { ($0.id, $0) })
        
        let processedMessages = messages.map { message in
            return Message(
                id: message.id,
                circleId: message.circleId,
                userId: message.userId,
                content: message.content,
                createdAt: message.createdAt,
                user: profilesDict[message.userId]
            )
        }
        
        // Return sorted chronologically (Oldest -> Newest) for the UI to display correctly
        return processedMessages.sorted { $0.createdAt < $1.createdAt }
    }
    
    // MARK: - Realtime
    
    func subscribeToCircle(circleId: UUID) -> RealtimeChannelV2 {
        let channel = client.channel("circle:\(circleId)")
        
        let changeStream = channel.postgresChange(
            InsertAction.self,
            schema: "public",
            table: "circle_members",
            filter: .eq("circle_id", value: circleId.uuidString)
        )
        
        Task {
            try? await channel.subscribeWithError()
            for await _ in changeStream {
                print("Circle update received")
            }
        }
        
        return channel
    }

    func subscribeToBailoutRequests(circleId: UUID) -> RealtimeChannelV2 {
        let channel = client.channel("bailout:\(circleId)")
        
        let changeStream = channel.postgresChange(
            AnyAction.self,
            schema: "public",
            table: "bailout_requests",
            filter: .eq("circle_id", value: circleId.uuidString)
        )
        
        Task {
            try? await channel.subscribeWithError()
            for await _ in changeStream {
                print("Bailout update received")
            }
        }
        
        return channel
    }

    func subscribeToMessages(circleId: UUID) -> AsyncThrowingStream<Message, Error> {
        return AsyncThrowingStream { continuation in
            // Use a unique channel ID to avoid "already joined" errors if multiple consumers exist or cleanup lagged
            let channelId = "messages:\(circleId):\(UUID().uuidString)"
            let channel = client.channel(channelId)
            
            let changeStream = channel.postgresChange(
                InsertAction.self,
                schema: "public",
                table: "messages",
                filter: .eq("circle_id", value: circleId.uuidString)
            )
            
            let streamTask = Task {
                print("DEBUG: Subscribing to messages channel for \(circleId)")
                do {
                    // Reverting to subscribeWithError since subscribe() might not return status or be async in this SDK version
                    try await channel.subscribeWithError()
                    print("DEBUG: Subscribed successfully")
                } catch {
                    print("DEBUG: Subscription error: \(error)")
                }
                
                for await change in changeStream {
                    print("DEBUG: Realtime message event received")
                    do {
                        let jsonDecoder = JSONDecoder()
                        jsonDecoder.dateDecodingStrategy = .iso8601
                        let data = try JSONEncoder().encode(change.record)
                        
                        // 1. Decode the basic message (user will be nil)
                        let rawMessage = try jsonDecoder.decode(Message.self, from: data)
                        print("DEBUG: Decoded raw message: \(rawMessage.id), content: \(rawMessage.content)")
                        
                        // 2. Fetch the user profile
                        var completedMessage = rawMessage
                         if let profile = try? await self.getProfile(userId: rawMessage.userId) {
                            print("DEBUG: Fetched profile for message: \(profile.username ?? "unknown")")
                            // Reconstruct message with user
                             completedMessage = Message(
                                id: rawMessage.id,
                                circleId: rawMessage.circleId,
                                userId: rawMessage.userId,
                                content: rawMessage.content,
                                createdAt: rawMessage.createdAt,
                                user: profile
                            )
                        } else {
                            print("DEBUG: Failed to fetch profile for user: \(rawMessage.userId)")
                        }
                        
                        continuation.yield(completedMessage)
                    } catch {
                        print("DEBUG: Error decoding or processing message: \(error)")
                    }
                }
                print("DEBUG: Message stream finished")
                continuation.finish()
            }
            
            // Handle cancellation/termination
            continuation.onTermination = { @Sendable _ in
                print("DEBUG: Message stream terminated for \(circleId)")
                streamTask.cancel()
                Task {
                    await channel.unsubscribe()
                }
            }
        }
    }
    
    func subscribeToProposals(circleId: UUID) -> AsyncThrowingStream<CircleProposal, Error> {
        return AsyncThrowingStream { continuation in
            let channelId = "proposals:\(circleId):\(UUID().uuidString)"
            let channel = client.channel(channelId)
            
            let changeStream = channel.postgresChange(
                AnyAction.self, // Listen for INSERT and UPDATE
                schema: "public",
                table: "circle_proposals",
                filter: .eq("circle_id", value: circleId.uuidString)
            )
            
            let streamTask = Task {
                print("DEBUG: Subscribing to proposals channel for \(circleId)")
                do {
                    try await channel.subscribeWithError()
                    print("DEBUG: Subscribed to proposals successfully")
                } catch {
                    print("DEBUG: Proposal subscription error: \(error)")
                }
                
                for await change in changeStream {
                    print("DEBUG: Realtime proposal event received")
                    do {
                        let jsonDecoder = JSONDecoder()
                        jsonDecoder.dateDecodingStrategy = .iso8601
                        
                        var recordData: Data?
                        
                        switch change {
                        case .insert(let action):
                            recordData = try JSONEncoder().encode(action.record)
                        case .update(let action):
                            recordData = try JSONEncoder().encode(action.record)
                        default:
                            print("DEBUG: Ignoring proposal event type")
                            continue
                        }
                        
                        guard let data = recordData else { continue }
                        
                        // 1. Decode basic proposal
                        let rawProposal = try jsonDecoder.decode(CircleProposal.self, from: data)
                        print("DEBUG: Decoded proposal: \(rawProposal.title)")
                        
                        // 2. Fetch user profile if needed (for avatar/name)
                        var completedProposal = rawProposal
                        if let profile = try? await self.getProfile(userId: rawProposal.userId) {
                            completedProposal = rawProposal.with(user: profile)
                        }
                        
                        continuation.yield(completedProposal)
                    } catch {
                         print("DEBUG: Error decoding proposal: \(error)")
                    }
                }
                print("DEBUG: Proposal stream finished")
                continuation.finish()
            }
            
            continuation.onTermination = { @Sendable _ in
                print("DEBUG: Proposal stream terminated for \(circleId)")
                streamTask.cancel()
                Task {
                    await channel.unsubscribe()
                } 
            }
        }
    }
    
    // Helper
    private func generateInviteCode() -> String {
        let chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
        return String((0..<6).map { _ in chars.randomElement()! })
    }
}

