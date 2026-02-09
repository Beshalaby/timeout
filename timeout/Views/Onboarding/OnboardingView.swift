import SwiftUI
import UIKit
import FamilyControls

struct OnboardingView: View {
    @Binding var showAuth: Bool
    @State private var currentPage = 0
    
    // Data
    @State private var usageHours: Int = 5
    @State private var age: Int = 25
    @State private var selectedFeelings: Set<Feeling> = []
    @State private var selectedTriggers: Set<Trigger> = []
    @State private var selectedGoal: ScreenGoal? = nil
    @State private var targetHours: Int = 2 // New goal
    @State private var commitmentState: Double = 0.0 // 0.0 to 1.0
    @State private var permissionGranted = false
    
    // Haptics
    let haptics = UIImpactFeedbackGenerator(style: .medium)
    let heavyHaptics = UIImpactFeedbackGenerator(style: .heavy)
    let selectionHaptics = UISelectionFeedbackGenerator()
    
    let brandPurple = Color(red: 0.54, green: 0.36, blue: 1.0)
    let totalPages = 16 // Increased to 16
    
    var body: some View {
        ZStack {
            // Background
            Color.black.ignoresSafeArea()
            
            // Starfield effect
            StarfieldView()
            
            VStack(spacing: 0) {
                // Progress bar
                HStack(spacing: 4) {
                    ForEach(0..<totalPages, id: \.self) { i in
                        Capsule()
                            .fill(i <= currentPage ? Color.white : Color.white.opacity(0.1))
                            .frame(height: 3)
                            .animation(.spring(), value: currentPage)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                
                // Skip
                HStack {
                    Spacer()
                    // Allow skipping until commitment screen
                    if currentPage > 0 && currentPage < 11 {
                        Button {
                            withAnimation { currentPage = 11 } // Jump to Commitment
                            haptics.impactOccurred()
                        } label: {
                            Text("Skip")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.white.opacity(0.4))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                        }
                    }
                }
                .frame(height: 44)
                .padding(.horizontal, 24)
                .zIndex(1)
                
                // Content
                TabView(selection: $currentPage) {
                    WelcomeScreen().tag(0)
                    UsageScreen(hours: $usageHours).tag(1)
                    AgeScreen(age: $age).tag(2)
                    RealityCheckScreen(hours: usageHours, age: age, brandPurple: brandPurple).tag(3)
                    FeelingsScreen(selected: $selectedFeelings).tag(4)
                    TriggerScreen(selected: $selectedTriggers).tag(5)
                    ProblemScreen().tag(6)
                    HopeScreen(hours: usageHours, age: age, brandPurple: brandPurple).tag(7)
                    MethodologyScreen(brandPurple: brandPurple).tag(8)
                    GoalScreen(selected: $selectedGoal).tag(9)
                    ScreenTimeGoalScreen(target: $targetHours).tag(10) // NEW
                    CommitmentScreen(progress: $commitmentState, brandPurple: brandPurple, onComplete: advance).tag(11)
                    PrePermissionScreen().tag(12)
                    PermissionScreen(granted: $permissionGranted, onRequest: requestPermission).tag(13)
                    SuccessScreen().tag(14)
                    ReadyScreen(brandPurple: brandPurple).tag(15)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                
                // Bottom
                VStack(spacing: 16) {
                    // Hidden for commitment screen
                    if currentPage != 11 {
                        Button(action: handleNext) {
                            Text(buttonText)
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                                .background(canProceed ? Color.white : Color.white.opacity(0.2))
                                .cornerRadius(32)
                                .scaleEffect(canProceed ? 1.0 : 0.98)
                                .animation(.spring(), value: canProceed)
                        }
                        .disabled(!canProceed)
                        .padding(.horizontal, 24)
                    }
                    
                    if currentPage == 13 {
                        Text("Your privacy is our priority.\nData stays on your device.")
                            .font(.system(size: 12))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(.bottom, 40)
            }
        }
    }
    
    private var buttonText: String {
        switch currentPage {
        case 0: return "Start Journey"
        case 13: return permissionGranted ? "Continue" : "Enable Access"
        case 15: return "Let's Go 🚀"
        default: return "Continue"
        }
    }
    
    private var canProceed: Bool {
        switch currentPage {
        case 4: return !selectedFeelings.isEmpty
        case 5: return !selectedTriggers.isEmpty
        case 9: return selectedGoal != nil
        default: return true
        }
    }
    
    private func handleNext() {
        haptics.impactOccurred()
        
        if currentPage == 13 && !permissionGranted {
            requestPermission()
            return
        }
        
        if currentPage < totalPages - 1 {
            advance()
        } else {
            finishOnboarding()
        }
    }
    
    private func advance() {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
            currentPage += 1
        }
    }
    
    private func requestPermission() {
        Task {
            do {
                try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
                await MainActor.run {
                    permissionGranted = true
                    haptics.impactOccurred()
                    advance()
                }
            } catch {
                print("Auth error: \(error)")
            }
        }
    }
    
    private func finishOnboarding() {
        let defaults = UserDefaults(suiteName: "group.com.monsterstudio.timeout") ?? .standard
        defaults.set(usageHours, forKey: "currentUsageHours")
        defaults.set(age, forKey: "userAge")
        defaults.set(targetHours, forKey: "screenTimeGoal") // Save target
        defaults.set(selectedGoal?.rawValue ?? "", forKey: "screenGoal")
        defaults.set(selectedTriggers.map { $0.rawValue }, forKey: "triggers")
        defaults.set(true, forKey: "onboardingCompleted")
        
        heavyHaptics.impactOccurred()
        withAnimation { showAuth = true }
    }
}

// MARK: - Enums & Views
// (Unchanged Enums: Feeling, ScreenGoal, Trigger, StarfieldView)

enum Feeling: String, CaseIterable, Identifiable {
    case anxious = "Anxious"
    case distracted = "Distracted"
    case drained = "Drained"
    case guilty = "Guilty"
    case numb = "Numb"
    case bored = "Bored"
    
    var id: String { rawValue }
    
    var emoji: String {
        switch self {
        case .anxious: return "😰"
        case .distracted: return "😵‍💫"
        case .drained: return "🔋"
        case .guilty: return "😔"
        case .numb: return "😐"
        case .bored: return "🥱"
        }
    }
}
enum ScreenGoal: String, CaseIterable {
    case presence = "Presence"
    case focus = "Deep Work"
    case sleep = "Better Sleep"
    case mental = "Mental Health"
    
    var icon: String {
        switch self {
        case .presence: return "person.2.fill"
        case .focus: return "bolt.fill"
        case .sleep: return "moon.fill"
        case .mental: return "heart.fill"
        }
    }
}

enum Trigger: String, CaseIterable, Identifiable {
    case morning = "Morning"
    case bed = "Bedtime"
    case work = "During Work"
    case waiting = "Waiting"
    case toilet = "Bathroom"
    case meal = "Meals"
    
    var id: String { rawValue }
}

struct StarfieldView: View {
    var body: some View {
        GeometryReader { proxy in
            ForEach(0..<20) { _ in
                SwiftUI.Circle()
                    .fill(Color.white)
                    .frame(width: CGFloat.random(in: 1...3))
                    .position(
                        x: CGFloat.random(in: 0...proxy.size.width),
                        y: CGFloat.random(in: 0...proxy.size.height)
                    )
                    .opacity(Double.random(in: 0.1...0.5))
            }
        }
    }
}

// MARK: - Screens

struct WelcomeScreen: View {
    @State private var animate = false
    
    var body: some View {
        VStack {
            Spacer()
            ZStack {
                ForEach(0..<3) { i in
                    SwiftUI.Circle()
                        .stroke(Color.purple.opacity(0.3), lineWidth: 1)
                        .scaleEffect(animate ? 2 : 1)
                        .opacity(animate ? 0 : 0.5)
                        .animation(.easeOut(duration: 3).repeatForever(autoreverses: false).delay(Double(i)), value: animate)
                }
                .frame(width: 200, height: 200)
                
                Image("LaunchLogo")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 220, height: 220)
                    .shadow(color: .purple.opacity(0.6), radius: 40)
                    .scaleEffect(animate ? 1.05 : 0.95)
                    .animation(.easeInOut(duration: 2).repeatForever(autoreverses: true), value: animate)
            }
            .onAppear { animate = true }
            
            Spacer()
            Text("Take back your time").font(.system(size: 36, weight: .bold)).foregroundColor(.white)
            Text("Join the movement to break free\nfrom screen addiction.").font(.system(size: 18)).foregroundColor(.gray).multilineTextAlignment(.center).padding(.top, 8)
            Spacer().frame(height: 100)
        }
    }
}

struct UsageScreen: View {
    @Binding var hours: Int
    @State private var animate = false
    let feedback = UISelectionFeedbackGenerator()
    
    var body: some View {
        VStack(spacing: 0) {
            Text("Daily Usage").font(.system(size: 16, weight: .bold)).foregroundColor(.purple).padding(.top, 40)
            Text("How much time on\nyour phone?").font(.system(size: 36, weight: .bold)).foregroundColor(.white).multilineTextAlignment(.center).padding(.top, 8)
            
            Spacer()
            
            ZStack {
                SwiftUI.Circle().stroke(Color.white.opacity(0.1), lineWidth: 20).frame(width: 280, height: 280)
                SwiftUI.Circle().trim(from: 0, to: CGFloat(hours) / 15.0)
                    .stroke(LinearGradient(colors: [.purple, .blue], startPoint: .top, endPoint: .bottom), style: StrokeStyle(lineWidth: 20, lineCap: .round))
                    .frame(width: 280, height: 280).rotationEffect(.degrees(-90)).animation(.spring(), value: hours)
                VStack {
                    Text("\(hours)").font(.system(size: 96, weight: .bold, design: .rounded)).foregroundColor(.white)
                    Text("HOURS").font(.system(size: 16, weight: .bold)).tracking(2).foregroundColor(.gray)
                }
            }
            
            Spacer()
            
            Slider(value: Binding(get: { Double(hours) }, set: { let newInt = Int($0); if newInt != hours { feedback.selectionChanged(); hours = newInt } }), in: 1...15, step: 1)
                .tint(.purple).padding(.horizontal, 32).padding(.bottom, 40)
        }
    }
}

struct AgeScreen: View {
    @Binding var age: Int
    
    var body: some View {
        VStack {
            Text("Demographics").font(.system(size: 16, weight: .bold)).foregroundColor(.purple).padding(.top, 40)
            Text("How young are you?").font(.system(size: 36, weight: .bold)).foregroundColor(.white).multilineTextAlignment(.center).padding(.top, 8)
            
            Spacer()
            
            HStack {
                Picker("Age", selection: $age) {
                    ForEach(13...99, id: \.self) { i in
                        Text("\(i)").foregroundColor(.white).tag(i)
                    }
                }
                .pickerStyle(.wheel)
                .frame(width: 100)
                .clipped()
                
                Text("years old").font(.system(size: 24, weight: .medium)).foregroundColor(.white)
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.1)))
            
            Spacer()
        }
    }
}

