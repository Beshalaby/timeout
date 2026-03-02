import Foundation
import SwiftUI
import Combine
import Supabase

@MainActor
class GroupViewModel: ObservableObject {
    enum ChatItem: Identifiable {
        case message(Message)
        case proposal(CircleProposal)
        
        var id: UUID {
            switch self {
            case .message(let m): return m.id
            case .proposal(let p): return p.id
            }
        }
        
        var createdAt: Date {
            switch self {
            case .message(let m): return m.createdAt
            case .proposal(let p): return p.createdAt
            }
        }
    }
    
    @Published var messages: [Message] = []
    @Published var newMessage = ""
    @Published var circle: Circle?
    @Published var members: [CircleMember] = []
    @Published var membersWithProfiles: [(member: CircleMember, profile: Profile)] = []
    @Published var currentUserRole: CircleMember.Role?
    @Published var errorMessage: String?
    @Published var activeProposals: [CircleProposal] = []
    @Published var isLending = false

    private var messageSubscriptionTask: Task<Void, Never>?
    
    var chatItems: [ChatItem] {
        let messsageItems = messages.map { ChatItem.message($0) }
        let proposalItems = activeProposals.map { ChatItem.proposal($0) }
        return (messsageItems + proposalItems).sorted { $0.createdAt < $1.createdAt }
    }
    
    private let supabase = SupabaseManager.shared
    
    var currentUser: User? {
        // We can get this from AuthViewModel or SupabaseManager
        // Ideally checking SupabaseManager.shared.client.auth.user but async
        return nil // Placeholder, will rely on injection or async fetch
    }
    
    func loadData() async {
        print("DEBUG: loadData() called")
        // Cancel any existing subscription before starting fresh
        messageSubscriptionTask?.cancel()
        messageSubscriptionTask = nil
        do {
            guard let user = try await supabase.getCurrentUser() else {
                print("DEBUG: No current user in loadData")
                return
            }
            print("DEBUG: loadData for user: \(user.id)")

            // 1. Get User's Circle
            // For MVP assuming 1 circle
            let circles = try await supabase.getMyCircles(userId: user.id)
            print("DEBUG: Found \(circles.count) circle memberships")
            
            guard let firstMembership = circles.first else { 
                print("DEBUG: No circle memberships found, clearing state")
                self.circle = nil
                self.currentUserRole = nil
                self.messages = []
                self.members = []
                return 
            }
            
            print("DEBUG: Found membership for circle: \(firstMembership.circleId)")
            self.currentUserRole = firstMembership.role
            
            // We need to fetch the circle details if not included fully or just use ID
            // The Manager returns [CircleMember] which has `circleId`
            // Let's fetch the circle details
            self.circle = try await supabase.getCircleById(circleId: firstMembership.circleId)
            print("DEBUG: Loaded circle: \(self.circle?.name ?? "unknown")")
            
            if let circleId = self.circle?.id {
                // 2. Get Messages
                self.messages = try await supabase.getMessages(circleId: circleId)
                
                // 3. Subscribe — store the task so it can be cancelled on the next loadData() call
                messageSubscriptionTask = Task {
                    do {
                        for try await message in supabase.subscribeToMessages(circleId: circleId) {
                            guard !Task.isCancelled else { break }
                            // Avoid duplicates if we just sent it
                            if !self.messages.contains(where: { $0.id == message.id }) {
                                self.messages.append(message)
                            }
                        }
                    } catch {
                        if !Task.isCancelled {
                            print("DEBUG: Message subscription error: \(error)")
                        }
                    }
                }
            }
        } catch {
            print("DEBUG: Group load error: \(error)")
            self.errorMessage = "Failed to load group: \(error.localizedDescription)"
        }
    }
    
    func sendMessage() async {
        guard !newMessage.isEmpty else { return }
        guard let circleId = circle?.id else { return }
        guard let user = try? await supabase.getCurrentUser() else { return }
        
        let content = newMessage
        // Create a local variable for the optimistic update or wait for server
        // Let's keep input until success to avoid data loss during debug
        
        do {
            let sentMessage = try await supabase.sendMessage(circleId: circleId, userId: user.id, content: content)
            
            // Success - clear input
            self.newMessage = ""
            
            // Optimistic update or manual append
            if !self.messages.contains(where: { $0.id == sentMessage.id }) {
                self.messages.append(sentMessage)
            }
        } catch {
            print("Send error: \(error)")
            self.errorMessage = "Failed to send: \(error.localizedDescription)"
        }
    }
    
