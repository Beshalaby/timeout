import SwiftUI
import FamilyControls
import Auth
import UIKit

struct GoalsView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @StateObject private var viewModel = ScreenTimeViewModel()
    
    // UI State
    @State private var isPickerPresented = false
    @State private var isAddBlockSheetPresented = false
    @State private var isTimeEditorPresented = false
    @State private var selectedGoalType: GoalType? = nil
    @State private var authorizationStatus: AuthorizationStatus = .notDetermined
    
    // Haptics
    private let haptic = UIImpactFeedbackGenerator(style: .medium)
    
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                gradient: Gradient(stops: [
                    .init(color: Color(red: 0.22, green: 0.12, blue: 0.35), location: 0.0),
                    .init(color: Color.black, location: 0.9)
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 32) {
                    // Permission Banner (if not authorized)
                    if authorizationStatus != .approved {
                        permissionBanner
                            .padding(.horizontal, 24)
                            .padding(.top, 8)
                    }
                    
                    // 1. Header
                    headerSection
                        .padding(.horizontal, 24)
                        .padding(.top, authorizationStatus != .approved ? 8 : 20)
                    
                    // 2. Global Limit (The Hero)
                    globalLimitSection
                        .padding(.horizontal, 24)
                    
                    // 3. Included Apps/Categories
                    includedAppsSection
                        .padding(.horizontal, 24)
                    
                    // 4. Quick Actions (Anti-Doom, etc)
                    quickActionsGrid
                        .padding(.horizontal, 24)
                    

                    
                    Spacer(minLength: 120)
                }
            }
        }
        // App Picker Sheet
        .familyActivityPicker(
            isPresented: $isPickerPresented,
            selection: $viewModel.activitySelection
        )
        .onChange(of: viewModel.activitySelection) {
            // Auto-enable/disable limit based on selection
            let hasSelection = !viewModel.activitySelection.applicationTokens.isEmpty ||
                              !viewModel.activitySelection.categoryTokens.isEmpty
            viewModel.isLimitEnabled = hasSelection
            viewModel.saveSelection()
        }
        .fullScreenCover(isPresented: $isAddBlockSheetPresented) {
            AddBlockSheet(viewModel: viewModel, preset: selectedGoalType)
        }
        .sheet(isPresented: $isTimeEditorPresented) {
            TimeLimitEditor(minutes: $viewModel.dailyLimitMinutes)
                .presentationDetents([.medium])
        }
        .onAppear {
            haptic.prepare()
            checkAuthorizationStatus()
        }
    }
    
    // MARK: - Permission Banner
    private var permissionBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.shield.fill")
                .font(.system(size: 24))
                .foregroundColor(.orange)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Screen Time Access Required")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                Text("Enable permissions to track and limit app usage")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.7))
            }
            
            Spacer()
            
            Button {
                requestAuthorization()
            } label: {
                Text("Enable")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.black)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.orange)
                    .cornerRadius(16)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.orange.opacity(0.15))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.orange.opacity(0.3), lineWidth: 1)
                )
        )
    }
    
    private func checkAuthorizationStatus() {
        authorizationStatus = AuthorizationCenter.shared.authorizationStatus
    }
    
    private func requestAuthorization() {
        Task {
            do {
                try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
                await MainActor.run {
                    checkAuthorizationStatus()
                }
            } catch {
                print("Authorization failed: \(error)")
                // If authorization fails, open settings as fallback
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    await MainActor.run {
                        UIApplication.shared.open(url)
                    }
                }
            }
        }
    }
    
    // MARK: - 1. Header
    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text("DASHBOARD")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                    .tracking(2)
                
                Text("Blocks")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundColor(.white)
            }
            Spacer()
        }
    }
    
    // MARK: - 2. Total Time Section
    private var globalLimitSection: some View {
        VStack(spacing: 0) {
            // Main Card
            VStack(spacing: 12) {
                // Circular Progress or Icon
                ZStack {
                    SwiftUI.Circle()
                        .stroke(Color.white.opacity(0.1), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .frame(width: 120, height: 120)
                    
                    SwiftUI.Circle()
                        .trim(from: 0, to: 0.75)
                        .stroke(
                            LinearGradient(
                                colors: [Color(red: 0.6, green: 0.4, blue: 0.9), Color(red: 0.4, green: 0.6, blue: 0.9)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .frame(width: 120, height: 120)
                        .rotationEffect(.degrees(-90))
                    
                    VStack(spacing: 4) {
                        Text(formatTimeShort(viewModel.dailyLimitMinutes))
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("TOTAL TIME")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white.opacity(0.6))
                            .tracking(1)
                    }
                }
                .padding(.top, 16)
                
                // Status - Selected Apps Count
                let appCount = viewModel.activitySelection.applicationTokens.count
                let categoryCount = viewModel.activitySelection.categoryTokens.count
                let totalCount = appCount + categoryCount
                
                if totalCount > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.system(size: 12))
                        Text("\(totalCount) app\(totalCount == 1 ? "" : "s")/categor\(categoryCount == 1 ? "y" : "ies") monitored")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white.opacity(0.6))
                    }
                } else {
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.orange)
                            .font(.system(size: 12))
                        Text("Select apps to monitor")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.orange)
                    }
                }
                
                // Button Row
                HStack(spacing: 12) {
                    // Apps Selection Button
                    Button {
                        haptic.impactOccurred()
                        isPickerPresented = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "apps.iphone")
                            Text("Apps")
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(
                            Capsule()
                                .fill(totalCount == 0 ? Color.orange.opacity(0.3) : Color.white.opacity(0.1))
                                .overlay(
                                    Capsule().stroke(totalCount == 0 ? Color.orange.opacity(0.5) : Color.white.opacity(0.1), lineWidth: 1)
                                )
                        )
                    }
                    
                    // Adjust Time Button
                    Button {
                        haptic.impactOccurred()
                        isTimeEditorPresented = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "slider.horizontal.3")
                            Text("Limit")
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(
                            Capsule()
                                .fill(Color.white.opacity(0.1))
                                .overlay(
                                    Capsule().stroke(Color.white.opacity(0.1), lineWidth: 1)
                                )
                        )
                    }
                }
                .padding(.bottom, 16)
            }
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(Color(red: 0.15, green: 0.12, blue: 0.22).opacity(0.5))
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 32, style: .continuous)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
            )
        }
    }
    
    // MARK: - 3. Included Apps Section
    private var includedAppsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("ACTIVE BLOCKS")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.gray)
                .tracking(1)

            if !viewModel.blocks.isEmpty {
                VStack(spacing: 10) {
                    ForEach(viewModel.blocks) { block in
                        BlockRowView(block: block) {
                            withAnimation {
                                viewModel.deleteBlock(block)
                            }
                        }
                    }
                }
            }

            Button {
                selectedGoalType = nil
                isAddBlockSheetPresented = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                    Text("New Block")
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundColor(.white.opacity(0.6))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(style: StrokeStyle(lineWidth: 1.5, dash: [6]))
                        .foregroundColor(Color.white.opacity(0.15))
                        .background(Color.white.opacity(0.02).cornerRadius(16))
                )
            }
        }
    }
    
    // MARK: - 4. Quick Actions (Replacing with Presets in Add Sheet, but keeping grid if desired or removing)
    // For now, I will KEEP the original Quick Actions as "Quick Modes" but the user wants "Add Block" functionality.
    // I will keep the original code for Quick Actions below this newly inserted section for context if I were editing, but here I am creating the sheet.
    
    var quickActionsGrid: some View {
         VStack(alignment: .leading, spacing: 16) {
            Text("QUICK BLOCKS")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.gray)
                .tracking(1)
            
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ], spacing: 12) {
                // Categories
                GoalCard(type: .social) {
                    selectedGoalType = .social
                    isAddBlockSheetPresented = true
                }
                
                GoalCard(type: .games) {
                    selectedGoalType = .games
                    isAddBlockSheetPresented = true
                }
                
                GoalCard(type: .shopping) {
                    selectedGoalType = .shopping
                    isAddBlockSheetPresented = true
                }
                
                GoalCard(type: .entertainment) {
                    selectedGoalType = .entertainment
                    isAddBlockSheetPresented = true
                }
                
                GoalCard(type: .news) {
                    selectedGoalType = .news
                    isAddBlockSheetPresented = true
                }
                
                GoalCard(type: .dating) {
                    selectedGoalType = .dating
                    isAddBlockSheetPresented = true
                }
            }
        }
    }


    
    // MARK: - Helpers
    private var selectionSummary: String {
        let appCount = viewModel.activitySelection.applicationTokens.count
        let categoryCount = viewModel.activitySelection.categoryTokens.count
        
        if appCount == 0 && categoryCount == 0 {
            return "Tap to choose apps"
        }
        
        var parts: [String] = []
        if categoryCount > 0 {
            parts.append("\(categoryCount) categor\(categoryCount == 1 ? "y" : "ies")")
        }
        if appCount > 0 {
            parts.append("\(appCount) app\(appCount == 1 ? "" : "s")")
        }
        return parts.joined(separator: ", ")
    }
    
    private func formatTimeShort(_ minutes: Double) -> String {
        let hours = Int(minutes) / 60
        let mins = Int(minutes) % 60
        if hours > 0 && mins > 0 { return "\(hours)h \(mins)m" }
        if hours > 0 { return "\(hours)h" }
        return "\(mins)m"
    }
}