struct RealityCheckScreen: View {
    let hours: Int
    let age: Int
    let brandPurple: Color
    @State private var show = false
    
    var yearsLost: Int {
        let remainingLife = max(80 - age, 1) // Prevent negative
        let ratio = Double(hours) / 24.0
        return Int(Double(remainingLife) * ratio)
    }
    
    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            Text("Here's the truth").font(.system(size: 20)).foregroundColor(.gray)
            
            VStack(spacing: 8) {
                Text("\(yearsLost)")
                    .font(.system(size: 120, weight: .bold))
                    .foregroundStyle(LinearGradient(colors: [.orange, .red], startPoint: .top, endPoint: .bottom))
                    .shadow(color: .red.opacity(0.3), radius: 20)
                
                Text("YEARS LOST")
                    .font(.system(size: 24, weight: .bold))
                    .tracking(4)
                    .foregroundColor(.white)
            }
            .scaleEffect(show ? 1 : 0.5).opacity(show ? 1 : 0).animation(.spring(response: 0.6, dampingFraction: 0.6), value: show)
            
            Text("Based on your age (\(age)) and usage,\nthat's how much remaining life\nyou'll spend on your phone.")
                .font(.system(size: 16))
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)
                .opacity(show ? 1 : 0)
                .animation(.easeOut.delay(0.5), value: show)
            
            Spacer()
        }
        .onAppear { show = true }
    }
}

