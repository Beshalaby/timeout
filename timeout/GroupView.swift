import SwiftUI
import Supabase

struct GroupView: View {
    @EnvironmentObject var viewModel: GroupViewModel
    @EnvironmentObject var authVM: AuthViewModel
    
    // States for Join/Create UI
    @State private var joinCode = ""
    @State private var circleName = ""
    @State private var showJoinSheet = false
    @State private var showCreateSheet = false
    @State private var showSettingsSheet = false
    @State private var showInviteSheet = false
    @State private var animateGlow = false
    @State private var showDurationSheet = false
    @State private var selectedHours = 0
    @State private var selectedMinutes = 15 // Default to 15m
    
    var body: some View {
        ZStack {
            // Background (Matches HomeView theme)
            LinearGradient(
                gradient: Gradient(stops: [
                    .init(color: Color(red: 0.22, green: 0.12, blue: 0.35), location: 0.0),
                    .init(color: Color.black, location: 0.9)
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            if viewModel.circle == nil {
                // MARK: - No Circle UI
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 40) {
                        Spacer().frame(height: 60)
                        
                        // Hero Section
                        VStack(spacing: 24) {
                            // Animated Circle Icon
                            ZStack {
                                // Glow effect
                                SwiftUI.Circle()
                                    .fill(
                                        RadialGradient(
                                            colors: [Color.purple.opacity(0.6), Color.clear],
                                            center: .center,
                                            startRadius: 20,
                                            endRadius: 100
                                        )
                                    )
                                    .frame(width: 200, height: 200)
                                    .scaleEffect(animateGlow ? 1.2 : 0.9)
                                    .opacity(animateGlow ? 0.5 : 0.8)
                                
                                // Inner glow
                                SwiftUI.Circle()
                                    .fill(
                                        RadialGradient(
                                            colors: [Color.blue.opacity(0.5), Color.clear],
                                            center: .center,
                                            startRadius: 10,
                                            endRadius: 60
                                        )
                                    )
                                    .frame(width: 120, height: 120)
                                
                                // Icon
                                Image(systemName: "circle.hexagongrid.fill")
                                    .font(.system(size: 70))
                                    .foregroundStyle(
                                        LinearGradient(
                                            colors: [.white, Color(red: 0.7, green: 0.5, blue: 1.0)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .shadow(color: .purple.opacity(0.5), radius: 20)
                            }
                            .onAppear {
                                withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                                    animateGlow = true
                                }
                            }
                            
                            VStack(spacing: 12) {
                                Text("Your Circle Awaits")
                                    .font(.system(size: 34, weight: .bold))
                                    .foregroundColor(.white)
                                
                                Text("Join friends or start your own accountability circle")
                                    .font(.body)
                                    .foregroundColor(.gray)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 32)
                            }
                        }
                        
                        // Option Cards
                        VStack(spacing: 16) {
                            // Join Circle Card
                            Button {
                                showJoinSheet = true
                            } label: {
                                HStack(spacing: 16) {
                                    ZStack {
                                        SwiftUI.Circle()
                                            .fill(LinearGradient(colors: [.blue, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing))
                                            .frame(width: 56, height: 56)
                                        
                                        Image(systemName: "person.badge.plus")
                                            .font(.system(size: 24))
                                            .foregroundColor(.white)
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Join a Circle")
                                            .font(.system(size: 18, weight: .semibold))
                                            .foregroundColor(.white)
                                        
                                        Text("Enter an invite code from a friend")
                                            .font(.subheadline)
                                            .foregroundColor(.gray)
                                    }
                                    
                                    Spacer()
                                    
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(.gray)
                                }
                                .padding(20)
                                .background(
                                    RoundedRectangle(cornerRadius: 20)
                                        .fill(Color.white.opacity(0.05))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 20)
                                                .stroke(
                                                    LinearGradient(
                                                        colors: [.blue.opacity(0.5), .purple.opacity(0.2)],
                                                        startPoint: .topLeading,
                                                        endPoint: .bottomTrailing
                                                    ),
                                                    lineWidth: 1
                                                )
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                            
                            // Divider with "or"
                            HStack {
                                Rectangle()
                                    .fill(Color.white.opacity(0.1))
                                    .frame(height: 1)
                                
                                Text("or")
                                    .font(.subheadline)
                                    .foregroundColor(.gray)
                                    .padding(.horizontal, 16)
                                
                                Rectangle()
                                    .fill(Color.white.opacity(0.1))
                                    .frame(height: 1)
                            }
                            .padding(.vertical, 8)
                            
                            // Create Circle Card
                            Button {
                                showCreateSheet = true
                            } label: {
                                HStack(spacing: 16) {
                                    ZStack {
                                        SwiftUI.Circle()
                                            .fill(LinearGradient(colors: [.purple, .pink], startPoint: .topLeading, endPoint: .bottomTrailing))
                                            .frame(width: 56, height: 56)
                                        
                                        Image(systemName: "plus.circle.fill")
                                            .font(.system(size: 24))
                                            .foregroundColor(.white)
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("I Want to Create My Own")
                                            .font(.system(size: 18, weight: .semibold))
                                            .foregroundColor(.white)
                                        
                                        Text("Start a new circle and invite friends")
                                            .font(.subheadline)
                                            .foregroundColor(.gray)
                                    }
                                    
                                    Spacer()
                                    
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(.gray)
                                }
                                .padding(20)
                                .background(
                                    RoundedRectangle(cornerRadius: 20)
                                        .fill(Color.white.opacity(0.05))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 20)
                                                .stroke(
                                                    LinearGradient(
                                                        colors: [.purple.opacity(0.5), .pink.opacity(0.2)],
                                                        startPoint: .topLeading,
                                                        endPoint: .bottomTrailing
                                                    ),
                                                    lineWidth: 1
                                                )
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 24)
                        
                        // Bottom info
                        VStack(spacing: 8) {
                            Image(systemName: "lock.shield")
                                .font(.system(size: 20))
                                .foregroundColor(.gray.opacity(0.6))
                            
                            Text("Circles are private. Only members can see activity.")
                                .font(.caption)
                                .foregroundColor(.gray.opacity(0.6))
                                .multilineTextAlignment(.center)
                        }
                        .padding(.top, 20)
                        
                        Spacer()
                    }
                    .padding(.bottom, 20)
                }
                .sheet(isPresented: $showJoinSheet) {
                    JoinCircleSheet(joinCode: $joinCode, viewModel: viewModel)
                        .presentationDetents([.medium])
                        .presentationDragIndicator(.visible)
                }
                .sheet(isPresented: $showCreateSheet) {
                    CreateCircleSheet(circleName: $circleName, viewModel: viewModel)
                        .presentationDetents([.medium])
                        .presentationDragIndicator(.visible)
                }
            } else {
                // MARK: - Chat UI (Existing)
                VStack(spacing: 0) {
                    // Header
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(viewModel.circle?.name ?? "Circle")
                                .font(.system(size: 32, weight: .bold))
                                .foregroundColor(.white)
                            Text("Circle Chat")
                                .font(.subheadline)
                                .foregroundColor(.gray)
                        }
                        
                        Spacer()
                        
                        HStack(spacing: 16) {
                            HStack(spacing: 4) {
                                Text("\(viewModel.circle?.currentStreak ?? 0)")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                                Image(systemName: "flame.fill")
                                    .font(.caption)
                                    .foregroundColor(.orange)
                            }
                            
                            Button {
                                showSettingsSheet = true
                            } label: {
                                Image(systemName: "gearshape.fill")
                                    .font(.system(size: 20))
                                    .foregroundColor(.gray)
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 10)
                    .padding(.bottom, 12)
                    
                    // Member Avatars & Share Link Row
                    HStack(alignment: .top, spacing: 20) {
                        // Link/Share Icon Circle
                        Button {
                            showInviteSheet = true
                        } label: {
                            VStack(spacing: 4) {
                                ZStack {
                                    SwiftUI.Circle()
                                        .fill(Color.white.opacity(0.1))
                                        .frame(width: 44, height: 44)
                                    
                                    Image(systemName: "link")
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundColor(.gray)
                                }
                                .overlay(
                                    SwiftUI.Circle()
                                        .stroke(style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                                        .foregroundColor(.gray.opacity(0.5))
                                        .frame(width: 52, height: 52)
                                )
                                
                                Text("Invite")
                                    .font(.system(size: 11))
                                    .foregroundColor(.gray)
                            }
                        }
                        
                        // Member Avatars with Labels
                        HStack(spacing: 16) {
                            ForEach(Array(viewModel.membersWithProfiles.prefix(4).enumerated()), id: \.element.member.id) { index, item in
                                let isMe = item.member.userId == authVM.user?.id
                                
                                VStack(spacing: 4) {
                                    ZStack {
                                        // Usage ring track
                                        SwiftUI.Circle()
                                            .stroke(Color.white.opacity(0.1), lineWidth: 2.5)
                                            .frame(width: 52, height: 52)

                                        // Usage ring progress (healthScore 0–100, 100 = full limit remaining)
                                        let score = item.member.healthScore ?? 100
                                        SwiftUI.Circle()
                                            .trim(from: 0, to: CGFloat(score) / 100)
                                            .stroke(
                                                healthRingColor(score: score),
                                                style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                                            )
                                            .frame(width: 52, height: 52)
                                            .rotationEffect(.degrees(-90))

                                        if isMe {
                                            SwiftUI.Circle()
                                                .fill(Color(red: 0.2, green: 0.2, blue: 0.25))
                                                .frame(width: 44, height: 44)
                                        } else {
                                            SwiftUI.Circle()
                                                .fill(
                                                    LinearGradient(
                                                        colors: [
                                                            Color(hue: Double(index) * 0.2, saturation: 0.5, brightness: 0.7),
                                                            Color(hue: Double(index) * 0.2 + 0.1, saturation: 0.4, brightness: 0.5)
                                                        ],
                                                        startPoint: .topLeading,
                                                        endPoint: .bottomTrailing
                                                    )
                                                )
                                                .frame(width: 44, height: 44)
                                        }

                                        if isMe {
                                            Text("Me")
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundColor(.white)
                                        } else {
                                            Text(String(item.profile.username?.prefix(1).uppercased() ?? "?"))
                                                .font(.system(size: 16, weight: .bold))
                                                .foregroundColor(.white)
                                        }
                                    }
                                    
                                    Text(isMe ? "You" : (item.profile.username ?? "User"))
                                        .font(.system(size: 11))
                                        .foregroundColor(.gray)
                                        .lineLimit(1)
                                }
                            }
                            
                            // Show "+N" if more than 4 members
                            if viewModel.membersWithProfiles.count > 4 {
                                VStack(spacing: 4) {
                                    ZStack {
                                        SwiftUI.Circle()
                                            .fill(Color.white.opacity(0.1))
                                            .frame(width: 44, height: 44)
                                        
                                        Text("+\(viewModel.membersWithProfiles.count - 4)")
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundColor(.white)
                                    }
                                    
                                    Text("more")
                                        .font(.system(size: 11))
                                        .foregroundColor(.gray)
                                }
                            }
                        }
                        
                        Spacer()
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 16)
                    
                    // Pending Proposals Banner
                    // Pending Proposals Banner REMOVED - moved to ScrollView
                    
                    Spacer()
                    
                    // Messages
                    if viewModel.messages.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "bubble.left.and.bubble.right")
                                .font(.system(size: 48))
                                .foregroundColor(Color.white.opacity(0.2))
                            Text("No messages yet")
                                .font(.headline)
                                .foregroundColor(Color.white.opacity(0.7))
                            Text("Start the conversation!")
                                .font(.subheadline)
                                .foregroundColor(.gray)
                        }
                        .padding(.bottom, 20)
                    } else {
                        ScrollViewReader { proxy in
                            ScrollView(showsIndicators: false) {
                                LazyVStack(spacing: 12) {
                                    ForEach(viewModel.chatItems) { item in
                                        switch item {
                                        case .message(let message):
                                            MessageRow(message: message, isMe: message.userId == authVM.user?.id)
                                                .id(message.id)
                                        case .proposal(let proposal):
                                            ProposalCardView(proposal: proposal, viewModel: viewModel, currentUserId: authVM.user?.id)
                                                .id(proposal.id)
                                                .padding(.horizontal, 4)
                                                .padding(.bottom, 8)
                                        }
                                    }
                                }
                                .padding(.horizontal)
                                .padding(.bottom, 80)
                            }
                            .onChange(of: viewModel.messages.count) { _ in scrollToBottom(proxy: proxy) }
                            .onChange(of: viewModel.activeProposals.count) { _ in scrollToBottom(proxy: proxy) }
                        }
                    }
                    
                    Spacer()
                    
                    // Input Bar
                    HStack(spacing: 10) {
                        // Proposal menu button
                        Menu {
                            Button {
                                showDurationSheet = true
                            } label: {
                                Label {
                                    Text("Request More Time")
                                        .font(.body)
                                } icon: {
                                    Image(systemName: "clock.badge.exclamationmark")
                                        .foregroundColor(.orange)
                                }
                            }
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 20, weight: .medium))
                                .foregroundColor(.white)
                                .frame(width: 44, height: 44)
                                .background(Color.white.opacity(0.1))
                                .clipShape(SwiftUI.Circle())
                        }
                        
                        TextField("Write something...", text: $viewModel.newMessage)
                            .padding(16)
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(24)
                            .foregroundColor(.white)
                            .accentColor(Color(red: 0.6, green: 0.4, blue: 0.9))
                        
                        Button(action: {
                            Task {
                                await viewModel.sendMessage()
                            }
                        }) {
                            Image(systemName: "arrow.up")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(!viewModel.newMessage.isEmpty ? .black : .white)
                                .frame(width: 44, height: 44)
                                .background(!viewModel.newMessage.isEmpty ? Color.white : Color.white.opacity(0.1))
                                .clipShape(SwiftUI.Circle())
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 10)
                }
            }
        }
        .onTapGesture {
            hideKeyboard()
        }
        .onAppear {
            Task {
                await viewModel.loadData()
                await viewModel.loadProposals()
            }
        }
        .alert(item: Binding<AlertError?>(
            get: { viewModel.errorMessage.map { AlertError(message: $0) } },
            set: { _ in viewModel.errorMessage = nil }
        )) { error in
            Alert(title: Text("Error"), message: Text(error.message), dismissButton: .default(Text("OK")))
        }
        .sheet(isPresented: $showSettingsSheet) {
            CircleSettingsSheet(viewModel: viewModel)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }

        .sheet(isPresented: $showInviteSheet) {
            InviteCodeSheet(joinCode: viewModel.circle?.joinCode ?? "")
                .presentationDetents([.height(320)])
                .presentationDragIndicator(.visible)
        }

        .sheet(isPresented: $showDurationSheet) {
            DurationPickerSheet(hours: $selectedHours, minutes: $selectedMinutes) { durationString, plea in
                Task {
                    _ = await viewModel.requestBailout(duration: durationString, description: plea)
                }
            }
            .presentationDetents([.height(450)]) // Increased height for input
            .presentationDragIndicator(.visible)
        }
    }
    private func healthRingColor(score: Int) -> Color {
        switch score {
        case 67...100: return .green
        case 34...66:  return .orange
        default:       return .red
        }
    }

    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    private func scrollToBottom(proxy: ScrollViewProxy) {
        withAnimation {
            if let lastItem = viewModel.chatItems.last {
                proxy.scrollTo(lastItem.id, anchor: .bottom)
            }
        }
    }
}

struct InviteCodeSheet: View {
    let joinCode: String
    @Environment(\.dismiss) var dismiss
    @State private var copied = false

    var body: some View {
        ZStack {
            Color(red: 0.1, green: 0.06, blue: 0.16).ignoresSafeArea()

            VStack(spacing: 28) {
                // Header
                VStack(spacing: 8) {
                    ZStack {
                        SwiftUI.Circle()
                            .fill(Color.purple.opacity(0.2))
                            .frame(width: 64, height: 64)
                        Image(systemName: "link")
                            .font(.system(size: 26, weight: .medium))
                            .foregroundColor(.purple)
                    }
                    Text("Invite to Circle")
                        .font(.title3).fontWeight(.bold)
                        .foregroundColor(.white)
                    Text("Share this code with a friend")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                }
                .padding(.top, 8)

                // Code display
                Text(joinCode)
                    .font(.system(size: 36, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                    .tracking(8)
                    .padding(.vertical, 20)
                    .padding(.horizontal, 32)
                    .background(Color.white.opacity(0.07))
                    .cornerRadius(16)

                // Copy button
                Button {
                    UIPasteboard.general.string = joinCode
                    withAnimation { copied = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        withAnimation { copied = false }
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: copied ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 16, weight: .semibold))
                        Text(copied ? "Copied!" : "Copy Code")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .foregroundColor(copied ? .green : .black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(copied ? Color.green.opacity(0.2) : Color.white)
                    .cornerRadius(14)
                }
                .padding(.horizontal, 24)
            }
            .padding(.horizontal, 24)
        }
    }
}

struct MessageRow: View {
    let message: Message
    let isMe: Bool
    
    var body: some View {
        HStack {
            if isMe { Spacer() }
            
            VStack(alignment: isMe ? .trailing : .leading) {
                if !isMe {
                    Text(message.user?.username ?? "User")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                
                Text(message.content)
                    .padding()
                    .background(isMe ? Color.blue : Color.white.opacity(0.1))
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
            
            if !isMe { Spacer() }
        }
    }
}

struct AlertError: Identifiable {
    let id = UUID()
    let message: String
}

// MARK: - Proposal Card



// MARK: - Rename Circle Sheet

struct NewProposalSheet: View {
    @ObservedObject var viewModel: GroupViewModel
    @Environment(\.dismiss) var dismiss
    @State private var newName: String = ""
    @State private var isSubmitting = false
    @State private var showSuccess = false
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()
                
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 12) {
                        ZStack {
                            SwiftUI.Circle()
                                .fill(Color.purple.opacity(0.2))
                                .frame(width: 70, height: 70)
                            
                            Image(systemName: "pencil")
                                .font(.system(size: 28))
                                .foregroundColor(.purple)
                        }
                        
                        Text("Rename Circle")
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                        
                        Text("Your circle will vote on this change")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                    }
                    .padding(.top, 24)
                    
                    // Name Input
                    VStack(alignment: .leading, spacing: 8) {
                        Text("NEW NAME")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.gray)
                            .tracking(1)
                        
                        TextField("Enter new circle name", text: $newName)
                            .padding()
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(12)
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 24)
                    
                    // Submit Button
                    Button {
                        isSubmitting = true
                        Task {
                            let success = await viewModel.proposeNameChange(newName: newName)
                            isSubmitting = false
                            if success {
                                showSuccess = true
                            }
                        }
                    } label: {
                        HStack {
                            if isSubmitting {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text("Submit Proposal")
                            }
                        }
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.purple.opacity(canSubmit ? 1 : 0.5))
                        .cornerRadius(14)
                    }
                    .disabled(!canSubmit || isSubmitting)
                    .padding(.horizontal, 24)
                    
                    Spacer()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.gray)
                }
            }
        }
        .preferredColorScheme(.dark)
        .alert("Proposal Submitted!", isPresented: $showSuccess) {
            Button("OK") {
                dismiss()
            }
        } message: {
            Text("Your circle members can now vote on the name change.")
        }
    }
    
    private var canSubmit: Bool {
        !newName.isEmpty && newName != viewModel.circle?.name
    }
}