// MARK: - New Block Sheet
// MARK: - New Block Sheet
// MARK: - New Block Sheet
struct AddBlockSheet: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var viewModel: ScreenTimeViewModel
    var preset: GoalType? = nil
    
    // Config State
    @State private var name: String = ""
    @State private var selection = FamilyActivitySelection()
    @State private var limitMinutes: Double = 60
    @State private var isPickerPresented = false
    
    // Scheduling State
    @State private var isScheduled: Bool = false
    @State private var startTime: Date = Calendar.current.date(from: DateComponents(hour: 9, minute: 0)) ?? Date()
    @State private var endTime: Date = Calendar.current.date(from: DateComponents(hour: 17, minute: 0)) ?? Date()
    @State private var selectedDays: Set<Int> = [2,3,4,5,6] // Default Mon-Fri
    

    
    // Animation State
    @State private var appear = false
    
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                gradient: Gradient(stops: [
                    .init(color: Color(red: 0.22, green: 0.12, blue: 0.35), location: 0.0),
                    .init(color: Color.black, location: 0.9)
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("New Block")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.gray)
                    }
                }
                .padding(24)
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 32) {
                        
                        // 1. Name Input
                        VStack(alignment: .leading, spacing: 16) {
                            Text("NAME")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.gray)
                                .tracking(1)
                            
                            HStack {
                                Image(systemName: "pencil")
                                    .foregroundColor(.gray)
                                TextField("Ex: Study Mode", text: $name)
                                    .foregroundColor(.white)
                                    .submitLabel(.done)
                            }

                            .padding(16)
                            .background(
                                RoundedRectangle(cornerRadius: 24)
                                    .fill(Color.white.opacity(0.1))
                                    .background(.ultraThinMaterial)
                                    .clipShape(RoundedRectangle(cornerRadius: 24))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 24)
                                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                                    )
                            )
                        }
                        .padding(.horizontal, 24)
                        
                        // 3. Selection
                        VStack(alignment: .leading, spacing: 16) {
                            Text("BLOCKED APPS")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.gray)
                                .tracking(1)
                            
                            Button {
                                isPickerPresented = true
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Select Apps & Categories")
                                            .font(.system(size: 16, weight: .semibold))
                                            .foregroundColor(.white)
                                        
                                        let count = selection.applicationTokens.count + selection.categoryTokens.count
                                        Text(count == 0 ? "None selected" : "\(count) selected")
                                            .font(.system(size: 14))
                                            .foregroundColor(count == 0 ? .gray : .green)
                                    }
                                    
                                    Spacer()
                                    
                                    Image(systemName: "chevron.right")
                                        .foregroundColor(.gray)
                                }
                                .padding(16)
                                .background(
                                    RoundedRectangle(cornerRadius: 24)
                                        .fill(Color.white.opacity(0.1))
                                        .background(.ultraThinMaterial)
                                        .clipShape(RoundedRectangle(cornerRadius: 24))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 24)
                                                .stroke(Color.white.opacity(0.1), lineWidth: 1)
                                        )
                                )
                            }
                        }
                        .padding(.horizontal, 24)
                        
                        // 4. Time Limit & Schedule
                        VStack(alignment: .leading, spacing: 16) {
                            // Toggle Scheduling
                            HStack {
                                Text("SCHEDULE")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.gray)
                                    .tracking(1)
                                
                                Spacer()
                                
                                Toggle("Scheduled", isOn: $isScheduled)
                                    .labelsHidden()
                                    .tint(blockColor)
                            }
                            
                            if isScheduled {
                                // Time Pickers
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text("Starts")
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                        DatePicker("", selection: $startTime, displayedComponents: .hourAndMinute)
                                            .labelsHidden()
                                            .colorInvert()
                                            .colorMultiply(.white)
                                            .padding(6)
                                            .background(Color.white.opacity(0.1))
                                            .cornerRadius(8)
                                    }
                                    
                                    Spacer()
                                    Image(systemName: "arrow.right")
                                        .foregroundColor(.gray)
                                    Spacer()
                                    
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text("Ends")
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                        DatePicker("", selection: $endTime, displayedComponents: .hourAndMinute)
                                            .labelsHidden()
                                            .colorInvert()
                                            .colorMultiply(.white)
                                            .padding(6)
                                            .background(Color.white.opacity(0.1))
                                            .cornerRadius(8)
                                    }
                                }
                                .padding(16)
                                .background(
                                    RoundedRectangle(cornerRadius: 24)
                                        .fill(Color.white.opacity(0.1))
                                        .background(.ultraThinMaterial)
                                        .clipShape(RoundedRectangle(cornerRadius: 24))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 24)
                                                .stroke(Color.white.opacity(0.1), lineWidth: 1)
                                        )
                                )
                                
                                // Day Selector
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("REPEAT ON")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                    
                                    HStack {
                                        ForEach(1...7, id: \.self) { day in
                                            DayButton(day: day, isSelected: selectedDays.contains(day)) {
                                                if selectedDays.contains(day) {
                                                    selectedDays.remove(day)
                                                } else {
                                                    selectedDays.insert(day)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                            
                            // Daily Limit Inline
                            VStack(alignment: .leading, spacing: 16) {
                                HStack {
                                    Text(isScheduled ? "ALLOWED TIME" : "DAILY LIMIT")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(.gray)
                                        .tracking(1)
                                    Spacer()
                                    Text(formatTime(limitMinutes))
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .foregroundColor(.white)
                                }
                                
                                RulerPicker(value: $limitMinutes, range: 0...480, step: 5)
                                    .frame(height: 80)
                                
                                if isScheduled && limitMinutes == 0 {
                                    Text("Apps will be strictly blocked during this time.")
                                        .font(.caption)
                                        .foregroundColor(.orange)
                                }
                            }
                            .padding(.top, 8)
                        }
                        .padding(.horizontal, 24)
                        
                        // Spacer for button
                        Spacer().frame(height: 80)
                    }
                    .padding(.bottom, 40)
                }
                
                // Footer Button
                Button {
                    addBlock()
                } label: {
                    Text("Create Block")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 20)
                                .fill(
                                    LinearGradient(
                                        colors: [blockColor, blockColor.opacity(0.8)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                        )
                }
                .disabled(name.isEmpty || (selection.applicationTokens.isEmpty && selection.categoryTokens.isEmpty))
                .opacity(name.isEmpty || (selection.applicationTokens.isEmpty && selection.categoryTokens.isEmpty) ? 0.5 : 1)
                .padding(24)
            }
        }
        .familyActivityPicker(isPresented: $isPickerPresented, selection: $selection)
        .onAppear {
            if let preset = preset {
                name = preset.title
                
                // Smart Auto-Fill
                if let mappedPreset = mapToPreset(preset),
                   let savedSelection = viewModel.loadSelection(for: mappedPreset) {
                    self.selection = savedSelection
                } else {
                    // Frictionless: If no selection saved, open picker automatically
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        isPickerPresented = true
                    }
                }
            } else {
                // Formatting for generic block
                name = ""
                selection = FamilyActivitySelection()
            }
        }
    }
    
    func mapToPreset(_ type: GoalType) -> BlockItem.BlockPreset? {
        switch type {
        case .social: return .social
        case .games: return .games
        case .shopping: return .shopping
        case .entertainment: return .entertainment
        case .news: return .news
        case .dating: return .dating
        case .overnight: return .overnight
        case .custom: return .custom
        }
    }
    
    var blockColor: Color {
        if let preset = preset { return preset.color }
        return .orange // Default color for now, or could let user pick
    }
    

    
    func addBlock() {
        
        // Ensure name is set (fallback)
        let blockName = name.isEmpty ? (preset?.title ?? "Block") : name
        
        // Ensure at least one day is selected if scheduled
        var finalDays = selectedDays
        if isScheduled && selectedDays.isEmpty {
            finalDays = [1,2,3,4,5,6,7] // Fallback to all days if none selected
        }
        
        let newBlock = BlockItem(
            name: blockName,
            icon: preset?.icon ?? "slider.horizontal.3", // Default icon
            colorHex: preset?.color.toHex() ?? "#FFA500", // Default Orange
            selection: selection,
            limitMinutes: limitMinutes,
            isEnabled: true,
            presetType: .custom,
            isScheduled: isScheduled,
            startTime: startTime,
            endTime: endTime,
            selectedDays: finalDays
        )
        
        // SMART SAVE: Persist selection for this preset type
        if let preset = preset, let mappedPreset = mapToPreset(preset) {
            viewModel.saveSelection(for: mappedPreset, selection: selection)
        }
        
        viewModel.addBlock(newBlock)
        dismiss()
    }
    
    func formatTime(_ minutes: Double) -> String {
        let h = Int(minutes) / 60
        let m = Int(minutes) % 60
        if h > 0 && m > 0 { return "\(h)h \(m)m" }
        if h > 0 { return "\(h)h" }
        return "\(m)m"
    }
}

