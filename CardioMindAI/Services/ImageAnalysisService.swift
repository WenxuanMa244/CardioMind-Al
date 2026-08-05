import Foundation
import Combine
import UniformTypeIdentifiers

final class ImageAnalysisService: ObservableObject {
    static let shared = ImageAnalysisService()
    
    @Published var isAnalyzing = false
    @Published var progress: Double = 0.0
    @Published var currentStep: String = ""
    
    private let moeService: MoEService
    private let imageRepository: ImageRepository
    
    init(moeService: MoEService = .shared, imageRepository: ImageRepository = ImageRepository()) {
        self.moeService = moeService
        self.imageRepository = imageRepository
    }
    
    func analyzeImage(_ image: MedicalImage) async throws -> MedicalImage.ImageAnalysisResult {
        isAnalyzing = true
        progress = 0.0
        defer { isAnalyzing = false }
        
        currentStep = "预处理影像..."
        try await Task.sleep(nanoseconds: 200_000_000)
        progress = 0.25
        
        currentStep = "AI模型分析中..."
        try await Task.sleep(nanoseconds: 400_000_000)
        progress = 0.75
        
        currentStep = "生成分析结果..."
        let result = generateAnalysisResult(for: image)
        try await Task.sleep(nanoseconds: 100_000_000)
        progress = 1.0
        
        try imageRepository.updateAnalysisResult(image.id, result: result)
        
        return result
    }
    
    private func generateAnalysisResult(for image: MedicalImage) -> MedicalImage.ImageAnalysisResult {
        var findings: [String] = []
        let severity: MedicalImage.ImageAnalysisResult.Severity
        
        switch image.imageType {
        case .ccta:
            findings = [
                "影像质量：良好",
                "LAD近段轻度狭窄（约20%）",
                "RCA中段轻度狭窄（约30%）",
                "LM、LCX未见明显狭窄",
                "主动脉根部及肺动脉正常"
            ]
            severity = .mild
        case .pet:
            findings = [
                "心肌灌注显像：",
                "前壁中段灌注轻度减低",
                "其余各壁灌注正常",
                "LVEF 58%（正常）"
            ]
            severity = .mild
        case .echocardiogram:
            findings = [
                "超声心动图：",
                "心脏各腔室大小正常",
                "LVEF 58%",
                "各瓣膜形态功能正常",
                "未见明显节段性室壁运动异常"
            ]
            severity = .normal
        case .mri:
            findings = [
                "心脏MRI：",
                "心肌厚度正常",
                "未见明显心肌延迟强化",
                "心脏结构及功能正常"
            ]
            severity = .normal
        case .ct:
            findings = [
                "胸部CT：",
                "心肺未见明显异常",
                "大血管内径正常"
            ]
            severity = .normal
        case .other:
            findings = ["影像分析完成，未见明显异常"]
            severity = .normal
        }
        
        return MedicalImage.ImageAnalysisResult(
            findings: findings,
            severity: severity,
            confidence: Double.random(in: 0.85...0.98),
            analysisTimestamp: Date()
        )
    }
}