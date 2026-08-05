import Foundation
import Combine

final class ReportService: ObservableObject {
    static let shared = ReportService()
    
    private let reportRepository: ReportRepository
    private let dualModelEngine: DualModelEngine
    
    init(reportRepository: ReportRepository = ReportRepository(),
         dualModelEngine: DualModelEngine = .shared) {
        self.reportRepository = reportRepository
        self.dualModelEngine = dualModelEngine
    }
    
    func generateReport(consultation: Consultation, images: [MedicalImage], patient: Patient) async throws -> DiagnosticReport {
        let report = try await dualModelEngine.analyze(consultation, images: images, patient: patient)
        try reportRepository.create(report)
        return report
    }
    
    func fetchReports(for patient: Patient) throws -> [DiagnosticReport] {
        return try reportRepository.fetchByPatient(patient.id)
    }
    
    func formatReportAsText(_ report: DiagnosticReport, patient: Patient) -> String {
        var text = "=== CardioMind AI 诊断报告 ===\n\n"
        text += "患者姓名：\(patient.name)\n"
        text += "性别：\(patient.gender.rawValue)\n"
        text += "年龄：\(patient.age)岁\n"
        text += "报告时间：\(report.generatedAt.formattedString())\n\n"
        text += "--- 诊断结论 ---\n"
        text += "\(report.diagnosis)\n\n"
        text += "--- 风险等级 ---\n"
        text += "\(report.riskLevel.rawValue) (置信度：\(Int(report.confidence * 100))%)\n\n"
        text += "--- 心脏指标 ---\n"
        if let ef = report.cardiacMetrics.ejectionFraction {
            text += "射血分数：\(Int(ef))%\n"
        }
        if let hr = report.cardiacMetrics.heartRate {
            text += "心率：\(Int(hr))次/分\n"
        }
        if !report.cardiacMetrics.coronaryArteryStatus.isEmpty {
            text += "冠脉状态：\(report.cardiacMetrics.coronaryArteryStatus.joined(separator: "、"))\n"
        }
        text += "\n--- 建议 ---\n"
        for (index, rec) in report.recommendations.enumerated() {
            text += "\(index + 1). \(rec)\n"
        }
        if !report.medications.isEmpty {
            text += "\n--- 用药建议 ---\n"
            for (index, med) in report.medications.enumerated() {
                text += "\(index + 1). \(med)\n"
            }
        }
        if !report.followUpPlan.isEmpty {
            text += "\n--- 随访计划 ---\n\(report.followUpPlan)\n"
        }
        return text
    }
}