struct FeelingsScreen: View {
    @Binding var selected: Set<Feeling>
    
    var body: some View {
        VStack {
            Text("Emotional Impact").font(.system(size: 16, weight: .bold)).foregroundColor(.purple).padding(.top, 40)
            Text("How does it make\nyou feel?").font(.system(size: 34, weight: .bold)).foregroundColor(.white).multilineTextAlignment(.center)
            
            Spacer()
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                ForEach(Feeling.allCases) { feeling in
                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        withAnimation(.spring(response: 0.3)) {
                            if selected.contains(feeling) { selected.remove(feeling) } else { selected.insert(feeling) }
                        }
                    } label: {
                        VStack(spacing: 8) {
                            Text(feeling.emoji).font(.system(size: 40))
                            Text(feeling.rawValue).font(.system(size: 16, weight: .medium)).foregroundColor(.white)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 24)
                        .background(RoundedRectangle(cornerRadius: 20).fill(selected.contains(feeling) ? Color.purple.opacity(0.3) : Color.white.opacity(0.05)).overlay(RoundedRectangle(cornerRadius: 20).stroke(selected.contains(feeling) ? Color.purple : Color.clear, lineWidth: 2)))
                        .scaleEffect(selected.contains(feeling) ? 1.05 : 1.0)
                    }
                }
            }
            .padding(.horizontal, 24)
            Spacer()
        }
    }
}

