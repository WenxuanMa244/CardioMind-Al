import Foundation
import SQLite3

final class ReportRepository {
    private let db: DatabaseManager
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    
    init(databaseManager: DatabaseManager = .shared) {
        self.db = databaseManager
    }
    
    func create(_ report: DiagnosticReport) throws {
        let sql = """
        INSERT INTO diagnostic_reports (id, patient_id, consultation_id, report_type, diagnosis,
                                        confidence, risk_level, cardiac_metrics, recommendations,
                                        medications, follow_up_plan, generated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        let metricsData = try encoder.encode(report.cardiacMetrics)
        let metricsStr = String(data: metricsData, encoding: .utf8) ?? "{}"
        let recsData = try encoder.encode(report.recommendations)
        let recsStr = String(data: recsData, encoding: .utf8) ?? "[]"
        let medsData = try encoder.encode(report.medications)
        let medsStr = String(data: medsData, encoding: .utf8) ?? "[]"
        let generatedAtStr = ISO8601DateFormatter().string(from: report.generatedAt)
        
        sqlite3_bind_text(stmt, 1, report.id.uuidString, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 2, report.patientId.uuidString, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 3, report.consultationId.uuidString, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 4, report.reportType.rawValue, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 5, report.diagnosis, -1, SQLITE_TRANSIENT)
        sqlite3_bind_double(stmt, 6, report.confidence)
        sqlite3_bind_text(stmt, 7, report.riskLevel.rawValue, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 8, metricsStr, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 9, recsStr, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 10, medsStr, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 11, report.followUpPlan, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 12, generatedAtStr, -1, SQLITE_TRANSIENT)
        
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw DatabaseError.queryFailed(message: "保存报告失败")
        }
    }
    
    func fetchByPatient(_ patientId: UUID) throws -> [DiagnosticReport] {
        let sql = "SELECT * FROM diagnostic_reports WHERE patient_id = ? ORDER BY generated_at DESC;"
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        sqlite3_bind_text(stmt, 1, patientId.uuidString, -1, SQLITE_TRANSIENT)
        
        var reports: [DiagnosticReport] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let report = reportFromStatement(stmt!) {
                reports.append(report)
            }
        }
        return reports
    }
    
    func fetchByConsultation(_ consultationId: UUID) throws -> DiagnosticReport? {
        let sql = "SELECT * FROM diagnostic_reports WHERE consultation_id = ? ORDER BY generated_at DESC LIMIT 1;"
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        sqlite3_bind_text(stmt, 1, consultationId.uuidString, -1, SQLITE_TRANSIENT)
        
        if sqlite3_step(stmt) == SQLITE_ROW {
            return reportFromStatement(stmt!)
        }
        return nil
    }
    
    func fetchRecent(limit: Int = 10) throws -> [DiagnosticReport] {
        let sql = "SELECT * FROM diagnostic_reports ORDER BY generated_at DESC LIMIT ?;"
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        sqlite3_bind_int(stmt, 1, Int32(limit))
        
        var reports: [DiagnosticReport] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let report = reportFromStatement(stmt!) {
                reports.append(report)
            }
        }
        return reports
    }
    
    func delete(_ id: UUID) throws {
        let sql = "DELETE FROM diagnostic_reports WHERE id = ?;"
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        sqlite3_bind_text(stmt, 1, id.uuidString, -1, SQLITE_TRANSIENT)
        
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw DatabaseError.queryFailed(message: "删除报告失败")
        }
    }
    
    func fetchStats() throws -> DashboardStats {
        let db = DatabaseManager.shared
        let patientsCount = try scalarQuery("SELECT COUNT(*) FROM patients;") as? Int ?? 0
        let todayStr = ISO8601DateFormatter().string(from: Calendar.current.startOfDay(for: Date()))
        let todayConsultations = try scalarQuery("SELECT COUNT(*) FROM consultations WHERE created_at >= '\(todayStr)';") as? Int ?? 0
        let pendingAnalysis = try scalarQuery("SELECT COUNT(*) FROM medical_images WHERE ai_analysis_completed = 0;") as? Int ?? 0
        let criticalReports = try scalarQuery("SELECT COUNT(*) FROM diagnostic_reports WHERE risk_level = 'critical';") as? Int ?? 0
        
        return DashboardStats(
            totalPatients: patientsCount,
            todayConsultations: todayConsultations,
            pendingAnalyses: pendingAnalysis,
            criticalCases: criticalReports,
            averageAnalysisTimeMinutes: 3.5
        )
    }
    
    private func scalarQuery(_ sql: String) throws -> Any? {
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        if sqlite3_step(stmt) == SQLITE_ROW {
            return sqlite3_column_int(stmt, 0)
        }
        return nil
    }
    
    private func reportFromStatement(_ stmt: OpaquePointer) -> DiagnosticReport? {
        guard let idStr = sqlite3_column_text(stmt, 0),
              let patientIdStr = sqlite3_column_text(stmt, 1),
              let consultationIdStr = sqlite3_column_text(stmt, 2),
              let reportTypeStr = sqlite3_column_text(stmt, 3),
              let diagnosisStr = sqlite3_column_text(stmt, 4),
              let riskLevelStr = sqlite3_column_text(stmt, 6),
              let metricsStr = sqlite3_column_text(stmt, 7),
              let recsStr = sqlite3_column_text(stmt, 8),
              let medsStr = sqlite3_column_text(stmt, 9),
              let followUpStr = sqlite3_column_text(stmt, 10),
              let generatedAtStr = sqlite3_column_text(stmt, 11) else {
            return nil
        }
        
        let id = UUID(uuidString: String(cString: idStr))!
        let patientId = UUID(uuidString: String(cString: patientIdStr))!
        let consultationId = UUID(uuidString: String(cString: consultationIdStr))!
        let reportType = DiagnosticReport.ReportType(rawValue: String(cString: reportTypeStr)) ?? .comprehensive
        let diagnosis = String(cString: diagnosisStr)
        let confidence = sqlite3_column_double(stmt, 5)
        let riskLevel = DiagnosticReport.RiskLevel(rawValue: String(cString: riskLevelStr)) ?? .low
        
        let metricsData = String(cString: metricsStr).data(using: .utf8) ?? Data()
        let cardiacMetrics = (try? decoder.decode(DiagnosticReport.CardiacMetrics.self, from: metricsData)) ?? DiagnosticReport.CardiacMetrics()
        
        let recsData = String(cString: recsStr).data(using: .utf8) ?? Data()
        let recommendations = (try? decoder.decode([String].self, from: recsData)) ?? []
        
        let medsData = String(cString: medsStr).data(using: .utf8) ?? Data()
        let medications = (try? decoder.decode([String].self, from: medsData)) ?? []
        
        let followUpPlan = String(cString: followUpStr)
        let generatedAt = ISO8601DateFormatter().date(from: String(cString: generatedAtStr)) ?? Date()
        
        return DiagnosticReport(id: id, patientId: patientId, consultationId: consultationId,
                               reportType: reportType, diagnosis: diagnosis,
                               confidence: confidence, riskLevel: riskLevel,
                               cardiacMetrics: cardiacMetrics, recommendations: recommendations,
                               medications: medications, followUpPlan: followUpPlan,
                               generatedAt: generatedAt)
    }
}