// MARK: - Join Circle Sheet

struct JoinCircleSheet: View {
    @Binding var joinCode: String
    @ObservedObject var viewModel: GroupViewModel
    @Environment(\.dismiss) var dismiss
    @State private var isLoading = false
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()
                
                VStack(spacing: 24) {
                    // Icon
                    ZStack {
                        SwiftUI.Circle()
                            .fill(LinearGradient(colors: [.blue.opacity(0.3), .cyan.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 80, height: 80)
                        
                        Image(systemName: "person.badge.plus")
                            .font(.system(size: 36))
                            .foregroundColor(.blue)
                    }
                    .padding(.top, 20)
                    
                    Text("Join a Circle")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("Ask a friend for their 6-character invite code")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                    
                    // Code Input
                    VStack(alignment: .leading, spacing: 8) {
                        Text("INVITE CODE")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.gray)
                            .padding(.leading, 8)
                        
                        TextField("ABC123", text: $joinCode)
                            .font(.system(size: 24, weight: .semibold, design: .monospaced))
                            .multilineTextAlignment(.center)
                            .padding()
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(16)
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.1)))
                            .foregroundColor(.white)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                    }
                    .padding(.horizontal)
                    
                    // Join Button
                    Button {
                        isLoading = true
                        Task {
                            await viewModel.joinCircle(code: joinCode)
                            if viewModel.circle != nil {
                                dismiss()
                            }
                            isLoading = false
                        }
                    } label: {
                        HStack {
                            if isLoading {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text("Join Circle")
                                Image(systemName: "arrow.right")
                            }
                        }
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            LinearGradient(colors: [.blue, .cyan], startPoint: .leading, endPoint: .trailing)
                                .opacity(joinCode.count >= 6 ? 1 : 0.5)
                        )
                        .cornerRadius(16)
                        .shadow(color: .blue.opacity(0.4), radius: 8, x: 0, y: 4)
                    }
                    .disabled(joinCode.count < 6 || isLoading)
                    .padding(.horizontal)
                    
                    Spacer()
                }
                .padding()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.gray)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Create Circle Sheet