struct TriggerScreen: View {
    @Binding var selected: Set<Trigger>
    var body: some View {
        VStack {
            Text("Triggers").font(.system(size: 16, weight: .bold)).foregroundColor(.purple).padding(.top, 40)
            Text("When are you essentially\nunconscious?").font(.system(size: 32, weight: .bold)).foregroundColor(.white).multilineTextAlignment(.center)
            Spacer()
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(Trigger.allCases) { trigger in
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation { if selected.contains(trigger) { selected.remove(trigger) } else { selected.insert(trigger) } }
                    } label: {
                        Text(trigger.rawValue).font(.system(size: 16, weight: .medium)).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 16)
                            .background(RoundedRectangle(cornerRadius: 16).fill(selected.contains(trigger) ? Color.blue.opacity(0.3) : Color.white.opacity(0.05)))
                    }
                }
            }
            .padding(.horizontal, 24)
            Spacer()
        }
    }
}

struct ProblemScreen: View {
    @State private var animate = false
    var body: some View {
        ZStack {
            VStack(spacing: 24) {
                Image(systemName: "hand.raised.slash.fill").font(.system(size: 80)).foregroundColor(.gray).opacity(animate ? 1 : 0.5).scaleEffect(animate ? 1.1 : 0.9).animation(.easeInOut(duration: 2).repeatForever(autoreverses: true), value: animate)
                Text("Willpower is a finite resource.").font(.system(size: 32, weight: .bold)).foregroundColor(.white).multilineTextAlignment(.center)
                Text("Apps are engineered to hook you.\nYou are fighting a supercomputer\nwith your bare hands.").font(.system(size: 18)).foregroundColor(.gray).multilineTextAlignment(.center)
            }
            .padding(32)
        }
        .onAppear { animate = true }
    }
}

struct HopeScreen: View {
    let hours: Int
    let age: Int
    let brandPurple: Color
    @State private var show = false
    
    var yearsSaved: Int {
        let remainingLife = max(80 - age, 1)
        let ratio = Double(hours) / 24.0
        return max(Int(Double(remainingLife) * ratio * 0.3), 1)
    }
    
    var body: some View {
        VStack {
            Spacer()
            Text("The good news").font(.system(size: 20)).foregroundColor(.green)
            Text("You can reclaim").font(.system(size: 32, weight: .bold)).foregroundColor(.white).padding(.top, 4)
            
            Text("\(yearsSaved) YEARS")
                .font(.system(size: 80, weight: .heavy))
                .foregroundStyle(LinearGradient(colors: [.green, .mint], startPoint: .leading, endPoint: .trailing))
                .scaleEffect(show ? 1 : 0.8).opacity(show ? 1 : 0).animation(.spring(), value: show)
            
            Text("of your life.").font(.system(size: 32, weight: .bold)).foregroundColor(.white)
            Spacer()
        }
        .onAppear { show = true }
    }
}

