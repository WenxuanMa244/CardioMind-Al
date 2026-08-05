import Foundation
import Combine

final class DualModelEngine: ObservableObject {
    static let shared = DualModelEngine()
    
    @Published var isProcessing = false
    @Published var lastError: String?
    
    private let llmService: LLMService
    private let moeService: MoEService
    private var cancellables = Set<AnyCancellable>()
    
    private init(llmService: LLMService = .shared, moeService: MoEService = .shared) {
        self.llmService = llmService
        self.moeService = moeService
    }
    
    func analyze(_ consultation: Consultation, images: [MedicalImage], patient: Patient) async throws -> DiagnosticReport {
        isProcessing = true
        defer { isProcessing = false }
        
        async let llmResult = llmService.analyzeConsultation(consultation, patient: patient)
        async let moeResult = moeService.analyzeImages(images, consultation: consultation)
        
        let (triageLevel, llmDiagnosis) = try await llmResult
        let (imageFindings, cardiacMetrics) = try await moeResult
        
        let combinedDiagnosis = mergeDiagnoses(llmDiagnosis: llmDiagnosis, imageFindings: imageFindings)
        let riskLevel = assessRiskLevel(triageLevel: triageLevel, cardiacMetrics: cardiacMetrics)
        let confidence = calculateConfidence(llmDiagnosis: llmDiagnosis, imageFindings: imageFindings)
        let recommendations = generateRecommendations(riskLevel: riskLevel, diagnosis: combinedDiagnosis)
        let medications = suggestMedications(diagnosis: combinedDiagnosis, patient: patient)
        let followUpPlan = generateFollowUpPlan(riskLevel: riskLevel)
        
        return DiagnosticReport(
            patientId: patient.id,
            consultationId: consultation.id,
            reportType: .comprehensive,
            diagnosis: combinedDiagnosis,
            confidence: confidence,
            riskLevel: riskLevel,
            cardiacMetrics: cardiacMetrics,
            recommendations: recommendations,
            medications: medications,
            followUpPlan: followUpPlan,
            generatedAt: Date()
        )
    }
    
    func triage(_ consultation: Consultation, patient: Patient) async throws -> (Consultation.TriageLevel, String) {
        isProcessing = true
        defer { isProcessing = false }
        
        let triageResult = try await llmService.analyzeConsultation(consultation, patient: patient)
        return triageResult
    }
    
    private func mergeDiagnoses(llmDiagnosis: String, imageFindings: [String]) -> String {
        var components: [String] = []
        if !llmDiagnosis.isEmpty {
            components.append(llmDiagnosis)
        }
        if !imageFindings.isEmpty {
            components.append(contentsOf: imageFindings)
        }
        return components.joined(separator: " ")
    }
    
    private func assessRiskLevel(triageLevel: Consultation.TriageLevel, cardiacMetrics: DiagnosticReport.CardiacMetrics) -> DiagnosticReport.RiskLevel {
        switch triageLevel {
        case .critical: return .critical
        case .high: return .high
        case .medium: return .medium
        case .low: return .low
        }
    }
    
    private func calculateConfidence(llmDiagnosis: String, imageFindings: [String]) -> Double {
        var confidence = 0.75
        if !llmDiagnosis.isEmpty { confidence += 0.05 }
        if !imageFindings.isEmpty { confidence += 0.10 }
        return min(confidence, 0.98)
    }
    
    private func generateRecommendations(riskLevel: DiagnosticReport.RiskLevel, diagnosis: String) -> [String] {
        var recommendations: [String] = []
        switch riskLevel {
        case .critical:
            recommendations.append("立即前往急诊就医")
            recommendations.append("卧床休息，避免活动")
            recommendations.append("持续心电监护")
        case .high:
            recommendations.append("尽快到心内科就诊")
            recommendations.append("完善相关检查")
            recommendations.append("避免剧烈运动")
        case .medium:
            recommendations.append("建议1-2周内就诊")
            recommendations.append("定期监测血压心率")
            recommendations.append("低盐低脂饮食")
        case .low:
            recommendations.append("常规门诊随访")
            recommendations.append("保持健康生活方式")
            recommendations.append("定期体检")
        }
        return recommendations
    }
    
    private func suggestMedications(diagnosis: String, patient: Patient) -> [String] {
        var medications: [String] = []
        if diagnosis.contains("高血压") || diagnosis.contains("血压") {
            medications.append("ACE抑制剂或ARB类降压药")
        }
        if diagnosis.contains("冠心病") || diagnosis.contains("冠脉") {
            medications.append("抗血小板药物（阿司匹林）")
            medications.append("他汀类调脂药物")
        }
        if diagnosis.contains("心律失常") || diagnosis.contains("房颤") {
            medications.append("抗凝治疗（根据CHA₂DS₂-VASc评分）")
            medications.append("抗心律失常药物")
        }
        if diagnosis.contains("心衰") || diagnosis.contains("心力衰竭") {
            medications.append("利尿剂")
            medications.append("β受体阻滞剂")
        }
        return medications
    }
    
    private func generateFollowUpPlan(riskLevel: DiagnosticReport.RiskLevel) -> String {
        switch riskLevel {
        case .critical: return "72小时内急诊复查，密切监测生命体征"
        case .high: return "1周内门诊复查，检查心电图和心肌酶"
        case .medium: return "2-4周内复查，建议行动态心电图"
        case .low: return "3个月后常规随访"
        }
    }
}