// Helper: Day Button
struct DayButton: View {
    let day: Int
    let isSelected: Bool
    let action: () -> Void
    
    var label: String {
        switch day {
        case 1: return "S"
        case 2: return "M"
        case 3: return "T"
        case 4: return "W"
        case 5: return "T"
        case 6: return "F"
        case 7: return "S"
        default: return ""
        }
    }
    
    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(isSelected ? .black : .gray)
                .frame(width: 32, height: 32)
                .background(isSelected ? Color.white : Color.white.opacity(0.1))
                .clipShape(SwiftUI.Circle())
        }
    }
}



struct BlockSquareView: View {
    let block: BlockItem
    let onDelete: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                ZStack {
                    SwiftUI.Circle()
                        .fill(Color(hex: block.colorHex).opacity(0.2))
                        .frame(width: 36, height: 36)
                    
                    Image(systemName: block.icon)
                        .font(.system(size: 16))
                        .foregroundColor(Color(hex: block.colorHex))
                }
                
                Spacer()
                
                Menu {
                    if block.isActive {
                        Text("Block is Active")
                        Text("Cannot delete while restricted")
                    } else {
                        Button(role: .destructive, action: onDelete) {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                } label: {
                    Image(systemName: block.isActive ? "lock.fill" : "ellipsis")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(block.isActive ? .white.opacity(0.6) : .white.opacity(0.3))
                        .padding(8)
                        .background(Color.white.opacity(0.001)) // Hit target
                }
            }
            .padding(.bottom, 24)
            
            Text(block.name)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
                .lineLimit(1)
                .padding(.bottom, 4)
            
            if block.isScheduled {
                HStack(spacing: 4) {
                    Image(systemName: "clock.fill")
                        .font(.caption2)
                    Text(formatSchedule(block))
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundColor(.white.opacity(0.5))
            } else {
                Text(formatTime(block.limitMinutes))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))
            }
            
