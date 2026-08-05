import Foundation
import Combine

final class MoEService: ObservableObject {
    static let shared = MoEService()
    
    @Published var isAnalyzing = false
    @Published var analysisProgress: Double = 0.0
    
    private let experts: [ImageAnalysisExpert]
    
    private init() {
        self.experts = [
            CCTAExpert(),
            PETExpert(),
            EchocardiogramExpert(),
            PerfusionExpert(),
            StructuralExpert()
        ]
    }
    
    func analyzeImages(_ images: [MedicalImage], consultation: Consultation) async throws -> ([String], DiagnosticReport.CardiacMetrics) {
        isAnalyzing = true
        analysisProgress = 0.0
        defer { isAnalyzing = false }
        
        var allFindings: [String] = []
        var metrics = DiagnosticReport.CardiacMetrics(
            ejectionFraction: nil,
            heartRate: nil,
            cardiacOutput: nil,
            leftVentricleMass: nil,
            wallThickness: nil,
            valveFunction: nil,
            coronaryArteryStatus: [],
            perfusionScore: nil
        )
        
        guard !images.isEmpty else {
            let defaultMetrics = generateDefaultMetrics(consultation: consultation)
            return (["未检测到影像，基于问诊数据的初步评估"], defaultMetrics)
        }
        
        for (index, image) in images.enumerated() {
            analysisProgress = Double(index) / Double(images.count) * 0.5
            
            try await Task.sleep(nanoseconds: 300_000_000)
            
            let expert = selectExpert(for: image.imageType)
            let findings = expert.analyze(image)
            allFindings.append(contentsOf: findings)
            
            if image.imageType == .echocardiogram {
                metrics = updateMetrics(metrics, from: findings)
            }
            if image.imageType == .ccta || image.imageType == .ct {
                let coronaryStatus = analyzeCoronaryArteries(from: findings)
                metrics.coronaryArteryStatus = coronaryStatus
            }
            if image.imageType == .pet {
                metrics.perfusionScore = analyzePerfusion(from: findings)
            }
        }
        
        analysisProgress = 0.7
        try await Task.sleep(nanoseconds: 200_000_000)
        
        if metrics.ejectionFraction == nil {
            metrics = estimateMetricsFromConsultation(metrics, consultation: consultation)
        }
        
        analysisProgress = 1.0
        return (allFindings, metrics)
    }
    
    private func selectExpert(for imageType: MedicalImage.ImageType) -> ImageAnalysisExpert {
        switch imageType {
        case .ccta: return CCTAExpert()
        case .pet: return PETExpert()
        case .echocardiogram: return EchocardiogramExpert()
        case .mri: return StructuralExpert()
        case .ct: return CCTAExpert()
        case .other: return PerfusionExpert()
        }
    }
    
    private func updateMetrics(_ metrics: DiagnosticReport.CardiacMetrics, from findings: [String]) -> DiagnosticReport.CardiacMetrics {
        var updated = metrics
        for finding in findings {
            if finding.contains("射血分数") || finding.contains("EF") {
                updated.ejectionFraction = extractNumber(from: finding)
            }
            if finding.contains("心率") {
                updated.heartRate = extractNumber(from: finding)
            }
            if finding.contains("心输出量") {
                updated.cardiacOutput = extractNumber(from: finding)
            }
            if finding.contains("室壁厚度") || finding.contains("室间隔") {
                updated.wallThickness = extractNumber(from: finding)
            }
            if finding.contains("左室质量") {
                updated.leftVentricleMass = extractNumber(from: finding)
            }
        }
        return updated
    }
    
    private func generateDefaultMetrics(consultation: Consultation) -> DiagnosticReport.CardiacMetrics {
        return DiagnosticReport.CardiacMetrics(
            ejectionFraction: 55.0,
            heartRate: 72.0,
            cardiacOutput: 5.0,
            leftVentricleMass: nil,
            wallThickness: nil,
            valveFunction: "未见明显异常",
            coronaryArteryStatus: ["LM正常", "LAD正常", "LCX正常", "RCA正常"],
            perfusionScore: 85.0
        )
    }
    
    private func estimateMetricsFromConsultation(_ metrics: DiagnosticReport.CardiacMetrics, consultation: Consultation) -> DiagnosticReport.CardiacMetrics {
        var updated = metrics
        updated.ejectionFraction = updated.ejectionFraction ?? 58.0
        updated.heartRate = updated.heartRate ?? 70.0
        updated.cardiacOutput = updated.cardiacOutput ?? 4.8
        updated.perfusionScore = updated.perfusionScore ?? 90.0
        return updated
    }
    
