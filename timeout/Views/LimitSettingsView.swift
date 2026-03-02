import SwiftUI
import FamilyControls

struct LimitSettingsView: View {
    @StateObject var viewModel = ScreenTimeViewModel()
    @State private var isPickerPresented = false
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.1, green: 0.05, blue: 0.2),
                    Color.black
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            VStack(spacing: 24) {
                // Header
                HStack {
                    Text("Screen Time Limit")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    Spacer()
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(.white)
                }
                .padding()

                // Restricted Banner
                if viewModel.isCurrentlyRestricted {
                    HStack(spacing: 12) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.red)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Screen Time Limit Reached")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white)
                            Text("Settings are locked until tomorrow.")
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.7))
                        }

                        Spacer()
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.red.opacity(0.15))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(Color.red.opacity(0.3), lineWidth: 1)
                            )
                    )
                    .padding(.horizontal)
                }

                // Toggle
                Toggle("Enable Limit", isOn: $viewModel.isLimitEnabled)
                    .tint(Color(red: 0.45, green: 0.35, blue: 1.0))
                    .foregroundColor(.white)
                    .padding()
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(12)
                    .padding(.horizontal)
                    .onChange(of: viewModel.isLimitEnabled) {
                        viewModel.saveSelection()
                    }
                    .disabled(viewModel.isCurrentlyRestricted)

                if viewModel.isLimitEnabled {
                    // Time Picker (Simulated as Stepper for simplicity or Wheel)
                    VStack {
                        Text("Daily Limit")
                            .font(.headline)
                            .foregroundColor(.gray)

                        Text("\(Int(viewModel.dailyLimitMinutes / 60))h \(Int(viewModel.dailyLimitMinutes) % 60)m")
                            .font(.system(size: 48, weight: .bold))
                            .foregroundColor(.white)

                        Stepper("", value: $viewModel.dailyLimitMinutes, in: 5...1440, step: 5)
                            .labelsHidden()
                            .colorScheme(.dark)
                            .disabled(viewModel.isCurrentlyRestricted)
                    }
                    .padding()
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(12)
                    .padding(.horizontal)
                    .onChange(of: viewModel.dailyLimitMinutes) {
                        viewModel.saveSelection()
                    }

                    // App Selection Button
                    Button {
                        isPickerPresented = true
                    } label: {
                        HStack {
                            Image(systemName: "apps.iphone")
                            Text("Select Apps to Block")
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .foregroundColor(.white)
                        .padding()
                        .background(Color.white.opacity(0.05))
                        .cornerRadius(12)
                    }
                    .padding(.horizontal)
                    .disabled(viewModel.isCurrentlyRestricted)
                }

                Spacer()

                Text("Select categories like Social or specific apps to block when the limit is reached.")
                    .font(.caption)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding()
            }
        }
        .familyActivityPicker(
            isPresented: $isPickerPresented,
            selection: $viewModel.activitySelection
        )
        .onChange(of: viewModel.activitySelection) {
            viewModel.saveSelection()
        }
    }
}
