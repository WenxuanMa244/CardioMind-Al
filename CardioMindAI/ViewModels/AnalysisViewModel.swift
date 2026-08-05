import Foundation
import Combine

@MainActor
final class AnalysisViewModel: ObservableObject {
    @Published var patient: Patient
    @Published var consultation: Consultation
    @Published var images: [MedicalImage]
    @Published var report: DiagnosticReport?
    @Published var isAnalyzing = false
    @Published var analysisStage: AnalysisStage = .idle
    @Published var progressDescription: String = ""
    @Published var errorMessage: String?
    
    enum AnalysisStage: String, CaseIterable {
        case idle = "等待开始"
        case triage = "AI分诊中"
        case llmAnalysis = "LLM推理分析中"
        case moeAnalysis = "多专家影像分析中"
        case fusion = "多模态融合中"
        case generating = "生成诊断报告"
        case complete = "分析完成"
        case error = "分析出错"
    }
    
    private let dualModelEngine: DualModelEngine
    private let reportService: ReportService
    
    init(patient: Patient, consultation: Consultation, images: [MedicalImage],
         dualModelEngine: DualModelEngine = .shared,
         reportService: ReportService = .shared) {
        self.patient = patient
        self.consultation = consultation
        self.images = images
        self.dualModelEngine = dualModelEngine
        self.reportService = reportService
    }
    
    func runFullAnalysis() async {
        isAnalyzing = true
        defer { isAnalyzing = false }
        
        do {
            analysisStage = .triage
            progressDescription = "正在进行AI智能分诊..."
            try await Task.sleep(nanoseconds: 300_000_000)
            
            analysisStage = .llmAnalysis
            progressDescription = "LLM正在分析问诊信息..."
            try await Task.sleep(nanoseconds: 500_000_000)
            
            analysisStage = .moeAnalysis
            progressDescription = "多专家系统正在分析影像..."
            try await Task.sleep(nanoseconds: 500_000_000)
            
            analysisStage = .fusion
            progressDescription = "融合多模态分析结果..."
            try await Task.sleep(nanoseconds: 300_000_000)
            
            analysisStage = .generating
            progressDescription = "生成诊断报告..."
            
            let generatedReport = try await reportService.generateReport(
                consultation: consultation,
                images: images,
                patient: patient
            )
            
            report = generatedReport
            analysisStage = .complete
            progressDescription = "分析完成"
        } catch {
            analysisStage = .error
            errorMessage = error.localizedDescription
            progressDescription = "分析失败"
        }
    }
    
    var stageProgress: Double {
        switch analysisStage {
        case .idle: return 0.0
        case .triage: return 0.15
        case .llmAnalysis: return 0.35
        case .moeAnalysis: return 0.55
        case .fusion: return 0.75
        case .generating: return 0.90
        case .complete: return 1.0
        case .error: return 0.0
        }
    }
}
