import Foundation

struct DiagnosticReport: Identifiable, Codable {
    var id: UUID
    var patientId: UUID
    var consultationId: UUID
    var reportType: ReportType
    var diagnosis: String
    var confidence: Double
    var riskLevel: RiskLevel
    var cardiacMetrics: CardiacMetrics
    var recommendations: [String]
    var medications: [String]
    var followUpPlan: String
    var generatedAt: Date
    
    var cardiacMetricsSummary: [(String, String)] {
        var metrics: [(String, String)] = []
        if let ef = cardiacMetrics.ejectionFraction {
            metrics.append(("射血分数", "\(Int(ef))%"))
        }
        if let hr = cardiacMetrics.heartRate {
            metrics.append(("心率", "\(Int(hr))次/分"))
        }
        if let co = cardiacMetrics.cardiacOutput {
            metrics.append(("心输出量", String(format: "%.1f L/min", co)))
        }
        if let ws = cardiacMetrics.wallThickness {
            metrics.append(("室壁厚度", String(format: "%.1f mm", ws)))
        }
        if let lvm = cardiacMetrics.leftVentricleMass {
            metrics.append(("左室质量", String(format: "%.0f g", lvm)))
        }
        if let ps = cardiacMetrics.perfusionScore {
            metrics.append(("灌注评分", String(format: "%.0f/100", ps)))
        }
        return metrics
    }
    
    enum ReportType: String, Codable {
        case initial = "初步诊断"
        case comprehensive = "综合诊断"
        case followUp = "随访报告"
        case emergency = "急诊报告"
    }
    
    enum RiskLevel: String, Codable {
        case low = "低风险"
        case medium = "中风险"
        case high = "高风险"
        case critical = "危急"
        
        var colorName: String {
            switch self {
            case .low: return "success"
            case .medium: return "warning"
            case .high: return "danger"
            case .critical: return "danger"
            }
        }
    }
    
    struct CardiacMetrics: Codable {
        var ejectionFraction: Double?
        var heartRate: Double?
        var cardiacOutput: Double?
        var leftVentricleMass: Double?
        var wallThickness: Double?
        var valveFunction: String?
        var coronaryArteryStatus: [String]
        var perfusionScore: Double?
    }
    
    init(id: UUID = UUID(), patientId: UUID, consultationId: UUID,
         reportType: ReportType = .comprehensive, diagnosis: String,
         confidence: Double = 0.0, riskLevel: RiskLevel = .low,
         cardiacMetrics: CardiacMetrics = CardiacMetrics(),
         recommendations: [String] = [], medications: [String] = [],
         followUpPlan: String = "", generatedAt: Date = Date()) {
        self.id = id
        self.patientId = patientId
        self.consultationId = consultationId
        self.reportType = reportType
        self.diagnosis = diagnosis
        self.confidence = confidence
        self.riskLevel = riskLevel
        self.cardiacMetrics = cardiacMetrics
        self.recommendations = recommendations
        self.medications = medications
        self.followUpPlan = followUpPlan
        self.generatedAt = generatedAt
    }
}