            // Active Indicator
            if block.isActive {
               Text("ACTIVE")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.green)
                    .padding(.top, 4)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(red: 0.15, green: 0.12, blue: 0.22).opacity(0.5))
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(block.isActive ? Color.green.opacity(0.3) : Color.white.opacity(0.08), lineWidth: 1)
                )
        )
        .aspectRatio(1, contentMode: .fit)
    }
    
    func formatTime(_ minutes: Double) -> String {
        let h = Int(minutes) / 60
        let m = Int(minutes) % 60
        if h > 0 { return "\(h)h \(m)m / day" }
        return "\(m)m / day"
    }
    
    func formatSchedule(_ block: BlockItem) -> String {
        // e.g. "9AM - 5PM"
        let formatter = DateFormatter()
        formatter.dateFormat = "h a"
        let start = formatter.string(from: block.startTime)
        let end = formatter.string(from: block.endTime)
        return "\(start) - \(end)"
    }
}

struct BlockRowView: View {
    let block: BlockItem
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                SwiftUI.Circle()
                    .fill(Color(hex: block.colorHex).opacity(0.2))
                    .frame(width: 36, height: 36)
                Image(systemName: block.icon)
                    .font(.system(size: 15))
                    .foregroundColor(Color(hex: block.colorHex))
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(block.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    if block.isActive {
                        Text("ACTIVE")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.green)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.15))
                            .cornerRadius(4)
                    }
                }
                if block.isScheduled {
                    HStack(spacing: 4) {
                        Image(systemName: "clock.fill")
                            .font(.caption2)
                        Text(formatSchedule(block))
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundColor(.white.opacity(0.4))
                } else {
                    Text(formatTime(block.limitMinutes))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.4))
                }
            }

            Spacer()

            Menu {
                if block.isActive {
                    Text("Block is Active")
                    Text("Cannot delete while restricted")
                } else {
                    Button(role: .destructive, action: onDelete) {
                        Label("Delete", systemImage: "trash")
                    }
                }
            } label: {
                Image(systemName: block.isActive ? "lock.fill" : "ellipsis")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(block.isActive ? .white.opacity(0.4) : .white.opacity(0.3))
                    .padding(8)
                    .background(Color.white.opacity(0.001))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(red: 0.15, green: 0.12, blue: 0.22).opacity(0.5))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(block.isActive ? Color.green.opacity(0.3) : Color.white.opacity(0.08), lineWidth: 1)
                )
        )
    }

    func formatTime(_ minutes: Double) -> String {
        let h = Int(minutes) / 60
        let m = Int(minutes) % 60
        if h > 0 { return "\(h)h \(m)m / day" }
        return "\(m)m / day"
    }

    func formatSchedule(_ block: BlockItem) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h a"
        let start = formatter.string(from: block.startTime)
        let end = formatter.string(from: block.endTime)
        return "\(start) - \(end)"
    }
}