struct MethodologyScreen: View {
    let brandPurple: Color
    @State private var animate = false
    
    var body: some View {
        VStack {
            Spacer()
            
            ZStack {
                // Connecting Lines
                ForEach(0..<3) { i in
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [brandPurple.opacity(0.1), brandPurple.opacity(0.6)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: 140, height: 4)
                        .offset(x: 70)
                        .rotationEffect(.degrees(Double(i) * 120 + (animate ? 360 : 0)))
                        .opacity(animate ? 1 : 0)
                        .animation(.easeOut(duration: 1).delay(0.5 + Double(i) * 0.2), value: animate)
                }
                
                // Central Node (You)
                ZStack {
                    SwiftUI.Circle()
                        .stroke(brandPurple, lineWidth: 3)
                        .frame(width: 80, height: 80)
                        .background(SwiftUI.Circle().fill(Color.black))
                        .shadow(color: brandPurple.opacity(0.8), radius: animate ? 20 : 0)
                    
                    Image(systemName: "person.fill")
                        .font(.system(size: 32))
                        .foregroundColor(.white)
                }
                .scaleEffect(animate ? 1 : 0.5)
                .opacity(animate ? 1 : 0)
                .animation(.spring(response: 0.6, dampingFraction: 0.6), value: animate)
                
                // Orbiting Nodes (Friends)
                ForEach(0..<3) { i in
                    ZStack {
                        SwiftUI.Circle()
                            .fill(Color.white)
                            .frame(width: 50, height: 50)
                            .shadow(color: .white.opacity(0.5), radius: 10)
                        
                        Image(systemName: "eye.fill") // "Watchful Eye"
                            .font(.system(size: 20))
                            .foregroundColor(brandPurple)
                    }
                    .offset(x: 140)
                    .rotationEffect(.degrees(Double(i) * 120 + (animate ? 360 : 0)))
                    .scaleEffect(animate ? 1 : 0)
                    .animation(
                        .spring(response: 0.6, dampingFraction: 0.7).delay(0.2 + Double(i) * 0.2),
                        value: animate
                    )
                }
            }
            .frame(height: 300)
            .onAppear {
                animate = true
            }
            
            Spacer()
            
            VStack(spacing: 16) {
                Text("Social Accountability")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                
                Text("Willpower fails. Friends don't.\nWhen you break a limit,\nyour circle knows instantly.")
                    .font(.system(size: 18))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }
            
            Spacer().frame(height: 80)
        }
    }
}

struct GoalScreen: View {
    @Binding var selected: ScreenGoal?
    var body: some View {
        VStack {
            Text("Goal").font(.system(size: 16, weight: .bold)).foregroundColor(.purple).padding(.top, 40)
            Text("What's your focus?").font(.system(size: 32, weight: .bold)).foregroundColor(.white)
            Spacer()
            VStack(spacing: 16) {
                ForEach(ScreenGoal.allCases, id: \.self) { goal in
                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        withAnimation { selected = goal }
                    } label: {
                        HStack {
                            Image(systemName: goal.icon).font(.system(size: 24)).frame(width: 40)
                            Text(goal.rawValue).font(.system(size: 18, weight: .bold))
                            Spacer()
                            if selected == goal { Image(systemName: "checkmark.circle.fill") }
                        }
                        .foregroundColor(.white).padding()
                        .background(RoundedRectangle(cornerRadius: 16).fill(selected == goal ? Color.purple.opacity(0.4) : Color.white.opacity(0.1)))
                    }
                }
            }
            .padding(24)
            Spacer()
        }
    }
}

struct ScreenTimeGoalScreen: View {
    @Binding var target: Int
    @State private var animate = false
    let feedback = UISelectionFeedbackGenerator()
    