    func leaveCircle() async {
        print("DEBUG: leaveCircle() called")
        
        guard let circleId = circle?.id else {
            print("DEBUG: No circle ID found, returning early")
            return
        }
        print("DEBUG: Circle ID: \(circleId)")
        
        guard let user = try? await supabase.getCurrentUser() else {
            print("DEBUG: Could not get current user, returning early")
            return
        }
        print("DEBUG: User ID: \(user.id)")
        
        do {
            // Check if we are the last member
            let members = try await supabase.getCircleMembers(circleId: circleId)
            print("DEBUG: Circle has \(members.count) members")
            
            if members.count <= 1 {
                // If we are the last person, we must DISBAND (delete circle)
                // This is the only way to avoid orphans and FK issues
                print("DEBUG: User is last member, calling deleteCircle()")
                await deleteCircle()
                return
            }
            
            // Standard leave for non-last members
            // 1. Delete your own messages first to avoid FK constraints
            print("DEBUG: Deleting user's messages...")
            try? await supabase.deleteUserMessages(userId: user.id, circleId: circleId)
            
            // 2. Remove membership
            print("DEBUG: Calling supabase.leaveCircle()...")
            try await supabase.leaveCircle(userId: user.id, circleId: circleId)
            
            // 3. Clear local state
            print("DEBUG: Clearing local state...")
            messageSubscriptionTask?.cancel()
            messageSubscriptionTask = nil
            self.circle = nil
            self.messages = []
            self.members = []
            self.currentUserRole = nil

            print("DEBUG: Successfully left circle")
        } catch {
            print("DEBUG: Leave error: \(error)")
            self.errorMessage = "Failed to leave circle: \(error.localizedDescription). If you sent messages, they might be blocking your exit."
            await loadData()
        }
    }
    
    func deleteCircle() async {
        print("DEBUG: deleteCircle() called")
        guard let circleId = circle?.id else {
            print("DEBUG: No circle ID in deleteCircle")
            return
        }
        print("DEBUG: Deleting circle: \(circleId)")
        
        do {
            // Manual cascade: Delete dependencies first
            // We ignore errors on dependencies to try to delete as much as possible
            print("DEBUG: Deleting all messages...")
            try? await supabase.deleteAllMessages(circleId: circleId)
            print("DEBUG: Deleting all bailout requests...")
            try? await supabase.deleteAllBailoutRequests(circleId: circleId)
            print("DEBUG: Deleting all members...")
            try? await supabase.deleteAllMembers(circleId: circleId)
            
            // Delete the circle itself
            print("DEBUG: Deleting circle record...")
            try await supabase.deleteCircle(circleId: circleId)
            
            print("DEBUG: Circle deleted, clearing local state")
            messageSubscriptionTask?.cancel()
            messageSubscriptionTask = nil
            self.circle = nil
            self.messages = []
            self.members = []
            self.currentUserRole = nil
        } catch {
            print("DEBUG: Delete circle error: \(error)")
            self.errorMessage = "Failed to delete circle: \(error.localizedDescription). There might be active data blocking this deletion."
            await loadData()
        }
    }
    
    func createCircle(name: String) async {
        print("DEBUG: ⚠️ createCircle() called with name: '\(name)'")
        guard !name.isEmpty else {
            print("DEBUG: createCircle() - name is empty, returning")
            return
        }
        guard let user = try? await supabase.getCurrentUser() else {
            print("DEBUG: createCircle() - no user, returning")
            return
        }
        
        print("DEBUG: Creating circle for user: \(user.id)")
        do {
            let circle = try await supabase.createCircle(name: name, userId: user.id)
            print("DEBUG: Circle created: \(circle.name) with ID: \(circle.id)")
            self.circle = circle
            await loadData()
        } catch {
            print("DEBUG: Create error: \(error)")
            self.errorMessage = "Failed to create circle: \(error.localizedDescription)"
        }
    }
    
    func joinCircle(code: String) async {
        print("DEBUG: ⚠️ joinCircle() called with code: '\(code)'")
        guard !code.isEmpty else {
            print("DEBUG: joinCircle() - code is empty, returning")
            return
        }
        guard let user = try? await supabase.getCurrentUser() else {
            print("DEBUG: joinCircle() - no user, returning")
            return
        }
        
        print("DEBUG: Joining circle for user: \(user.id)")
        do {
            let (circle, _) = try await supabase.joinCircle(joinCode: code, userId: user.id)
            print("DEBUG: Joined circle: \(circle.name)")
            self.circle = circle
            await loadData()
        } catch {
            print("DEBUG: Join error: \(error)")
            self.errorMessage = "Failed to join circle: \(error.localizedDescription)"
        }
    }
    
    func updateCircleName(_ name: String) async {
        print("DEBUG: updateCircleName called with name: '\(name)'")
        guard let circleId = circle?.id else {
            print("DEBUG: No circle ID found")
            return
        }
        guard !name.isEmpty else {
            print("DEBUG: Name is empty")
            return
        }
        
        print("DEBUG: Updating circle \(circleId) with name: '\(name)'")
        do {
            let updated = try await supabase.updateCircleName(circleId: circleId, name: name)
            print("DEBUG: Circle name updated successfully to: '\(updated.name)'")
            self.circle = updated
        } catch {
            print("DEBUG: Update circle name error: \(error)")
            self.errorMessage = "Failed to update circle name: \(error.localizedDescription)"
        }
    }
    
