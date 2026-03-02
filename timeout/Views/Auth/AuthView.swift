import SwiftUI

struct AuthView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @Binding var showAuth: Bool
    @State private var isSignUp = true // Default to Sign Up as per design
    @State private var email = ""
    @State private var password = ""
    @State private var username = ""
    @Environment(\.openURL) var openURL
    @Namespace private var animation // For matchedGeometryEffect
    
    // Brand Colors
    let brandPurple = Color(red: 0.54, green: 0.36, blue: 1.0) // #8A5CFF approx
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
                if authVM.awaitingEmailConfirmation {
                    emailConfirmationView
                        .transition(.opacity)
                } else {
                    VStack(spacing: 0) {
                // Header with Back button
                HStack {
                    Button(action: {
                        withAnimation {
                            showAuth = false
                        }
                    }) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(.white)
                            .padding(12)
                            .background(Color.white.opacity(0.1))
                            .clipShape(SwiftUI.Circle())
                    }
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.top, 20)
                
                // Title
                VStack(alignment: .leading, spacing: 8) {
                    Text("Join")
                        .font(.system(size: 48, weight: .bold))
                        .foregroundColor(.white)
                    Text("Timeout")
                        .font(.system(size: 48, weight: .bold))
                        .foregroundColor(.white)
                        
                    Text("Create an account to get started")
                        .font(.body)
                        .foregroundColor(.gray)
                        .padding(.top, 8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 40)
                
                Spacer().frame(height: 20)
                
                // Google Sign In (Top)
                Button(action: {
                    Task {
                        if let url = await authVM.signInWithGoogle() {
                            openURL(url)
                        }
                    }
                }) {
                    HStack(spacing: 12) {
                        GoogleLogoIcon()
                        .frame(width: 24, height: 24)
                        
                        Text("Continue with Google")
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(.black)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white)
                    .cornerRadius(50)
                    .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
                }
                .padding(.horizontal, 24)
                
                // Divider
                HStack {
                    Rectangle()
                        .fill(Color.white.opacity(0.2))
                        .frame(height: 1)
                    Text("OR")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.gray)
                    Rectangle()
                        .fill(Color.white.opacity(0.2))
                        .frame(height: 1)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
                
                // Custom Segmented Control (Fixed)
                HStack(spacing: 0) {
                    // Sign Up Button
                    Button(action: { withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { isSignUp = true } }) {
                        Text("Sign Up")
                            .font(.headline)
                            .foregroundColor(isSignUp ? .black : .gray)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                ZStack {
                                    if isSignUp {
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(brandPurple)
                                            .matchedGeometryEffect(id: "activeTab", in: animation)
                                    }
                                }
                            )
                    }
                    
                    // Log In Button
                    Button(action: { withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { isSignUp = false } }) {
                        Text("Log In")
                            .font(.headline)
                            .foregroundColor(!isSignUp ? .black : .gray)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                ZStack {
                                    if !isSignUp {
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(brandPurple)
                                            .matchedGeometryEffect(id: "activeTab", in: animation)
                                    }
                                }
                            )
                    }
                }
                .padding(4)
                .background(Color.white.opacity(0.1))
                .cornerRadius(16)
                .padding(.horizontal, 24)
                
                VStack(spacing: 16) {
                    // Username (Sign Up Only)
                    if isSignUp {
                        HStack {
                            Image(systemName: "person")
                                .foregroundColor(.gray)
                            ZStack(alignment: .leading) {
                                if username.isEmpty {
                                    Text("Username")
                                        .foregroundColor(.gray)
                                }
                                TextField("", text: $username)
                                    .foregroundColor(.white)
                                    .autocapitalization(.none)
                            }
                        }
                        .padding()
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.1), lineWidth: 1)
                        )
                    }
                    
                    // Email
                    HStack {
                        Image(systemName: "envelope")
                            .foregroundColor(.gray)
                        ZStack(alignment: .leading) {
                            if email.isEmpty {
                                Text("Email")
                                    .foregroundColor(.gray)
                            }
                            TextField("", text: $email)
                                .foregroundColor(.white)
                                .keyboardType(.emailAddress)
                                .autocapitalization(.none)
                        }
                    }
                    .padding()
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                    
                    // Password
                    HStack {
                        Image(systemName: "lock")
                            .foregroundColor(.gray)
                        ZStack(alignment: .leading) {
                            if password.isEmpty {
                                Text("Password")
                                    .foregroundColor(.gray)
                            }
                            SecureField("", text: $password)
                                .foregroundColor(.white)
                        }
                    }
                    .padding()
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                }
                .padding(.horizontal, 24)
                .padding(.top, 30)
                
                // Forgot Password (Login Only)
                if !isSignUp {
                    Button(action: {
                        if email.isEmpty {
                            authVM.errorMessage = "Please enter your email address to reset password."
                        } else {
                            Task {
                                await authVM.resetPassword(email: email)
                            }
                        }
                    }) {
                        Text("Forgot Password?")
                            .font(.caption)
                            .foregroundColor(.gray)
                            .padding(.top, 8)
                    }
                }
                
                if let error = authVM.errorMessage {
                    Text(error)
                        .foregroundColor(.red)
                        .font(.caption)
                        .padding(.top, 10)
                        .multilineTextAlignment(.center)
                }
                
                if let info = authVM.infoMessage {
                    Text(info)
                        .foregroundColor(.green)
                        .font(.caption)
                        .padding(.top, 10)
                        .multilineTextAlignment(.center)
                }
                
                // Main Action Button (Moved Up)
                Button(action: {
                    Task {
                        if isSignUp {
                            await authVM.signUp(email: email, password: password, username: username)
                        } else {
                            await authVM.signIn(email: email, password: password)
                        }
                    }
                }) {
                    if authVM.isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                LinearGradient(
                                    gradient: Gradient(colors: [Color(red: 0.7, green: 0.6, blue: 1.0), brandPurple]),
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .cornerRadius(16)
                    } else {
                        Text(isSignUp ? "Create Account" : "Log In")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                LinearGradient(
                                    gradient: Gradient(colors: [Color(red: 0.7, green: 0.6, blue: 1.0), brandPurple]),
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .cornerRadius(16)
                            .shadow(color: brandPurple.opacity(0.5), radius: 10, x: 0, y: 5)
                    }
                }
                .disabled(authVM.isLoading)
                .padding(.horizontal, 24)
                .padding(.top, 24)
                
                
                Spacer()
            }
            .padding(.bottom, 20) // Bottom padding for safety
                }
        }
    }
    
    var emailConfirmationView: some View {
        VStack(spacing: 24) {
            Spacer()
            
            Image(systemName: "envelope.badge.fill")
                .font(.system(size: 80))
                .foregroundColor(brandPurple)
                .padding(.bottom, 10)
            
            Text("Check your email")
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(.white)
            
            Text("We sent a confirmation link to:\n\(email)")
                .font(.body)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            Text("Tap the link in the email to verify your account and sign in automatically.")
                .font(.caption)
                .foregroundColor(.gray.opacity(0.8))
                .multilineTextAlignment(.center)
                .padding(.horizontal)
                .padding(.bottom, 20)
            
            Button(action: {
                // Check manually just in case
                Task { await authVM.checkSession() }
            }) {
                Text("I verified it")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(brandPurple.opacity(0.2)) // Secondary style since it should auto-login
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(brandPurple, lineWidth: 1)
                    )
            }
            .padding(.horizontal, 24)
            
            Button("Back to Login") {
                withAnimation {
                    authVM.awaitingEmailConfirmation = false
                    isSignUp = false
                }
            }
            .foregroundColor(.gray)
            .padding(.top, 10)
            
            Spacer()
        }
    }
}

// Helper for corners if needed, though SwiftUI standard cornerRadius handles all.
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}
