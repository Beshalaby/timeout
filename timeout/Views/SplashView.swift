import SwiftUI
import AVKit
import CoreMedia

struct SplashView: View {
    @Binding var isActive: Bool
    @State private var player: AVPlayer?
    
    @State private var opacity: Double = 0
    
    var body: some View {
        ZStack {
            // Almost perfect: RGB(4, 4, 6)
            Color(red: 4.0/255.0, green: 4.0/255.0, blue: 6.0/255.0).ignoresSafeArea()
            
            if let player = player {
                FullScreenVideoPlayer(player: player)
                    .edgesIgnoringSafeArea(.all)
                    .opacity(opacity)
                    .onAppear {
                        // Skip first 2 frames (approx 0.06s at 30fps, using 0.1s to be safe/noticeable)
                        let targetTime = CMTime(seconds: 0.1, preferredTimescale: 600)
                        player.seek(to: targetTime, toleranceBefore: .zero, toleranceAfter: .zero)
                        
                        player.play()
                        player.rate = 2.0 // Double speed
                        withAnimation(.easeIn(duration: 0.4)) { // Faster fade in
                            opacity = 1.0
                        }
                    }
            }
        }
        .onAppear {
            print("🎬 SplashView onAppear")
            setupPlayer()
        }
        .onDisappear {
            print("🎬 SplashView onDisappear")
        }
        .onTapGesture {
            print("🎬 SplashView tapped! Dismissing...")
            withAnimation {
                isActive = false
            }
        }
        // Robust fallback timer strictly tied to view lifetime
        .task {
            print("⏳ Splash fallback timer started")
            try? await Task.sleep(nanoseconds: 5 * 1_000_000_000)
            if isActive {
                print("⚠️ Splash fallback timer triggered")
                withAnimation {
                    isActive = false
                }
            }
        }
    }
    
    private func setupPlayer() {
        guard let url = Bundle.main.url(forResource: "timeout_animation", withExtension: "mp4") else {
            print("❌ Splash video not found!")
            isActive = false // Immediate dismiss if no video
            return
        }
        
        // ... (rest of setup)
        
        let playerItem = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: playerItem)
        player.volume = 0
        player.isMuted = true
        self.player = player
        
        NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: playerItem,
            queue: .main
        ) { _ in
            withAnimation(.easeOut(duration: 0.3)) { // Faster fade out
                isActive = false
            }
        }
        

    }
}

struct FullScreenVideoPlayer: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> UIView {
        let view = PlayerUIView(frame: .zero)
        view.playerLayer.player = player
        view.playerLayer.videoGravity = .resizeAspect // Fit within screen (maintains aspect ratio, fills width)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) { }
    
    class PlayerUIView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }
}