    var body: some View {
        VStack(spacing: 0) {
            Text("Target").font(.system(size: 16, weight: .bold)).foregroundColor(.green).padding(.top, 40)
            Text("What is your daily\nscreen time goal?").font(.system(size: 36, weight: .bold)).foregroundColor(.white).multilineTextAlignment(.center).padding(.top, 8)
            
            Spacer()
            
            ZStack {
                SwiftUI.Circle().stroke(Color.white.opacity(0.1), lineWidth: 20).frame(width: 280, height: 280)
                SwiftUI.Circle().trim(from: 0, to: CGFloat(target) / 12.0) // Goal usually lower
                    .stroke(LinearGradient(colors: [.green, .mint], startPoint: .top, endPoint: .bottom), style: StrokeStyle(lineWidth: 20, lineCap: .round))
                    .frame(width: 280, height: 280).rotationEffect(.degrees(-90)).animation(.spring(), value: target)
                VStack {
                    Text("\(target)").font(.system(size: 96, weight: .bold, design: .rounded)).foregroundColor(.white)
                    Text("HOURS").font(.system(size: 16, weight: .bold)).tracking(2).foregroundColor(.gray)
                }
            }
            
            Spacer()
            
            Slider(value: Binding(get: { Double(target) }, set: { let newInt = Int($0); if newInt != target { feedback.selectionChanged(); target = newInt } }), in: 1...8, step: 1)
                .tint(.green).padding(.horizontal, 32).padding(.bottom, 40)
        }
    }
}

struct CommitmentScreen: View {
    @Binding var progress: Double
    let brandPurple: Color
    var onComplete: () -> Void
    
    @State private var isPressing = false
    @State private var shakeOffset: CGFloat = 0
    @State private var timer: Timer?
    
    // Generators for "rumble" effect
    private let soft = UIImpactFeedbackGenerator(style: .soft)
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    
    var body: some View {
        VStack {
            Spacer()
            
            Text("Make the Pledge").font(.system(size: 32, weight: .bold)).foregroundColor(.white)
            Text(isPressing ? "Keep holding..." : "Hold button to commit").font(.system(size: 16)).foregroundColor(isPressing ? .green : .gray).padding(.top, 4).animation(.easeInOut, value: isPressing)
            
            Spacer()
            
            ZStack {
                // Background Track
                SwiftUI.Circle()
                    .stroke(Color.white.opacity(0.1), lineWidth: 4)
                    .background(SwiftUI.Circle().fill(Color.white.opacity(0.001))) // Ensure tappable area
                    .frame(width: 180, height: 180)
                    .scaleEffect(isPressing ? 0.95 : 1.0)
                
                // Vertical Fill Animation
                SwiftUI.Circle()
                    .fill(LinearGradient(colors: [brandPurple, .blue], startPoint: .bottom, endPoint: .top))
                    .frame(width: 180, height: 180)
                    .mask(
                        GeometryReader { proxy in
                            Rectangle()
                                .frame(height: proxy.size.height * progress)
                                .frame(maxHeight: .infinity, alignment: .bottom)
                        }
                    )
                    .shadow(color: brandPurple.opacity(0.5), radius: isPressing ? 20 : 0)
                
                // Fingerprint Icon
                Image(systemName: "fingerprint")
                    .font(.system(size: 70))
                    .foregroundColor(progress >= 1.0 ? .white : (isPressing ? .white : .gray))
                    .symbolEffect(.pulse, isActive: isPressing)
            }
            .offset(x: shakeOffset)
            .scaleEffect(isPressing ? 0.95 : 1.0)
            .animation(.spring(response: 0.4, dampingFraction: 0.6), value: isPressing)
            .contentShape(SwiftUI.Circle()) // Tappable area
            .highPriorityGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !isPressing && progress < 1.0 {
                            startPress()
                        }
                    }
                    .onEnded { _ in
                        endPress()
                    }
            )
            
