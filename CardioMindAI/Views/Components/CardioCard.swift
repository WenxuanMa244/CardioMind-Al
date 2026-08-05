import SwiftUI

struct CardioCard<Content: View>: View {
    let title: String?
    let icon: String?
    let content: Content
    let action: (() -> Void)?
    
    init(title: String? = nil, icon: String? = nil, action: (() -> Void)? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.content = content()
        self.action = action
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: CardioTheme.smallPadding) {
            if let title = title {
                HStack {
                    if let icon = icon {
                        Image(systemName: icon)
                            .foregroundStyle(CardioTheme.primaryColor)
                    }
                    Text(title)
                        .font(CardioTheme.fontHeadline)
                    Spacer()
                    if let action = action {
                        Button(action: action) {
                            Image(systemName: "chevron.right")
                                .foregroundStyle(CardioTheme.textSecondary)
                        }
                    }
                }
            }
            content
        }
        .padding(CardioTheme.standardPadding)
        .background(CardioTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: CardioTheme.cardCornerRadius))
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}

struct PatientCard: View {
    let patient: Patient
    
    var body: some View {
        HStack(spacing: CardioTheme.standardPadding) {
            ZStack {
                Circle()
                    .fill(patient.gender == .male ? CardioTheme.secondaryColor : CardioTheme.accentColor.opacity(0.7))
                    .frame(width: 50, height: 50)
                Image(systemName: "person.fill")
                    .foregroundStyle(.white)
                    .font(.system(size: 24))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(patient.name)
                    .font(CardioTheme.fontHeadline)
                    .foregroundStyle(CardioTheme.textPrimary)
                HStack {
                    Text("\(patient.gender.rawValue) · \(patient.age)岁")
                    if let bloodType = patient.bloodType {
                        Text("· \(bloodType.displayName)")
                    }
                }
                .font(CardioTheme.fontCaption)
                .foregroundStyle(CardioTheme.textSecondary)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .foregroundStyle(CardioTheme.textSecondary)
        }
        .padding(CardioTheme.standardPadding)
        .background(CardioTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: CardioTheme.cardCornerRadius))
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

struct StatusBadge: View {
    let text: String
    let type: BadgeType
    
    enum BadgeType {
        case success, warning, danger, info
    }
    
    var body: some View {
        let backgroundColor: Color
        let foregroundColor: Color
        
        switch type {
        case .success:
            backgroundColor = CardioTheme.successColor.opacity(0.15)
            foregroundColor = CardioTheme.successColor
        case .warning:
            backgroundColor = CardioTheme.warningColor.opacity(0.15)
            foregroundColor = CardioTheme.warningColor
        case .danger:
            backgroundColor = CardioTheme.dangerColor.opacity(0.15)
            foregroundColor = CardioTheme.dangerColor
        case .info:
            backgroundColor = CardioTheme.primaryColor.opacity(0.15)
            foregroundColor = CardioTheme.primaryColor
        }
        
        Text(text)
            .font(CardioTheme.fontCaption)
            .fontWeight(.medium)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(backgroundColor)
            .foregroundStyle(foregroundColor)
            .clipShape(Capsule())
    }
}

struct WaveformView: View {
    var heartRate: Double = 72
    var color: Color = CardioTheme.primaryColor
    @State private var animate: Bool = false
    
    var body: some View {
        GeometryReader { geometry in
            Path { path in
                let width = geometry.size.width
                let height = geometry.size.height
                let midY = height / 2
                
                path.move(to: CGPoint(x: 0, y: midY))
                
                let points = generateWaveform(width: width, height: height)
                for point in points {
                    path.addLine(to: point)
                }
            }
            .stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            .scaleX(animate ? 1 : 0.01)
            .animation(Animation.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: animate)
            .onAppear { animate = true }
        }
        .frame(height: 80)
    }
    
    private func generateWaveform(width: CGFloat, height: CGFloat) -> [CGPoint] {
        var points: [CGPoint] = []
        let midY = height / 2
        let pointCount = 100
        
        for i in 0...pointCount {
            let x = CGFloat(i) / CGFloat(pointCount) * width
            let progress = Double(i) / Double(pointCount)
            
            var yOffset: CGFloat = 0
            if progress < 0.15 {
                yOffset = sin(progress * .pi / 0.15) * 5
            } else if progress < 0.25 {
                yOffset = -20 * sin((progress - 0.15) * .pi / 0.1)
            } else if progress < 0.35 {
                yOffset = 15 * sin((progress - 0.25) * .pi / 0.1)
            } else if progress < 0.5 {
                yOffset = -30 * sin((progress - 0.35) * .pi / 0.15)
            } else if progress < 0.65 {
                yOffset = 10 * sin((progress - 0.5) * .pi / 0.15)
            } else {
                yOffset = sin((progress - 0.65) * .pi / 0.35) * 5
            }
            
            points.append(CGPoint(x: x, y: midY + yOffset))
        }
        return points
    }
}

struct HeartRateRing: View {
    let rate: Double
    let color: Color
    var size: CGFloat = 120
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.2), lineWidth: 8)
                .frame(width: size, height: size)
            
            Circle()
                .trim(from: 0, to: min(CGFloat(rate) / 180.0, 1.0))
                .stroke(color, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .frame(width: size, height: size)
                .rotationEffect(.degrees(-90))
            
            VStack(spacing: 4) {
                Text("\(Int(rate))")
                    .font(.system(size: size * 0.3, weight: .bold, design: .rounded))
                    .foregroundStyle(CardioTheme.textPrimary)
                Text("BPM")
                    .font(.system(size: size * 0.12, weight: .medium))
                    .foregroundStyle(CardioTheme.textSecondary)
            }
        }
    }
}