    func loadMembersWithProfiles() async {
        guard let circleId = circle?.id else { return }
        
        do {
            self.membersWithProfiles = try await supabase.getCircleMembersWithProfiles(circleId: circleId)
        } catch {
            print("DEBUG: Load members error: \(error)")
        }
    }
    
    // MARK: - Proposals
    
    func loadProposals() async {
        guard let circleId = circle?.id else { return }
        
        do {
            // Fetch recent proposals (pending + history)
            self.activeProposals = try await supabase.getRecentProposals(circleId: circleId)
            print("DEBUG: Loaded \(activeProposals.count) proposals")
        } catch {
            print("DEBUG: Load proposals error: \(error)")
        }
    }
    
    func createProposal(
        type: CircleProposal.ProposalType,
        title: String,
        description: String? = nil,
        metadata: [String: String]? = nil
    ) async -> Bool {
        guard let circleId = circle?.id else { return false }
        guard let user = try? await supabase.getCurrentUser() else { return false }
        
        do {
            let proposal = try await supabase.createProposal(
                circleId: circleId,
                userId: user.id,
                type: type,
                title: title,
                description: description,
                metadata: metadata
            )
            print("DEBUG: Created proposal: \(proposal.title)")
            
            // Check for immediate resolution (e.g. single member circle)
            await checkAndResolveProposal(proposal)
            
            // Refresh proposals
            await loadProposals()
            return true
        } catch {
            print("DEBUG: Create proposal error: \(error)")
            self.errorMessage = "Failed to create proposal: \(error.localizedDescription)"
            return false
        }
    }
    
    func voteOnProposal(_ proposal: CircleProposal, approve: Bool) async {
        guard let user = try? await supabase.getCurrentUser() else { return }
        
        do {
            let updated = try await supabase.voteOnProposal(
                proposalId: proposal.id,
                userId: user.id,
                approve: approve
            )
            print("DEBUG: Voted on proposal, votes: \(updated.votesFor) for, \(updated.votesAgainst) against")
            
            // Check if proposal should be resolved
            await checkAndResolveProposal(updated)
            
            // Refresh proposals
            await loadProposals()
        } catch {
            print("DEBUG: Vote error: \(error)")
            self.errorMessage = error.localizedDescription
        }
    }
    
    func removeVote(proposal: CircleProposal) async {
        guard let user = try? await supabase.getCurrentUser() else { return }

        do {
            _ = try await supabase.removeVote(proposalId: proposal.id, userId: user.id)
            print("DEBUG: Removed vote")
            await loadProposals()
        } catch {
            print("DEBUG: Remove vote error: \(error)")
            self.errorMessage = error.localizedDescription
        }
    }

    func lendTime(proposal: CircleProposal) async {
        guard let user = try? await supabase.getCurrentUser() else { return }
        isLending = true
        defer { isLending = false }
        do {
            try await supabase.lendTime(proposal: proposal, lenderId: user.id)
            print("DEBUG: Lent time successfully")
            await loadProposals()
        } catch {
            print("DEBUG: Lend time error: \(error)")
            self.errorMessage = error.localizedDescription
        }
    }
    

    
    private func checkAndResolveProposal(_ proposal: CircleProposal) async {
        let totalMembers = membersWithProfiles.count
        let totalVotes = proposal.votesFor + proposal.votesAgainst
        
        // Require majority of members to vote, or all members have voted
        guard totalVotes >= (totalMembers / 2) + 1 || totalVotes == totalMembers else {
            return
        }
        
        // Determine outcome
        let approved = proposal.votesFor > proposal.votesAgainst
        
        do {
            if approved {
                // Execute the proposal action
                try await supabase.executeProposal(proposal: proposal)
                _ = try await supabase.resolveProposal(proposalId: proposal.id, status: .approved)
                
                // Refresh circle data if it was a name change
                if proposal.proposalType == .nameChange {
                    await loadData()
                }
            } else {
                _ = try await supabase.resolveProposal(proposalId: proposal.id, status: .rejected)
            }
        } catch {
            print("DEBUG: Resolve proposal error: \(error)")
        }
    }
    
    func requestBailout(duration: String, description: String?) async -> Bool {
        guard let user = try? await supabase.getCurrentUser() else { return false }
        
        // Fetch accurate profile username instead of relying on metadata
        var username = "Someone"
        if let profile = try? await supabase.getProfile(userId: user.id), let name = profile.username {
            username = name
        }
        
        let title = "\(username) is requesting \(duration) more time"
        
        return await createProposal(
            type: .bailout,
            title: title,
            description: description ?? "Yay or Nay?"
        )
    }
    
    func proposeNameChange(newName: String) async -> Bool {
        return await createProposal(
            type: .nameChange,
            title: "Rename Circle",
            description: "Change circle name to \"\(newName)\"",
            metadata: ["new_name": newName]
        )
    }
}
