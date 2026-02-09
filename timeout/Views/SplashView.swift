import SwiftUI
import AVKit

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
                        player.play()
                        withAnimation(.easeIn(duration: 0.8)) {
                            opacity = 1.0
                        }
                    }
            }
        }
        .onAppear {
            setupPlayer()
        }
    }
    
    private func setupPlayer() {
        guard let url = Bundle.main.url(forResource: "timeout_animation", withExtension: "mp4") else {
            print("❌ Splash video not found!")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                withAnimation {
                    isActive = false
                }
            }
            return
        }
        
        let playerItem = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: playerItem)
        player.volume = 0
        self.player = player
        
        NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: playerItem,
            queue: .main
        ) { _ in
            withAnimation(.easeOut(duration: 0.5)) {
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
