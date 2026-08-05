import Foundation
import Combine

@MainActor
final class ReportViewModel: ObservableObject {
    @Published var report: DiagnosticReport
    @Published var patient: Patient
    @Published var shareText: String = ""
    @Published var showShareSheet = false
    
    private let reportService: ReportService
    
    init(report: DiagnosticReport, patient: Patient,
         reportService: ReportService = .shared) {
        self.report = report
        self.patient = patient
        self.reportService = reportService
        self.shareText = reportService.formatReportAsText(report, patient: patient)
    }
    
    var riskLevelColor: String {
        report.riskLevel.colorName
    }
    
    var formattedDate: String {
        report.generatedAt.formattedString()
    }
    
    var confidencePercentage: Int {
        Int(report.confidence * 100)
    }
    
    var cardiacMetricsSummary: [(String, String)] {
        var metrics: [(String, String)] = []
        if let ef = report.cardiacMetrics.ejectionFraction {
            metrics.append(("射血分数", "\(Int(ef))%"))
        }
        if let hr = report.cardiacMetrics.heartRate {
            metrics.append(("心率", "\(Int(hr))次/分"))
        }
        if let co = report.cardiacMetrics.cardiacOutput {
            metrics.append(("心输出量", String(format: "%.1f L/min", co)))
        }
        if let ws = report.cardiacMetrics.wallThickness {
            metrics.append(("室壁厚度", String(format: "%.1f mm", ws)))
        }
        if let lvm = report.cardiacMetrics.leftVentricleMass {
            metrics.append(("左室质量", String(format: "%.0f g", lvm)))
        }
        if let ps = report.cardiacMetrics.perfusionScore {
            metrics.append(("灌注评分", String(format: "%.0f/100", ps)))
        }
        return metrics
    }
    
    func shareReport() {
        showShareSheet = true
    }
    
    func refreshReport() {
        shareText = reportService.formatReportAsText(report, patient: patient)
    }
}