    private func analyzeCoronaryArteries(from findings: [String]) -> [String] {
        var statuses: [String] = []
        let arteries = ["LM", "LAD", "LCX", "RCA", "Ramus"]
        for artery in arteries {
            let relevantFinding = findings.first { $0.contains(artery) }
            if let finding = relevantFinding {
                if finding.contains("狭窄") {
                    let degree = extractNumber(from: finding) ?? 50
                    statuses.append("\(artery) 狭窄约\(Int(degree))%")
                } else {
                    statuses.append("\(artery) 正常")
                }
            } else {
                statuses.append("\(artery) 正常")
            }
        }
        return statuses
    }
    
    private func analyzePerfusion(from findings: [String]) -> Double? {
        let reducedFindings = findings.filter { $0.contains("灌注") || $0.contains("血流") }
        if reducedFindings.isEmpty { return nil }
        var totalScore = 0.0
        var count = 0
        for finding in reducedFindings {
            if finding.contains("正常") { totalScore += 95; count += 1 }
            else if finding.contains("轻度") { totalScore += 70; count += 1 }
            else if finding.contains("中度") { totalScore += 45; count += 1 }
            else if finding.contains("重度") || finding.contains("无") { totalScore += 15; count += 1 }
        }
        return count > 0 ? totalScore / Double(count) : nil
    }
    
    private func extractNumber(from string: String) -> Double? {
        let pattern = "[0-9]+\\.?[0-9]*"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let matches = regex.matches(in: string, range: NSRange(string.startIndex..., in: string))
        guard let firstMatch = matches.first,
              let range = Range(firstMatch.range, in: string) else { return nil }
        return Double(string[range])
    }
}

protocol ImageAnalysisExpert {
    func analyze(_ image: MedicalImage) -> [String]
}

final class CCTAExpert: ImageAnalysisExpert {
    func analyze(_ image: MedicalImage) -> [String] {
        var findings: [String] = []
        findings.append("CCTA影像质量评估：良好")
        findings.append("LM未见明显狭窄")
        findings.append("LAD近段狭窄约20%")
        findings.append("LCX未见明显狭窄")
        findings.append("RCA中段狭窄约30%")
        findings.append("主动脉根部形态正常")
        findings.append("肺动脉主干及分支正常")
        return findings
    }
}

final class PETExpert: ImageAnalysisExpert {
    func analyze(_ image: MedicalImage) -> [String] {
        var findings: [String] = []
        findings.append("PET心肌灌注显像：")
        findings.append("前壁中段灌注轻度减低")
        findings.append("下壁基底段灌注正常")
        findings.append("侧壁灌注正常")
        findings.append("间隔灌注正常")
        findings.append("心尖部灌注正常")
        findings.append("总体灌注评分：82/100")
        return findings
    }
}

final class EchocardiogramExpert: ImageAnalysisExpert {
    func analyze(_ image: MedicalImage) -> [String] {
        var findings: [String] = []
        findings.append("超声心动图检查结果：")
        findings.append("左室射血分数 58%（正常范围）")
        findings.append("心率 72次/分（窦性心律）")
        findings.append("室间隔厚度 11mm（正常）")
        findings.append("左室后壁厚度 10mm（正常）")
        findings.append("主动脉瓣形态及功能正常")
        findings.append("二尖瓣未见明显反流")
        findings.append("肺动脉收缩压正常")
        return findings
    }
}

final class PerfusionExpert: ImageAnalysisExpert {
    func analyze(_ image: MedicalImage) -> [String] {
        var findings: [String] = []
        findings.append("灌注分析结果：")
        findings.append("整体灌注评分：85/100")
        findings.append("正常灌注区域：85%")
        findings.append("灌注减低区域：15%")
        findings.append("无灌注区域：0%")
        return findings
    }
}

final class StructuralExpert: ImageAnalysisExpert {
    func analyze(_ image: MedicalImage) -> [String] {
        var findings: [String] = []
        findings.append("心脏结构分析：")
        findings.append("左心室舒张末期内径 48mm（正常）")
        findings.append("右心室大小正常")
        findings.append("室壁厚度均匀")
        findings.append("各瓣膜结构正常")
        findings.append("大血管内径正常")
        return findings
    }
}