struct CreateCircleSheet: View {
    @Binding var circleName: String
    @ObservedObject var viewModel: GroupViewModel
    @Environment(\.dismiss) var dismiss
    @State private var isLoading = false
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()
                
                VStack(spacing: 24) {
                    // Icon
                    ZStack {
                        SwiftUI.Circle()
                            .fill(LinearGradient(colors: [.purple.opacity(0.3), .pink.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 80, height: 80)
                        
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 36))
                            .foregroundColor(.purple)
                    }
                    .padding(.top, 20)
                    
                    Text("Create Your Circle")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("Give your circle a name that represents your squad")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                    
                    // Name Input
                    VStack(alignment: .leading, spacing: 8) {
                        Text("CIRCLE NAME")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.gray)
                            .padding(.leading, 8)
                        
                        TextField("The Accountability Crew", text: $circleName)
                            .padding()
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(16)
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.1)))
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal)
                    
                    // Create Button
                    Button {
                        isLoading = true
                        Task {
                            await viewModel.createCircle(name: circleName)
                            if viewModel.circle != nil {
                                dismiss()
                            }
                            isLoading = false
                        }
                    } label: {
                        HStack {
                            if isLoading {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text("Create Circle")
                                Image(systemName: "sparkles")
                            }
                        }
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            LinearGradient(colors: [.purple, .pink], startPoint: .leading, endPoint: .trailing)
                                .opacity(circleName.isEmpty ? 0.5 : 1)
                        )
                        .cornerRadius(16)
                        .shadow(color: .purple.opacity(0.4), radius: 8, x: 0, y: 4)
                    }
                    .disabled(circleName.isEmpty || isLoading)
                    .padding(.horizontal)
                    
                    // Info
                    HStack(spacing: 8) {
                        Image(systemName: "info.circle")
                            .foregroundColor(.gray.opacity(0.6))
                        Text("You'll get an invite code to share with friends")
                            .font(.caption)
                            .foregroundColor(.gray.opacity(0.6))
                    }
                    
                    Spacer()
                }
                .padding()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.gray)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Circle Settings Sheet

