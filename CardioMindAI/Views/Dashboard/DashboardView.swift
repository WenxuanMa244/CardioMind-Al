import SwiftUI

struct DashboardView: View {
    @StateObject private var viewModel = DashboardViewModel()
    @State private var selectedRiskFilter: String = "全部"
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: CardioTheme.largePadding) {
                    headerSection
                    statsSection
                    heartAnimationSection
                    recentReportsSection
                }
                .padding()
            }
            .background(CardioTheme.backgroundColor)
            .navigationTitle("CardioMind AI")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                await viewModel.loadData()
            }
        }
    }
    
    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("你好 👋")
                    .font(CardioTheme.fontBody)
                    .foregroundStyle(CardioTheme.textSecondary)
                Text("守护心脏健康")
                    .font(CardioTheme.fontLargeTitle)
                    .foregroundStyle(CardioTheme.textPrimary)
                    .fontWeight(.bold)
            }
            Spacer()
            ZStack {
                Circle()
                    .fill(CardioTheme.primaryColor.opacity(0.1))
                    .frame(width: 50, height: 50)
                Image(systemName: "bell.fill")
                    .foregroundStyle(CardioTheme.primaryColor)
            }
        }
    }
    
    private var statsSection: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: CardioTheme.smallPadding), count: 2), spacing: CardioTheme.smallPadding) {
            StatCard(
                title: "患者总数",
                value: "\(viewModel.stats.totalPatients)",
                icon: "person.2.fill",
                color: CardioTheme.primaryColor
            )
            StatCard(
                title: "今日问诊",
                value: "\(viewModel.stats.todayConsultations)",
                icon: "stethoscope",
                color: CardioTheme.secondaryColor
            )
            StatCard(
                title: "待分析",
                value: "\(viewModel.stats.pendingAnalyses)",
                icon: "scan",
                color: CardioTheme.warningColor
            )
            StatCard(
                title: "危急病例",
                value: "\(viewModel.stats.criticalCases)",
                icon: "exclamationmark.triangle.fill",
                color: CardioTheme.dangerColor
            )
        }
    }
    
    private var heartAnimationSection: some View {
        CardioCard(title: "实时心脏监测", icon: "heart.fill") {
            HStack {
                HeartRateRing(rate: 72, color: CardioTheme.primaryColor, size: 100)
                    .padding(.trailing)
                
                VStack(alignment: .leading, spacing: 12) {
                    WaveformView(heartRate: 72)
                    
                    HStack(spacing: 8) {
                        StatusBadge(text: "窦性心律", type: .success)
                        StatusBadge(text: "LVEF 58%", type: .info)
                    }
                    
                    Text("平均分析时间：\(String(format: "%.1f", viewModel.stats.averageAnalysisTimeMinutes)) 分钟")
                        .font(CardioTheme.fontCaption)
                        .foregroundStyle(CardioTheme.textSecondary)
                }
            }
        }
    }
    
    private var recentReportsSection: some View {
        VStack(alignment: .leading, spacing: CardioTheme.standardPadding) {
            HStack {
                Text("最近诊断报告")
                    .font(CardioTheme.fontHeadline)
                Spacer()
                if !viewModel.recentReports.isEmpty {
                    NavigationLink("查看全部") {
                        ReportListView()
                    }
                    .font(CardioTheme.fontCaption)
                    .foregroundStyle(CardioTheme.primaryColor)
                }
            }
            
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity)
            } else if viewModel.recentReports.isEmpty {
                CardioCard {
                    EmptyStateView(
                        icon: "doc.text",
                        title: "暂无诊断报告",
                        message: "完成智能问诊和AI分析后将在此显示报告"
                    )
                }
            } else {
                ForEach(viewModel.recentReports) { report in
                    ReportRowView(report: report)
                }
            }
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(CardioTheme.textPrimary)
            Text(title)
                .font(CardioTheme.fontCaption)
                .foregroundStyle(CardioTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(CardioTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: CardioTheme.cardCornerRadius))
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

struct ReportRowView: View {
    let report: DiagnosticReport
    
    var body: some View {
        HStack(spacing: CardioTheme.standardPadding) {
            ZStack {
                Circle()
                    .fill(report.riskLevel.colorName == "danger" ? CardioTheme.dangerColor.opacity(0.15) :
                          report.riskLevel.colorName == "warning" ? CardioTheme.warningColor.opacity(0.15) :
                          CardioTheme.successColor.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: "heart.text.square.fill")
                    .foregroundStyle(
                        report.riskLevel.colorName == "danger" ? CardioTheme.dangerColor :
                        report.riskLevel.colorName == "warning" ? CardioTheme.warningColor :
                        CardioTheme.successColor
                    )
                    .font(.system(size: 22))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(report.diagnosis)
                    .font(CardioTheme.fontBody)
                    .lineLimit(1)
                HStack {
                    StatusBadge(text: report.riskLevel.rawValue, type: riskBadgeType)
                    Text(report.generatedAt.relativeTimeString())
                        .font(CardioTheme.fontCaption)
                        .foregroundStyle(CardioTheme.textSecondary)
                }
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
    
    private var riskBadgeType: StatusBadge.BadgeType {
        switch report.riskLevel {
        case .low: return .success
        case .medium: return .warning
        case .high, .critical: return .danger
        }
    }
}
