import SwiftUI

struct ProposalCardView: View {
    let proposal: CircleProposal
    @ObservedObject var viewModel: GroupViewModel
    let currentUserId: UUID?
    
    // UI Constants
    private let rejectColor = Color(red: 1.0, green: 0.27, blue: 0.27) // Softer, Vibrant Red
    private let approveColor = Color(red: 0.0, green: 0.82, blue: 0.46) // Vibrant Mint/Green
    
    // Computed properties
    private var approverIds: [String] {
        proposal.metadata?["approvers"]?.components(separatedBy: ",") ?? []
    }
    
    private var rejectorIds: [String] {
        proposal.metadata?["rejectors"]?.components(separatedBy: ",") ?? []
    }
    
    private var hasVoted: Bool {
        guard let userId = currentUserId else { return false }
        return proposal.hasVoted(userId: userId)
    }
    
    private var myVoteIsApprove: Bool {
        guard let uId = currentUserId?.uuidString else { return false }
        return approverIds.contains(uId)
    }
    
    private var myVoteIsReject: Bool {
        guard let uId = currentUserId?.uuidString else { return false }
        return rejectorIds.contains(uId)
    }
    
    private var isMyProposal: Bool {
        proposal.userId == currentUserId
    }
    
    private var totalVotes: Int {
         proposal.votesFor + proposal.votesAgainst
    }
    