// MARK: - Fancy Time Editor
struct TimeLimitEditor: View {
    @Binding var minutes: Double
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                gradient: Gradient(stops: [
                    .init(color: Color(red: 0.22, green: 0.12, blue: 0.35), location: 0.0),
                    .init(color: Color.black, location: 0.9)
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            VStack(spacing: 32) {
                // Handle
                Capsule()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 36, height: 5)
                    .padding(.top, 12)
                
                Text("Set Daily Limit")
                    .font(.headline)
                    .foregroundColor(.white)
                
                // Big Display
                Text(formatDisplay(minutes))
                    .font(.system(size: 64, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .contentTransition(.numericText(countsDown: false))
                    .animation(.snappy, value: minutes)
                
                // Ruler
                RulerPicker(value: $minutes, range: 5...480, step: 5)
                    .frame(height: 80)
                
                // Done Button
                Button {
                    dismiss()
                } label: {
                    Text("Done")
                        .font(.headline)
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.white)
                        .cornerRadius(16)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
    }
    
    func formatDisplay(_ totalMinutes: Double) -> String {
        let h = Int(totalMinutes) / 60
        let m = Int(totalMinutes) % 60
        if h > 0 {
            return String(format: "%dh %02dm", h, m)
        } else {
            return "\(m)m"
        }
    }
}

// MARK: - Ruler Picker
struct RulerPicker: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    
    @State private var dragOffset: CGFloat = 0
    @State private var accumulatedOffset: CGFloat = 0
    
    // Physics
    let pixelsPerStep: CGFloat = 40
    
    init(value: Binding<Double>, range: ClosedRange<Double>, step: Double) {
        self._value = value
        self.range = range
        self.step = step
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Static Center Indicator
                VStack {
                    Capsule()
                        .fill(Color.purple)
                        .frame(width: 4, height: 50)
                    Spacer()
                }
                .zIndex(1)
                
                // Moving Ticks
                HStack(spacing: 0) {
                    let numberOfSteps = Int((range.upperBound - range.lowerBound) / step)
                    
                    ForEach(0...numberOfSteps, id: \.self) { index in
                        let tickValue = range.lowerBound + Double(index) * step
                        let isMajor = index % 4 == 0
                        
                        VStack(spacing: 8) {
                            Rectangle()
                                .fill(Color.white.opacity(isMajor ? 0.8 : 0.3))
                                .frame(width: 2, height: isMajor ? 30 : 15)
                                .frame(height: 40, alignment: .top) // Align ticks top
                            
                            if isMajor {
                                Text(formatTime(tickValue))
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(.gray)
                            }
                        }
                        .frame(width: pixelsPerStep)
                    }
                }
                .offset(x: currentOffset(width: geometry.size.width))
            }
            .contentShape(Rectangle()) // Make entire area interactive
            .gesture(
                DragGesture()
                    .onChanged { gesture in
                        // Update visual offset
                        dragOffset = gesture.translation.width
                        
                        // Calculate temporary value
                        let totalDelta = accumulatedOffset + dragOffset
                        // Moving LEFT (negative) engages higher values
                        let deltaSteps = -totalDelta / pixelsPerStep
                        
                        // Use floor to require more deliberate movement before changing value
                        // This prevents rounding up too easily
                        let flooredSteps = floor(deltaSteps + 0.5) // Only round up at 50%+ of next step
                        let newValue = range.lowerBound + (flooredSteps * step)
                        
                        // Only trigger haptic on actual value change
                        if newValue != value {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        }
                        // Clamp
                        value = min(max(newValue, range.lowerBound), range.upperBound)
                    }
                    .onEnded { _ in
                        accumulatedOffset += dragOffset
                        dragOffset = 0
                        
                        // Snap to nearest step using floor + 0.5 threshold
                        // This ensures the value only rounds up when past the midpoint
                        let stepsFromLower = (value - range.lowerBound) / step
                        let snappedSteps = floor(stepsFromLower + 0.5)
                        value = range.lowerBound + (snappedSteps * step)
                        
                        // Recalculate accumulated offset to match the snapped value perfectly
                        accumulatedOffset = -CGFloat(snappedSteps) * pixelsPerStep
                    }
            )

            .mask(Rectangle()) // Clip
        }
        .onAppear {
             // Initialize offset based on current value
            let steps = (value - range.lowerBound) / step
            accumulatedOffset = -CGFloat(steps) * pixelsPerStep
        }
    }
    
