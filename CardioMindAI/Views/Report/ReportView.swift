import SwiftUI

struct ReportView: View {
    let report: DiagnosticReport
    let patient: Patient
    @StateObject private var viewModel: ReportViewModel
    @Environment(\.dismiss) private var dismiss
    
    init(report: DiagnosticReport, patient: Patient) {
        self.report = report
        self.patient = patient
        _viewModel = StateObject(wrappedValue: ReportViewModel(report: report, patient: patient))
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: CardioTheme.largePadding) {
                reportHeader
                diagnosisSection
                metricsSection
                coronarySection
                recommendationsSection
                medicationsSection
                followUpSection
                shareButton
            }
            .padding()
        }
        .background(CardioTheme.backgroundColor)
        .navigationTitle("诊断报告")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $viewModel.showShareSheet) {
            ActivityShareSheet(text: viewModel.shareText)
        }
    }
    
    private var reportHeader: some View {
        VStack(spacing: CardioTheme.standardPadding) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [CardioTheme.primaryColor, CardioTheme.secondaryColor],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)
                Image(systemName: "heart.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.white)
            }
            
            Text("CardioMind AI 诊断报告")
                .font(CardioTheme.fontHeadline)
            
            Text("报告时间：\(viewModel.formattedDate)")
                .font(CardioTheme.fontCaption)
                .foregroundStyle(CardioTheme.textSecondary)
            
            HStack {
                Text(patient.name)
                Text("·")
                Text(patient.gender.rawValue)
                Text("·")
                Text("\(patient.age)岁")
                if let bloodType = patient.bloodType {
                    Text("·")
                    Text(bloodType.displayName)
                }
            }
            .font(CardioTheme.fontBody)
            .foregroundStyle(CardioTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(CardioTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: CardioTheme.cardCornerRadius))
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
    
    private var diagnosisSection: some View {
        CardioCard(title: "诊断结论", icon: "checkmark.circle.fill") {
            VStack(alignment: .leading, spacing: CardioTheme.smallPadding) {
                HStack {
                    StatusBadge(text: report.riskLevel.rawValue, type: riskType)
                    Spacer()
                    Text("置信度 \(viewModel.confidencePercentage)%")
                        .font(CardioTheme.fontCaption)
                        .foregroundStyle(CardioTheme.textSecondary)
                }
                
                ProgressView(value: report.confidence)
                    .progressViewStyle(.linear)
                    .tint(CardioTheme.primaryColor)
                
                Text(report.diagnosis)
                    .font(CardioTheme.fontBody)
                    .foregroundStyle(CardioTheme.textPrimary)
            }
        }
    }
    
    private var metricsSection: some View {
        CardioCard(title: "心脏指标", icon: "heart.text.square") {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: CardioTheme.smallPadding), count: 3), spacing: CardioTheme.smallPadding) {
                ForEach(viewModel.cardiacMetricsSummary, id: \.self.0) { metric in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(metric.0)
                            .font(CardioTheme.fontCaption)
                            .foregroundStyle(CardioTheme.textSecondary)
                        Text(metric.1)
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(CardioTheme.textPrimary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(CardioTheme.backgroundColor)
                    .clipShape(RoundedRectangle(cornerRadius: CardioTheme.smallCornerRadius))
                }
            }
        }
    }
    
    private var coronarySection: some View {
        if !report.cardiacMetrics.coronaryArteryStatus.isEmpty {
            CardioCard(title: "冠脉状态", icon: "heart.circle") {
                ForEach(report.cardiacMetrics.coronaryArteryStatus, id: \.self) { status in
                    HStack {
                        Image(systemName: status.contains("正常") ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(status.contains("正常") ? CardioTheme.successColor : CardioTheme.warningColor)
                        Text(status)
                            .font(CardioTheme.fontBody)
                        Spacer()
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }
    
    private var recommendationsSection: some View {
        if !report.recommendations.isEmpty {
            CardioCard(title: "诊疗建议", icon: "lightbulb.fill") {
                ForEach(Array(report.recommendations.enumerated()), id: \.offset) { index, rec in
                    HStack(alignment: .top) {
                        Text("\(index + 1)")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(CardioTheme.primaryColor)
                            .clipShape(Circle())
                        Text(rec)
                            .font(CardioTheme.fontBody)
                            .padding(.leading, CardioTheme.smallPadding)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }
    
    private var medicationsSection: some View {
        if !report.medications.isEmpty {
            CardioCard(title: "用药建议", icon: "cross.case.fill") {
                ForEach(Array(report.medications.enumerated()), id: \.offset) { index, med in
                    HStack {
                        Image(systemName: "pill.fill")
                            .foregroundStyle(CardioTheme.secondaryColor)
                        Text(med)
                            .font(CardioTheme.fontBody)
                        Spacer()
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }
    
    private var followUpSection: some View {
        if !report.followUpPlan.isEmpty {
            CardioCard(title: "随访计划", icon: "calendar") {
                Text(report.followUpPlan)
                    .font(CardioTheme.fontBody)
                    .foregroundStyle(CardioTheme.textPrimary)
            }
        }
    }
    
    private var shareButton: some View {
        Button {
            viewModel.shareReport()
        } label: {
            HStack {
                Image(systemName: "square.and.arrow.up.fill")
                Text("分享报告")
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(CardioTheme.primaryColor)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: CardioTheme.cardCornerRadius))
        }
    }
    
    private var riskType: StatusBadge.BadgeType {
        switch report.riskLevel {
        case .low: return .success
        case .medium: return .warning
        case .high, .critical: return .danger
        }
    }
}

struct ActivityShareSheet: UIViewControllerRepresentable {
    let text: String
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [text], applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}