struct CircleSettingsSheet: View {
    @ObservedObject var viewModel: GroupViewModel
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) var dismiss
    @State private var editedName: String = ""
    @State private var isEditingName = false
    @State private var isSaving = false
    @State private var showLeaveConfirmation = false
    @State private var showDeleteConfirmation = false
    @State private var copiedCode = false
    @State private var proposalSubmitted = false
    
    private var isAdmin: Bool {
        viewModel.currentUserRole == .admin
    }
    
    private var canEdit: Bool {
        // Allow edit if admin OR if user is the circle creator
        isAdmin || (viewModel.circle?.createdBy != nil && viewModel.circle?.createdBy == authVM.user?.id)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        // Circle Name Section
                        VStack(alignment: .leading, spacing: 12) {
                            Text("CIRCLE NAME")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.gray)
                                .tracking(1)
                            
                            if isEditingName {
                                VStack(spacing: 12) {
                                    TextField("New circle name", text: $editedName)
                                        .padding()
                                        .background(Color.white.opacity(0.05))
                                        .cornerRadius(12)
                                        .foregroundColor(.white)
                                        .disabled(isSaving)
                                    
                                    HStack(spacing: 12) {
                                        Button {
                                            isEditingName = false
                                        } label: {
                                            Text("Cancel")
                                                .fontWeight(.medium)
                                                .foregroundColor(.gray)
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 12)
                                                .background(Color.white.opacity(0.05))
                                                .cornerRadius(10)
                                        }
                                        .disabled(isSaving)
                                        
                                        Button {
                                            print("DEBUG: Propose button tapped with name: \(editedName)")
                                            isSaving = true
                                            Task {
                                                print("DEBUG: Calling proposeNameChange...")
                                                let success = await viewModel.proposeNameChange(newName: editedName)
                                                print("DEBUG: proposeNameChange returned: \(success)")
                                                isSaving = false
                                                if success {
                                                    isEditingName = false
                                                    proposalSubmitted = true
                                                }
                                            }
                                        } label: {
                                            HStack {
                                                if isSaving {
                                                    ProgressView()
                                                        .tint(.white)
                                                } else {
                                                    Image(systemName: "hand.raised.fill")
                                                    Text("Propose")
                                                }
                                            }
                                            .fontWeight(.semibold)
                                            .foregroundColor(.white)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 12)
                                            .background(Color.purple)
                                            .cornerRadius(10)
                                        }
                                        .disabled(isSaving || editedName.isEmpty || editedName == viewModel.circle?.name)
                                    }
                                    
                                    Text("Your circle members will vote on this change")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                }
                            } else {
                                HStack {
                                    Text(viewModel.circle?.name ?? "Circle")
                                        .font(.system(size: 20, weight: .semibold))
                                        .foregroundColor(.white)
                                    
                                    Spacer()
                                    
                                    if canEdit {
                                        Button {
                                            editedName = viewModel.circle?.name ?? ""
                                            isEditingName = true
                                        } label: {
                                            Image(systemName: "pencil")
                                                .font(.system(size: 16))
                                                .foregroundColor(.purple)
                                        }
                                    }
                                }
                                .padding()
                                .background(Color.white.opacity(0.05))
                                .cornerRadius(12)
                            }
                        }
                        
                        // Invite Code Section
                        VStack(alignment: .leading, spacing: 12) {
                            Text("INVITE CODE")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.gray)
                                .tracking(1)
                            
                            HStack {
                                Text(viewModel.circle?.joinCode ?? "------")
                                    .font(.system(size: 24, weight: .bold, design: .monospaced))
                                    .foregroundColor(.white)
                                    .tracking(4)
                                
                                Spacer()
                                
                                Button {
                                    if let code = viewModel.circle?.joinCode {
                                        UIPasteboard.general.string = code
                                        copiedCode = true
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                            copiedCode = false
                                        }
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: copiedCode ? "checkmark" : "doc.on.doc")
                                        Text(copiedCode ? "Copied" : "Copy")
                                    }
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(copiedCode ? .green : .purple)
                                }
                            }
                            .padding()
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(12)
                            
                            Text("Share this code with friends to invite them")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        
                        // Members Section
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("MEMBERS")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.gray)
                                    .tracking(1)
                                
                                Spacer()
                                
                                Text("\(viewModel.membersWithProfiles.count)")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.gray)
                            }
                            
                            VStack(spacing: 0) {
                                ForEach(Array(viewModel.membersWithProfiles.enumerated()), id: \.element.member.id) { index, item in
                                    HStack(spacing: 12) {
                                        ZStack {
                                            SwiftUI.Circle()
                                                .fill(
                                                    LinearGradient(
                                                        colors: [.purple.opacity(0.6), .blue.opacity(0.6)],
                                                        startPoint: .topLeading,
                                                        endPoint: .bottomTrailing
                                                    )
                                                )
                                                .frame(width: 40, height: 40)
                                            
                                            Text(String(item.profile.username?.prefix(1).uppercased() ?? "?"))
                                                .font(.system(size: 16, weight: .bold))
                                                .foregroundColor(.white)
                                        }
                                        
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(item.profile.username ?? "Unknown")
                                                .font(.system(size: 16, weight: .medium))
                                                .foregroundColor(.white)
                                            
                                            Text(item.member.role == .admin ? "Admin" : "Member")
                                                .font(.caption)
                                                .foregroundColor(.gray)
                                        }
                                        
                                        Spacer()
                                        
                                        if item.member.role == .admin {
                                            Text("ADMIN")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundColor(.purple)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 4)
                                                .background(Color.purple.opacity(0.2))
                                                .cornerRadius(4)
                                        }
                                    }
                                    .padding(.vertical, 12)
                                    
                                    if index < viewModel.membersWithProfiles.count - 1 {
                                        Divider()
                                            .background(Color.white.opacity(0.1))
                                    }
                                }
                            }
                            .padding(.horizontal, 16)
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(12)
                        }
                        
                        Spacer().frame(height: 20)
                        
                        // Danger Zone
                        VStack(spacing: 12) {
                            Button {
                                showLeaveConfirmation = true
                            } label: {
                                HStack {
                                    Image(systemName: "rectangle.portrait.and.arrow.right")
                                    Text("Leave Circle")
                                }
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.red)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.red.opacity(0.1))
                                .cornerRadius(12)
                            }
                            
                            if isAdmin {
                                Button {
                                    showDeleteConfirmation = true
                                } label: {
                                    HStack {
                                        Image(systemName: "trash")
                                        Text("Delete Circle")
                                    }
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundColor(.red)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.red.opacity(0.1))
                                    .cornerRadius(12)
                                }
                            }
                        }
                    }
                    .padding(24)
                }
            }
            .navigationTitle("Circle Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(.purple)
                }
            }
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            Task {
                await viewModel.loadMembersWithProfiles()
            }
        }
        .alert("Leave Circle?", isPresented: $showLeaveConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Leave", role: .destructive) {
                Task {
                    await viewModel.leaveCircle()
                    dismiss()
                }
            }
        } message: {
            Text("You will no longer be able to see this circle's chat or members.")
        }
        .alert("Delete Circle?", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                Task {
                    await viewModel.deleteCircle()
                    dismiss()
                }
            }
        } message: {
            Text("This will permanently delete the circle for all members. This action cannot be undone.")
        }

        .alert("Proposal Submitted", isPresented: $proposalSubmitted) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Your proposal has been submitted. Circle members can now vote on it.")
        }
    }
}