    func currentOffset(width: CGFloat) -> CGFloat {
        // Start with center alignment
        return (width / 2) + accumulatedOffset + dragOffset - (pixelsPerStep / 2)
    }
    
    func formatTime(_ val: Double) -> String {
        let h = Int(val) / 60
        let m = Int(val) % 60
        if h > 0 { return "\(h)h" }
        return "\(m)m"
    }
}

// MARK: - Supporting Types

struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.2, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == ScaleButtonStyle {
    static var scale: ScaleButtonStyle { ScaleButtonStyle() }
}

enum GoalType {
    case social
    case games
    case shopping
    case entertainment
    case news
    case dating
    case overnight
    case custom
}

extension GoalType {
    var title: String {
        switch self {
        case .social: return "Social Media"
        case .games: return "Games"
        case .shopping: return "Shopping"
        case .entertainment: return "Entertainment"
        case .news: return "News"
        case .dating: return "Dating"
        case .custom: return "Custom"
        case .overnight: return "Overnight" // If needed
        }
    }
    
    var icon: String {
        switch self {
        case .social: return "message.fill"
        case .games: return "gamecontroller.fill"
        case .shopping: return "cart.fill"
        case .entertainment: return "tv.fill"
        case .news: return "newspaper.fill"
        case .dating: return "heart.fill"
        case .custom: return "slider.horizontal.3"
        case .overnight: return "moon.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .social: return .blue
        case .games: return .purple
        case .shopping: return .pink
        case .entertainment: return .orange
        case .news: return .red
        case .dating: return .red.opacity(0.8)
        case .custom: return .white.opacity(0.2)
        case .overnight: return .indigo
        }
    }
}

