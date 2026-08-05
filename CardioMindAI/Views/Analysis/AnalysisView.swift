import SwiftUI

struct AnalysisView: View {
    let patient: Patient
    let consultation: Consultation
    let images: [MedicalImage]
    @StateObject private var viewModel: AnalysisViewModel
    @State private var showReport = false
    
    init(patient: Patient, consultation: Consultation, images: [MedicalImage]) {
        self.patient = patient
        self.consultation = consultation
        self.images = images
        _viewModel = StateObject(wrappedValue: AnalysisViewModel(patient: patient, consultation: consultation, images: images))
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: CardioTheme.largePadding) {
                heartModelSection
                analysisProgressSection
                if viewModel.analysisStage == .complete {
                    resultsSummarySection
                }
            }
            .padding()
        }
        .background(CardioTheme.backgroundColor)
        .navigationTitle("AI分析")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.runFullAnalysis()
        }
        .navigationDestination(isPresented: $showReport) {
            if let report = viewModel.report {
                ReportView(report: report, patient: patient)
            }
        }
    }
    
    private var heartModelSection: some View {
        CardioCard(title: "3D心脏重建", icon: "heart.fill") {
            HeartModelView()
                .frame(height: 200)
        }
    }
    
    private var analysisProgressSection: some View {
        CardioCard(title: "分析进度", icon: "chart.xyaxis.line") {
            VStack(alignment: .leading, spacing: CardioTheme.standardPadding) {
                ProgressView(value: viewModel.stageProgress)
                    .progressViewStyle(.linear)
                    .tint(CardioTheme.primaryColor)
                
                Text(viewModel.progressDescription)
                    .font(CardioTheme.fontBody)
                    .foregroundStyle(CardioTheme.textPrimary)
                
                ForEach(AnalysisViewModel.AnalysisStage.allCases, id: \.self) { stage in
                    HStack {
                        Image(systemName: stageIcon(for: stage))
                            .foregroundStyle(color(for: stage))
                        Text(stage.rawValue)
                            .foregroundStyle(viewModel.analysisStage == stage ? CardioTheme.textPrimary : CardioTheme.textSecondary)
                        Spacer()
                        if viewModel.analysisStage == stage {
                            ProgressView()
                                .progressViewStyle(.circular)
                                .scaleEffect(0.8)
                        } else if completedStages.contains(stage) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(CardioTheme.successColor)
                        }
                    }
                }
            }
        }
    }
    
    private var resultsSummarySection: some View {
        VStack(spacing: CardioTheme.largePadding) {
            if let report = viewModel.report {
                CardioCard(title: "诊断结论", icon: "checkmark.circle.fill") {
                    VStack(alignment: .leading, spacing: CardioTheme.smallPadding) {
                        HStack {
                            StatusBadge(text: report.riskLevel.rawValue, type: riskType(for: report.riskLevel))
                            Spacer()
                            Text("置信度：\(Int(report.confidence * 100))%")
                                .font(CardioTheme.fontCaption)
                                .foregroundStyle(CardioTheme.textSecondary)
                        }
                        Text(report.diagnosis)
                            .font(CardioTheme.fontBody)
                    }
                }
                
                CardioCard(title: "心脏指标", icon: "heart.text.square") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: CardioTheme.smallPadding), count: 2), spacing: CardioTheme.smallPadding) {
                        ForEach(report.cardiacMetricsSummary, id: \.self.0) { metric in
                            MetricCell(title: metric.0, value: metric.1)
                        }
                    }
                }
                
                CardioCard(title: "冠脉状态", icon: "heart.circle") {
                    ForEach(report.cardiacMetrics.coronaryArteryStatus, id: \.self) { status in
                        HStack {
                            Image(systemName: "circle.fill")
                                .font(.system(size: 6))
                                .foregroundStyle(status.contains("正常") ? CardioTheme.successColor : CardioTheme.warningColor)
                            Text(status)
                                .font(CardioTheme.fontBody)
                            Spacer()
                        }
                    }
                }
                
                Button {
                    showReport = true
                } label: {
                    HStack {
                        Image(systemName: "doc.text.fill")
                        Text("查看完整报告")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(CardioTheme.primaryColor)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: CardioTheme.cardCornerRadius))
                }
            }
        }
    }
    
    private var completedStages: Set<AnalysisViewModel.AnalysisStage> {
        let allStages: [AnalysisViewModel.AnalysisStage] = [.idle, .triage, .llmAnalysis, .moeAnalysis, .fusion, .generating, .complete]
        guard let currentIndex = allStages.firstIndex(of: viewModel.analysisStage) else { return [] }
        return Set(allStages.prefix(currentIndex))
    }
    
    private func stageIcon(for stage: AnalysisViewModel.AnalysisStage) -> String {
        switch stage {
        case .idle: return "circle"
        case .triage: return "brain.head.profile"
        case .llmAnalysis: return "text.bubble.fill"
        case .moeAnalysis: return "wand.and.stars"
        case .fusion: return "arrow.triangle.merge"
        case .generating: return "doc.text.fill"
        case .complete: return "checkmark.circle.fill"
        case .error: return "exclamationmark.circle.fill"
        }
    }
    
    private func color(for stage: AnalysisViewModel.AnalysisStage) -> Color {
        let currentIdx = AnalysisViewModel.AnalysisStage.allCases.firstIndex(of: viewModel.analysisStage)
        let stageIdx = AnalysisViewModel.AnalysisStage.allCases.firstIndex(of: stage)
        if let current = currentIdx, let sIdx = stageIdx, sIdx < current {
            return CardioTheme.successColor
        }
        if stage == viewModel.analysisStage {
            return CardioTheme.primaryColor
        }
        return CardioTheme.textSecondary.opacity(0.5)
    }
    
    private func riskType(for level: DiagnosticReport.RiskLevel) -> StatusBadge.BadgeType {
        switch level {
        case .low: return .success
        case .medium: return .warning
        case .high, .critical: return .danger
        }
    }
}

struct MetricCell: View {
    let title: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(CardioTheme.fontCaption)
                .foregroundStyle(CardioTheme.textSecondary)
            Text(value)
                .font(CardioTheme.fontHeadline)
                .foregroundStyle(CardioTheme.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(CardioTheme.backgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: CardioTheme.smallCornerRadius))
    }
}

struct HeartModelView: View {
    @State private var rotation: Double = 0
    @State private var scale: CGFloat = 1.0
    
    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [CardioTheme.primaryColor.opacity(0.1), CardioTheme.primaryColor.opacity(0.05)],
                        center: .center,
                        startRadius: 20,
                        endRadius: 100
                    )
                )
                .frame(width: 180, height: 180)
            
            Image(systemName: "heart.fill")
                .font(.system(size: 100))
                .foregroundStyle(
                    LinearGradient(
                        colors: [CardioTheme.accentColor, CardioTheme.primaryColor],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .rotation3DEffect(.degrees(rotation), axis: (x: 0, y: 1, z: 0))
                .scaleEffect(scale)
                .overlay(
                    Image(systemName: "heart.pulse")
                        .font(.system(size: 30))
                        .foregroundStyle(.white.opacity(0.8))
                )
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                rotation = 360
                scale = 1.1
            }
        }
    }
}