// MARK: - Duration Picker Sheet
struct DurationPickerSheet: View {
    @Binding var hours: Int
    @Binding var minutes: Int
    var onRequest: (String, String?) -> Void
    @Environment(\.dismiss) var dismiss
    
    @State private var pleaText: String = ""
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 24) {
                // Header
                Text("Request More Time")
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.top, 24)
                
                // Wheel Pickers
                HStack(spacing: 0) {
                    // Hours
                    Picker("Hours", selection: $hours) {
                        ForEach(0..<24) { h in
                            Text("\(h) h").tag(h)
                                .foregroundColor(.white)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(width: 100)
                    .clipped()
                    
                    // Minutes
                    Picker("Minutes", selection: $minutes) {
                        ForEach(0..<60) { m in
                            Text("\(m) m").tag(m)
                                .foregroundColor(.white)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(width: 100)
                    .clipped()
                }
                .frame(height: 120) // Limit height
                .background(Color.white.opacity(0.05))
                .cornerRadius(16)
                
                // Plea Input
                VStack(alignment: .leading, spacing: 8) {
                    Text("PLEA YOUR CASE (OPTIONAL)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.gray)
                        .padding(.leading, 8)
                    
                    TextField("Why do you need more time?", text: $pleaText)
                        .padding()
                        .background(Color.white.opacity(0.05))
                        .cornerRadius(16)
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 24)
                
                Spacer()
                
                // Request Button
                Button {
                    let durationString = formatDuration()
                    let plea = pleaText.isEmpty ? nil : pleaText
                    onRequest(durationString, plea)
                    dismiss()
                } label: {
                    Text("Request \(formatDuration())")
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(14)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .preferredColorScheme(.dark)
    }
    
    private func formatDuration() -> String {
        if hours > 0 && minutes > 0 {
            return "\(hours)h \(minutes)m"
        } else if hours > 0 {
            return "\(hours)h"
        } else {
            return "\(minutes)m"
        }
    }
}