    var body: some View {
        VStack(spacing: 16) {
            
            // --- TOP HEADER ---
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top) {
                    // Title
                    Text(proposal.title)
                        .font(.system(.body, design: .rounded)) // Reduced from title3
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineLimit(2)
                    
                    Spacer()
                    
                    // Status Pill
                    if proposal.status == .approved {
                        Text("PASSED")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(0.5)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.2))
                            .foregroundColor(.green)
                            .clipShape(Capsule())
                    } else if proposal.status == .rejected {
                        Text("REJECTED")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(0.5)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.red.opacity(0.2))
                            .foregroundColor(.red)
                            .clipShape(Capsule())
                    } else if isMyProposal {
                        Text("yours")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundColor(.white.opacity(0.5))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.white.opacity(0.1))
                            .clipShape(Capsule())
                    }
                }
                
                // Meta
                if let user = proposal.user {
                    HStack(spacing: 4) {
                        Text("Requested by")
                        Text(user.username ?? "Unknown")
                            .foregroundColor(.white.opacity(0.9))
                    }
                    .font(.caption2)
                    .foregroundColor(.gray)
                }
                
                // Description (if present)
                if let desc = proposal.description, !desc.isEmpty {
                    Text(desc)
                        .font(.caption)
                        .foregroundColor(.gray)
                        .padding(.top, 2)
                        .lineLimit(2)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16) // Reduced top padding
            
            // --- ACTIONS AREA ---
            VStack(spacing: 0) {
                // Divider line that also acts as the "Track"
                Rectangle()
                    .fill(Color.white.opacity(0.08))
                    .frame(height: 1)
                
                if proposal.status == .pending {
                    if proposal.proposalType == .bailout {
                        // --- BAILOUT / BORROW ACTION ---
                        if isMyProposal {
                             Text("Waiting for a lender...")
                                .font(.caption)
                                .foregroundColor(.gray)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                        } else {
                            Button {
                                let generator = UIImpactFeedbackGenerator(style: .medium)
                                generator.impactOccurred()
                                Task {
                                    await viewModel.lendTime(proposal: proposal)
                                }
                            } label: {
                                VStack(spacing: 2) {
                                    if viewModel.isLending {
                                        ProgressView()
                                            .tint(.white)
                                    } else {
                                        HStack {
                                            Image(systemName: "heart.fill") // Heart icon for donation
                                            if let amount = proposal.metadata?["amount"] {
                                                Text("Donate \(amount)m")
                                            } else {
                                                Text("Donate Time")
                                            }
                                        }
                                        .font(.system(size: 15, weight: .bold))

                                        if let amount = proposal.metadata?["amount"] {
                                            Text("-\(amount)m from your limit")
                                                .font(.caption2)
                                                .foregroundColor(.white.opacity(0.8))
                                        }
                                    }
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 50) // Slightly taller for two lines
                                .background(
                                    LinearGradient(colors: [.purple, .blue], startPoint: .topLeading, endPoint: .bottomTrailing)
                                        .opacity(viewModel.isLending ? 0.5 : 1.0)
                                )
                                .cornerRadius(12)
                                .shadow(color: .purple.opacity(0.3), radius: 8, x: 0, y: 4)
                            }
                            .disabled(viewModel.isLending)
                            .padding(16)
                        }
                    } else {
                        // --- STANDARD VOTING ACTION ---
                        HStack(spacing: 0) {
                            
                            // --- LEFT: REJECT ---
                            VStack {
                                Spacer()
                                
                                // Button
                                Button {
                                    toggleVote(approve: false)
                                } label: {
                                    ZStack {
                                        if myVoteIsReject {
                                            Capsule()
                                                .fill(rejectColor)
                                                .shadow(color: rejectColor.opacity(0.4), radius: 8, x: 0, y: 4)
                                        } else {
                                            Capsule()
                                                .fill(Color.white.opacity(0.05))
                                        }
                                        
                                        HStack(spacing: 6) {
                                            Image(systemName: "xmark")
                                                .font(.system(size: 14, weight: .bold)) // Smaller icon
                                            Text("No")
                                                .font(.system(size: 15, weight: .semibold, design: .rounded)) // Smaller text
                                        }
                                        .foregroundColor(myVoteIsReject ? .white : .gray)
                                    }
                                    .frame(height: 40) // Reduced height from 50
                                    .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.scale)
                                
                                Spacer().frame(height: 8) // Reduced spacer
                                
                                // Pile
                                avatarPile(userIds: rejectorIds, color: rejectColor, alignment: .center)
                                
                                Spacer()
                            }
                            .padding(12) // Reduced padding
                            .frame(maxWidth: .infinity)
                            
                            // Vertical Divider
                            Rectangle()
                                .fill(Color.white.opacity(0.08))
                                .frame(width: 1)
                            
                            // --- RIGHT: APPROVE ---
                            VStack {
                                 Spacer()
                                
                                // Button
                                Button {
                                    toggleVote(approve: true)
                                } label: {
                                    ZStack {
                                        if myVoteIsApprove {
                                            Capsule()
                                                .fill(approveColor)
                                                .shadow(color: approveColor.opacity(0.4), radius: 8, x: 0, y: 4)
                                        } else {
                                            Capsule()
                                                .fill(Color.white.opacity(0.05))
                                        }
                                        
                                        HStack(spacing: 6) {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 14, weight: .bold)) // Smaller icon
                                            Text("Yes")
                                                .font(.system(size: 15, weight: .semibold, design: .rounded)) // Smaller text
                                        }
                                        .foregroundColor(myVoteIsApprove ? .white : .gray)
                                    }
                                    .frame(height: 40) // Reduced height from 50
                                    .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.scale)
                                
                                Spacer().frame(height: 8) // Reduced spacer
                                
                                // Pile
                                avatarPile(userIds: approverIds, color: approveColor, alignment: .center)
                                
                                Spacer()
                            }
                            .padding(12) // Reduced padding
                            .frame(maxWidth: .infinity)
                        }
                        .frame(height: 90)
                    }
                } else {
                    // RESOLVED STATE
                    HStack {
                        Spacer()
                        if proposal.status == .approved {
                            VStack(spacing: 4) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 24))
                                    .foregroundColor(.white)
                                
                            if proposal.proposalType == .bailout, let amount = proposal.metadata?["amount"] {
                                Text("Granted \(amount)m")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(.white)
                                
                                if let user = proposal.user {
                                    Text("to \(user.username ?? "user")")
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.8))
                                }
                            } else {
                                Text(proposal.title.replacingOccurrences(of: "is requesting", with: "was granted"))
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                                    .multilineTextAlignment(.center)
                                    .lineLimit(2)
                                    .padding(.horizontal, 16)
                            }
                            }
                        } else {
                            VStack(spacing: 4) {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 24))
                                    .foregroundColor(.white)
                                
                                Text("REQUEST DENIED")
                                    .font(.system(size: 14, weight: .bold)) // Smaller text
                                    .foregroundColor(.white)
                                    .tracking(1)
                            }
                        }
                        Spacer()
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 90)
                    .background(
                        proposal.status == .approved
                        ? LinearGradient(colors: [approveColor.opacity(0.8), approveColor], startPoint: .top, endPoint: .bottom)
                        : LinearGradient(colors: [rejectColor.opacity(0.8), rejectColor], startPoint: .top, endPoint: .bottom)
                    )
                }
            }
            .background(Color.black.opacity(0.2))
        }
        .background(.ultraThinMaterial)
        .cornerRadius(24)
        .padding(.horizontal, 4) // Slight inset from list edges if needed
        .shadow(color: .black.opacity(0.2), radius: 20, x: 0, y: 10)
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
    
    // MARK: - Helpers
    
    @ViewBuilder
    private func avatarPile(userIds: [String], color: Color, alignment: Alignment) -> some View {
        let maxAvatars = 3
        let size: CGFloat = 28
        let overlap: CGFloat = 10
        
        HStack(spacing: -overlap) {
            ForEach(Array(userIds.prefix(maxAvatars).enumerated()), id: \.offset) { index, userId in
                 profileAvatar(userId: userId, color: color, size: size)
                    .zIndex(Double(maxAvatars - index))
            }
            
            if userIds.count > maxAvatars {
                ZStack {
                    SwiftUI.Circle()
                        .fill(Color(white: 0.15))
                        .overlay(SwiftUI.Circle().stroke(Color.black.opacity(0.5), lineWidth: 2))
                    
                    Text("+\(userIds.count - maxAvatars)")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.white)
                }
                .frame(width: size, height: size)
                .zIndex(0)
            }
        }
        .frame(height: size)
    }
    
    @ViewBuilder
    private func profileAvatar(userId: String, color: Color, size: CGFloat) -> some View {
        Group {
            if let member = viewModel.membersWithProfiles.first(where: { $0.profile.id.uuidString == userId }) {
                ZStack {
                    // Background
                    SwiftUI.Circle()
                        .fill(Color(white: 0.2))
                    
                    // Initials
                    Text(String(member.profile.username?.prefix(1).uppercased() ?? "?"))
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white)
                }
            } else {
                 SwiftUI.Circle()
                    .fill(Color(white: 0.2))
            }
        }
        .frame(width: size, height: size)
        .overlay(
            SwiftUI.Circle()
                .stroke(Color.black.opacity(0.2), lineWidth: 2) // Darker borders for material look
        )
    }
    
    private func toggleVote(approve: Bool) {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        
        Task {
            if (approve && myVoteIsApprove) || (!approve && myVoteIsReject) {
                await viewModel.removeVote(proposal: proposal)
            } else {
                if hasVoted {
                    await viewModel.removeVote(proposal: proposal)
                }
                await viewModel.voteOnProposal(proposal, approve: approve)
            }
        }
    }
    
    private var iconName: String {
        switch proposal.proposalType {
        case .bailout: return "clock.badge.exclamationmark.fill"
        case .nameChange: return "pencil.circle.fill"
        case .kickMember: return "person.badge.minus.fill"
        case .other: return "questionmark.circle.fill"
        }
    }
    
    private var iconColors: [Color] {
        switch proposal.proposalType {
        case .bailout: return [.orange, .red]
        case .nameChange: return [.purple, .blue]
        case .kickMember: return [.red, .black]
        case .other: return [.blue, .cyan]
        }
    }
}


