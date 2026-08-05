import Foundation
import Combine

final class TriageService: ObservableObject {
    static let shared = TriageService()
    
    @Published var isProcessing = false
    
    private let llmService: LLMService
    
    init(llmService: LLMService = .shared) {
        self.llmService = llmService
    }
    
    func performTriage(_ consultation: Consultation, patient: Patient) async throws -> Consultation.TriageLevel {
        isProcessing = true
        defer { isProcessing = false }
        
        let (triageLevel, _) = try await llmService.analyzeConsultation(consultation, patient: patient)
        return triageLevel
    }
    
    func generateTriageRecommendation(_ level: Consultation.TriageLevel) -> String {
        switch level {
        case .critical:
            return "⚠️ 紧急：患者情况危急，建议立即拨打急救电话并前往最近的急诊室。保持患者平躺，给予吸氧监护。"
        case .high:
            return "🔴 高风险：建议24小时内前往心内科急诊就诊。密切监测生命体征，避免剧烈活动。"
        case .medium:
            return "🟡 中等风险：建议1-3天内到心内科门诊就诊。记录症状发作频率和诱因。"
        case .low:
            return "🟢 低风险：建议1-2周内到心内科常规门诊就诊。保持健康生活方式。"
        }
    }
}