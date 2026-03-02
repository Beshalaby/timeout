import SwiftUI

struct GoogleLogoIcon: View {
    var body: some View {
        GeometryReader { geometry in
            let rect = geometry.frame(in: .local)
            // Scaling factor based on 24x24 reference
            let scale = min(rect.width, rect.height) / 24.0
            let offsetX = (rect.width - 24 * scale) / 2
            let offsetY = (rect.height - 24 * scale) / 2
            
            ZStack {
                // Blue
                Path { path in
                    path.move(to: CGPoint(x: 22.56, y: 12.25))
                    path.addCurve(to: CGPoint(x: 22.32, y: 11.16), control1: CGPoint(x: 22.56, y: 11.47), control2: CGPoint(x: 22.5, y: 11.4)) // Approx based on standard paths
                    path.addLine(to: CGPoint(x: 22.5, y: 12.27)) // Correction from svg data
                    path.addLine(to: CGPoint(x: 22.5, y: 9.46))
                    path.addLine(to: CGPoint(x: 12.0, y: 9.46))
                    path.addLine(to: CGPoint(x: 12.0, y: 14.21))
                    path.addLine(to: CGPoint(x: 18.66, y: 14.21))
                    path.addCurve(to: CGPoint(x: 15.65, y: 18.36),
                                  control1: CGPoint(x: 18.33, y: 15.82),
                                  control2: CGPoint(x: 17.38, y: 17.26))
                    path.addLine(to: CGPoint(x: 15.65, y: 21.67))
                    path.addLine(to: CGPoint(x: 19.46, y: 21.67))
                    path.addCurve(to: CGPoint(x: 22.56, y: 12.25),
                                  control1: CGPoint(x: 21.84, y: 19.46),
                                  control2: CGPoint(x: 22.5, y: 16.21))
                    path.closeSubpath()
                }
                .applying(CGAffineTransform(scaleX: scale, y: scale).translatedBy(x: offsetX, y: offsetY))
                .fill(Color(red: 66/255, green: 133/255, blue: 244/255))
                
                // Green
                Path { path in
                    path.move(to: CGPoint(x: 12.0, y: 24.0))
                    path.addCurve(to: CGPoint(x: 19.95, y: 21.09),
                                  control1: CGPoint(x: 15.24, y: 24.0),
                                  control2: CGPoint(x: 17.96, y: 22.93))
                    path.addLine(to: CGPoint(x: 16.14, y: 18.14))
                    path.addCurve(to: CGPoint(x: 12.0, y: 19.29),
                                  control1: CGPoint(x: 15.07, y: 18.86),
                                  control2: CGPoint(x: 13.7, y: 19.29))
                    path.addCurve(to: CGPoint(x: 5.19, y: 14.28),
                                  control1: CGPoint(x: 8.83, y: 19.29),
                                  control2: CGPoint(x: 6.15, y: 17.15))
                    path.addLine(to: CGPoint(x: 1.33, y: 14.28))
                    path.addLine(to: CGPoint(x: 1.33, y: 17.27))
                    path.addCurve(to: CGPoint(x: 12.0, y: 24.0),
                                  control1: CGPoint(x: 3.28, y: 21.14),
                                  control2: CGPoint(x: 7.3, y: 24.0))
                    path.closeSubpath()
                }
                .applying(CGAffineTransform(scaleX: scale, y: scale).translatedBy(x: offsetX, y: offsetY))
                .fill(Color(red: 52/255, green: 168/255, blue: 83/255))
                
                // Yellow
                Path { path in
                    path.move(to: CGPoint(x: 5.19, y: 14.28))
                    path.addCurve(to: CGPoint(x: 4.8, y: 12.0),
                                  control1: CGPoint(x: 4.94, y: 13.54),
                                  control2: CGPoint(x: 4.8, y: 12.78))
                    path.addCurve(to: CGPoint(x: 5.19, y: 9.72),
                                  control1: CGPoint(x: 4.8, y: 11.22),
                                  control2: CGPoint(x: 4.94, y: 10.46))
                    path.addLine(to: CGPoint(x: 5.19, y: 6.73))
                    path.addLine(to: CGPoint(x: 1.33, y: 6.73))
                    path.addCurve(to: CGPoint(x: 0.0, y: 12.0),
                                  control1: CGPoint(x: 0.48, y: 8.27),
                                  control2: CGPoint(x: 0.0, y: 10.07))
                    path.addCurve(to: CGPoint(x: 1.33, y: 17.27),
                                  control1: CGPoint(x: 0.0, y: 13.93),
                                  control2: CGPoint(x: 0.48, y: 15.73))
                    path.addLine(to: CGPoint(x: 5.19, y: 14.28))
                    path.closeSubpath()
                }
                .applying(CGAffineTransform(scaleX: scale, y: scale).translatedBy(x: offsetX, y: offsetY))
                .fill(Color(red: 251/255, green: 188/255, blue: 5/255))
                
                // Red
                Path { path in
                    path.move(to: CGPoint(x: 12.0, y: 4.71))
                    path.addCurve(to: CGPoint(x: 16.54, y: 6.5),
                                  control1: CGPoint(x: 13.75, y: 4.71),
                                  control2: CGPoint(x: 15.31, y: 5.32))
                    path.addLine(to: CGPoint(x: 19.98, y: 3.06))
                    path.addCurve(to: CGPoint(x: 12.0, y: 0.0),
                                  control1: CGPoint(x: 17.96, y: 1.16),
                                  control2: CGPoint(x: 15.24, y: 0.0))
                    path.addCurve(to: CGPoint(x: 1.33, y: 6.73),
                                  control1: CGPoint(x: 7.3, y: 0.0),
                                  control2: CGPoint(x: 3.28, y: 2.86))
                    path.addLine(to: CGPoint(x: 5.19, y: 9.72))
                    path.addCurve(to: CGPoint(x: 12.0, y: 4.71),
                                  control1: CGPoint(x: 6.15, y: 6.85),
                                  control2: CGPoint(x: 8.83, y: 4.71))
                    path.closeSubpath()
                }
                .applying(CGAffineTransform(scaleX: scale, y: scale).translatedBy(x: offsetX, y: offsetY))
                .fill(Color(red: 234/255, green: 67/255, blue: 53/255))
            }
        }
    }
}