// MARK: - Reused Components from previous design
// We need GoalCard and NightStreakCard. I will re-add them below if not already in another file. 
// Assuming they are local to this file based on previous edits.

struct GoalCard: View {
    // Mode 1: Manual
    var title: String = ""
    var subtitle: String = ""
    var icon: String = ""
    var gradientColors: [Color] = []
    
    // Mode 2: Type-based
    var type: GoalType? = nil
    
    var showTimer: Bool = false
    var timerValue: String = ""
    var showArrow: Bool = false
    let action: () -> Void
    
    // Derived properties
    private var displayTitle: String { type?.title ?? title }

    private var displayIcon: String { type?.icon ?? icon }
    private var displayColors: [Color] {
        if let type = type {
            return [type.color, type.color.opacity(0.7)]
        }
        return gradientColors
    }
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: displayIcon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.white.opacity(0.9))
                    
                    Spacer()
                    
                    if showArrow {
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white.opacity(0.7))
                            .padding(8)
                            .background(SwiftUI.Circle().fill(Color.white.opacity(0.2)))
                    }
                }
                
                Spacer()
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(displayTitle)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.leading)
                    
                    if showTimer {
                        HStack(spacing: 4) {
                            Image(systemName: "clock.fill")
                                .font(.system(size: 10))
                            Text(timerValue)
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundColor(.white.opacity(0.8))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.white.opacity(0.25)))
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 130, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(
                        LinearGradient(
                            colors: displayColors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.white.opacity(0.2), lineWidth: 1)
                    )
            )
            .shadow(color: displayColors.first?.opacity(0.3) ?? .black.opacity(0.3), radius: 12, x: 0, y: 8)
        }
        .buttonStyle(ScaleButtonStyle())
    }
}


