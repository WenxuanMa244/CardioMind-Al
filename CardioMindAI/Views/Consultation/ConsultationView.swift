import SwiftUI

struct ConsultationView: View {
    let patient: Patient
    @StateObject private var viewModel: ConsultationViewModel
    @State private var navigateToImageUpload = false
    @State private var createdConsultation: Consultation?
    
    init(patient: Patient) {
        self.patient = patient
        _viewModel = StateObject(wrappedValue: ConsultationViewModel(patient: patient))
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: CardioTheme.largePadding) {
                patientInfoSection
                chiefComplaintSection
                symptomsSection
                severitySection
                triageResultSection
                aiAdviceSection
                if viewModel.triageResult != nil {
                    nextStepButton
                }
            }
            .padding()
        }
        .background(CardioTheme.backgroundColor)
        .navigationTitle("智能问诊")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            bottomActions
        }
        .navigationDestination(isPresented: $navigateToImageUpload) {
            let consultation = createdConsultation ?? Consultation(patientId: patient.id, chiefComplaint: viewModel.chiefComplaint)
            ImageUploadView(patient: patient, consultation: consultation)
        }
    }
    
    private var patientInfoSection: some View {
        CardioCard {
            PatientCard(patient: patient)
        }
    }
    
    private var chiefComplaintSection: some View {
        CardioCard(title: "主诉", icon: "text.bubble.fill") {
            VStack(alignment: .leading, spacing: CardioTheme.smallPadding) {
                TextField("请输入主要症状描述...", text: $viewModel.chiefComplaint, axis: .vertical)
                    .lineLimit(3...5)
                    .padding()
                    .background(CardioTheme.backgroundColor)
                    .clipShape(RoundedRectangle(cornerRadius: CardioTheme.smallCornerRadius))
                if !viewModel.chiefComplaint.isEmpty {
                    Text("\(viewModel.chiefComplaint.count) 字")
                        .font(CardioTheme.fontCaption)
                        .foregroundStyle(CardioTheme.textSecondary)
                }
            }
        }
    }
    
    private var symptomsSection: some View {
        CardioCard(title: "症状选择", icon: "list.bullet") {
            VStack(alignment: .leading, spacing: CardioTheme.smallPadding) {
                FlowLayout(spacing: CardioTheme.smallPadding) {
                    ForEach(viewModel.symptomOptions, id: \.self) { symptom in
                        let isSelected = viewModel.selectedSymptoms.contains(where: { $0.name == symptom })
                        Button {
                            viewModel.toggleSymptom(symptom)
                        } label: {
                            Text(symptom)
                                .font(CardioTheme.fontCaption)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(isSelected ? CardioTheme.primaryColor : CardioTheme.backgroundColor)
                                .foregroundStyle(isSelected ? .white : CardioTheme.textPrimary)
                                .clipShape(Capsule())
                        }
                    }
                }
                
                if !viewModel.selectedSymptoms.isEmpty {
                    Text("请点击症状调整严重程度：")
                        .font(CardioTheme.fontCaption)
                        .foregroundStyle(CardioTheme.textSecondary)
                    
                    ForEach(viewModel.selectedSymptoms) { symptom in
                        HStack {
                            Text(symptom.name)
                                .font(CardioTheme.fontBody)
                            Spacer()
                            Picker("严重程度", selection: Binding(
                                get: { symptom.severity },
                                set: { viewModel.updateSymptomSeverity(for: symptom.name, severity: $0) }
                            )) {
                                ForEach(Consultation.Symptom.Intensity.allCases, id: \.self) { intensity in
                                    Text(intensity.rawValue).tag(intensity)
                                }
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 150)
                        }
                    }
                }
                
                HStack {
                    Text("持续时间：")
                    TextField("如：3个月", text: $viewModel.duration)
                        .textFieldStyle(.roundedBorder)
                }
            }
        }
    }
    
    private var severitySection: some View {
        CardioCard(title: "严重程度", icon: "exclamationmark.circle") {
            VStack(alignment: .leading, spacing: CardioTheme.smallPadding) {
                Text("整体严重程度")
                    .font(CardioTheme.fontCaption)
                    .foregroundStyle(CardioTheme.textSecondary)
                Picker("严重程度", selection: $viewModel.severity) {
                    ForEach(viewModel.severityOptions, id: \.self) { level in
                        Text(level.rawValue).tag(level)
                    }
                }
                .pickerStyle(.segmented)
                
                Text("紧急程度")
                    .font(CardioTheme.fontCaption)
                    .foregroundStyle(CardioTheme.textSecondary)
                Picker("紧急程度", selection: $viewModel.urgency) {
                    ForEach(viewModel.urgencyOptions, id: \.self) { level in
                        Text(level.rawValue).tag(level)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
    }
    
    private var triageResultSection: some View {
        if let triage = viewModel.triageResult {
            CardioCard(title: "AI分诊结果", icon: "brain.head.profile") {
                HStack {
                    StatusBadge(text: triage.rawValue, type: triageBadgeType(triage))
                    Spacer()
                }
            }
        } else {
            EmptyView()
        }
    }
    
    private var aiAdviceSection: some View {
        if let recommendations = viewModel.aiRecommendations {
            CardioCard(title: "AI建议", icon: "lightbulb.fill") {
                Text(recommendations)
                    .font(CardioTheme.fontBody)
                    .foregroundStyle(CardioTheme.textPrimary)
            }
        } else {
            EmptyView()
        }
    }
    
    private var nextStepButton: some View {
        Button {
            Task {
                let consultation = Consultation(
                    patientId: patient.id,
                    chiefComplaint: viewModel.chiefComplaint,
                    symptoms: viewModel.selectedSymptoms,
                    duration: viewModel.duration,
                    severity: viewModel.severity,
                    urgency: viewModel.urgency,
                    aiTriageLevel: viewModel.triageResult,
                    aiRecommendations: viewModel.aiRecommendations
                )
                createdConsultation = consultation
                await viewModel.saveConsultation()
                navigateToImageUpload = true
            }
        } label: {
            HStack {
                Image(systemName: "photo.on.rectangle.angled")
                Text("上传医学影像进行AI分析")
                Spacer()
                Image(systemName: "chevron.right")
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(CardioTheme.secondaryColor.opacity(0.15))
            .foregroundStyle(CardioTheme.primaryColor)
            .clipShape(RoundedRectangle(cornerRadius: CardioTheme.cardCornerRadius))
        }
    }
    
    private var bottomActions: some View {
        HStack(spacing: CardioTheme.standardPadding) {
            Button {
                Task {
                    await viewModel.performTriage()
                }
            } label: {
                HStack {
                    if viewModel.isAnalyzing {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .tint(.white)
                    } else {
                        Image(systemName: "brain.fill")
                        Text("AI智能分诊")
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(CardioTheme.primaryColor)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: CardioTheme.cardCornerRadius))
            }
            .disabled(viewModel.isAnalyzing)
        }
        .padding()
        .background(CardioTheme.cardBackground)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: -2)
    }
    
    private func triageBadgeType(_ level: Consultation.TriageLevel) -> StatusBadge.BadgeType {
        switch level {
        case .critical: return .danger
        case .high: return .danger
        case .medium: return .warning
        case .low: return .success
        }
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = computeLayout(proposal: proposal, subviews: subviews)
        return result.size
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = computeLayout(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y), proposal: .unspecified)
        }
    }
    
    private struct LayoutResult {
        var size: CGSize = .zero
        var positions: [CGPoint] = []
    }
    
    private func computeLayout(proposal: ProposedViewSize, subviews: Subviews) -> LayoutResult {
        let maxWidth = proposal.width ?? 300
        var result = LayoutResult()
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var rowHeight: CGFloat = 0
        
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > maxWidth && currentX > 0 {
                currentX = 0
                currentY += rowHeight + spacing
                rowHeight = 0
            }
            result.positions.append(CGPoint(x: currentX, y: currentY))
            rowHeight = max(rowHeight, size.height)
            currentX += size.width + spacing
        }
        
        result.size = CGSize(width: maxWidth, height: currentY + rowHeight)
        return result
    }
}