            Spacer()
        }
        .onChange(of: progress) { newValue in
            // Rumble effect
            if isPressing && newValue < 1.0 {
                let intensity = CGFloat(newValue * 2)
                shakeOffset = CGFloat.random(in: -intensity...intensity)
            } else { shakeOffset = 0 }
        }
    }
    
    // ... Methods
    private func startPress() {
        isPressing = true
        soft.prepare(); rigid.prepare(); heavy.prepare()
        timer = Timer.scheduledTimer(withTimeInterval: 0.02, repeats: true) { _ in
            guard isPressing else { return }
            if progress < 1.0 {
                progress += 0.008
                if progress > 0.8 { heavy.impactOccurred(intensity: 1.0) } else if progress > 0.5 { rigid.impactOccurred(intensity: 0.8) } else if progress.truncatingRemainder(dividingBy: 0.04) < 0.01 { soft.impactOccurred(intensity: 0.6) }
                if progress >= 1.0 { completePledge() }
            }
        }
    }
    
    private func endPress() {
        if progress < 1.0 { isPressing = false; timer?.invalidate(); timer = nil; withAnimation(.easeOut(duration: 0.2)) { progress = 0 } }
    }
    
    private func completePledge() {
        progress = 1.0; isPressing = false; timer?.invalidate(); timer = nil
        let notification = UINotificationFeedbackGenerator(); notification.notificationOccurred(.success)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { onComplete() }
    }
}

struct PrePermissionScreen: View {
    var body: some View {
        VStack {
            Spacer()
            Image(systemName: "lock.shield.fill").font(.system(size: 80)).foregroundColor(.blue).padding(.bottom, 20)
            Text("Privacy First").font(.system(size: 32, weight: .bold)).foregroundColor(.white)
            Text("We need Screen Time access to\nhelp you. Your data never leaves\nyour device.").font(.system(size: 18)).foregroundColor(.gray).multilineTextAlignment(.center)
            Spacer()
        }
    }
}

struct PermissionScreen: View {
    @Binding var granted: Bool
    let onRequest: () -> Void
    var body: some View {
        VStack {
            Spacer()
            Text("Enable Access").font(.system(size: 32, weight: .bold)).foregroundColor(.white)
            Spacer()
            VStack(spacing: 16) {
                RoundedRectangle(cornerRadius: 16).fill(Color(white: 0.15)).frame(height: 120).overlay(VStack(spacing: 8) {
                    Text("Timeout Access Request").font(.headline).foregroundColor(.white)
                    Text("App needs permission to block distractions").font(.caption).foregroundColor(.gray)
                    HStack { Text("Don't Allow").foregroundColor(.blue); Spacer(); Text("Allow").foregroundColor(.blue).fontWeight(.bold) }.padding(.top, 8)
                }.padding()).padding(.horizontal, 40).overlay(Image(systemName: "hand.tap.fill").font(.system(size: 40)).foregroundColor(.white).offset(x: 60, y: 40).shadow(radius: 10))
            }
            Spacer()
            if granted { Text("✅ Connected").font(.title2).foregroundColor(.green) }
            Spacer()
        }
    }
}

struct SuccessScreen: View {
    var body: some View {
        VStack {
            Spacer()
            Image(systemName: "checkmark.seal.fill").font(.system(size: 100)).foregroundStyle(LinearGradient(colors: [.green, .mint], startPoint: .top, endPoint: .bottom))
            Text("You're In").font(.system(size: 40, weight: .bold)).foregroundColor(.white).padding(.top, 20)
            Spacer()
        }
    }
}

struct ReadyScreen: View {
    let brandPurple: Color
    @State private var animate = false
    var body: some View {
        ZStack {
            ForEach(0..<20) { i in
                SwiftUI.Circle().fill(Color.purple).frame(width: 10).offset(x: CGFloat.random(in: -150...150), y: animate ? 400 : -400).animation(.linear(duration: Double.random(in: 2...4)).repeatForever(autoreverses: false), value: animate)
            }
            VStack {
                Spacer()
                Image("LaunchLogo").resizable().aspectRatio(contentMode: .fit).frame(width: 120, height: 120)
                Text("Timeout").font(.system(size: 40, weight: .bold)).foregroundColor(.white)
                Text("Create your circle\nand start now.").font(.system(size: 20)).foregroundColor(.gray).multilineTextAlignment(.center).padding(.top, 8)
                Spacer()
            }
        }
        .onAppear { animate = true }
    }
}
