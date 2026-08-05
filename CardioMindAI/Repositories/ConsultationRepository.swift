import Foundation
import SQLite3

final class ConsultationRepository {
    private let db: DatabaseManager
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    
    init(databaseManager: DatabaseManager = .shared) {
        self.db = databaseManager
    }
    
    func create(_ consultation: Consultation) throws {
        let sql = """
        INSERT INTO consultations (id, patient_id, chief_complaint, symptoms, duration, severity,
                                  urgency, ai_triage_level, ai_recommendations, created_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        let symptomsData = try encoder.encode(consultation.symptoms)
        let symptomsStr = String(data: symptomsData, encoding: .utf8) ?? "[]"
        let createdAtStr = ISO8601DateFormatter().string(from: consultation.createdAt)
        
        sqlite3_bind_text(stmt, 1, consultation.id.uuidString, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 2, consultation.patientId.uuidString, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 3, consultation.chiefComplaint, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 4, symptomsStr, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 5, consultation.duration, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 6, consultation.severity.rawValue, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 7, consultation.urgency.rawValue, -1, SQLITE_TRANSIENT)
        if let triage = consultation.aiTriageLevel {
            sqlite3_bind_text(stmt, 8, triage.rawValue, -1, SQLITE_TRANSIENT)
        } else {
            sqlite3_bind_null(stmt, 8)
        }
        if let recs = consultation.aiRecommendations {
            sqlite3_bind_text(stmt, 9, recs, -1, SQLITE_TRANSIENT)
        } else {
            sqlite3_bind_null(stmt, 9)
        }
        sqlite3_bind_text(stmt, 10, createdAtStr, -1, SQLITE_TRANSIENT)
        
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw DatabaseError.queryFailed(message: String(cString: sqlite3_errmsg(OpaquePointer(bitPattern: 0))))
        }
    }
    
    func fetchByPatient(_ patientId: UUID) throws -> [Consultation] {
        let sql = "SELECT * FROM consultations WHERE patient_id = ? ORDER BY created_at DESC;"
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        sqlite3_bind_text(stmt, 1, patientId.uuidString, -1, SQLITE_TRANSIENT)
        
        var consultations: [Consultation] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let consultation = consultationFromStatement(stmt!) {
                consultations.append(consultation)
            }
        }
        return consultations
    }
    
    func fetchById(_ id: UUID) throws -> Consultation? {
        let sql = "SELECT * FROM consultations WHERE id = ?;"
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        sqlite3_bind_text(stmt, 1, id.uuidString, -1, SQLITE_TRANSIENT)
        
        if sqlite3_step(stmt) == SQLITE_ROW {
            return consultationFromStatement(stmt!)
        }
        return nil
    }
    
    func fetchRecent(limit: Int = 20) throws -> [Consultation] {
        let sql = "SELECT * FROM consultations ORDER BY created_at DESC LIMIT ?;"
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        sqlite3_bind_int(stmt, 1, Int32(limit))
        
        var consultations: [Consultation] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let consultation = consultationFromStatement(stmt!) {
                consultations.append(consultation)
            }
        }
        return consultations
    }
    
    func updateTriage(_ id: UUID, level: Consultation.TriageLevel, recommendations: String) throws {
        let sql = "UPDATE consultations SET ai_triage_level=?, ai_recommendations=? WHERE id=?;"
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        sqlite3_bind_text(stmt, 1, level.rawValue, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 2, recommendations, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 3, id.uuidString, -1, SQLITE_TRANSIENT)
        
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw DatabaseError.queryFailed(message: "更新分诊失败")
        }
    }
    
    func delete(_ id: UUID) throws {
        let sql = "DELETE FROM consultations WHERE id = ?;"
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        sqlite3_bind_text(stmt, 1, id.uuidString, -1, SQLITE_TRANSIENT)
        
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw DatabaseError.queryFailed(message: "删除失败")
        }
    }
    
    private func consultationFromStatement(_ stmt: OpaquePointer) -> Consultation? {
        guard let idStr = sqlite3_column_text(stmt, 0),
              let patientIdStr = sqlite3_column_text(stmt, 1),
              let chiefComplaintStr = sqlite3_column_text(stmt, 2),
              let symptomsStr = sqlite3_column_text(stmt, 3),
              let severityStr = sqlite3_column_text(stmt, 5),
              let urgencyStr = sqlite3_column_text(stmt, 6),
              let createdAtStr = sqlite3_column_text(stmt, 9) else {
            return nil
        }
        
        let id = UUID(uuidString: String(cString: idStr))!
        let patientId = UUID(uuidString: String(cString: patientIdStr))!
        let chiefComplaint = String(cString: chiefComplaintStr)
        let symptomsData = String(cString: symptomsStr).data(using: .utf8) ?? Data()
        let symptoms = (try? decoder.decode([Consultation.Symptom].self, from: symptomsData)) ?? []
        let duration = sqlite3_column_text(stmt, 4).map { String(cString: $0) } ?? ""
        let severity = Consultation.Severity(rawValue: String(cString: severityStr)) ?? .none
        let urgency = Consultation.UrgencyLevel(rawValue: String(cString: urgencyStr)) ?? .routine
        let triageRaw = sqlite3_column_text(stmt, 7).map { String(cString: $0) }
        let triage = triageRaw.flatMap { Consultation.TriageLevel(rawValue: $0) }
        let recommendations = sqlite3_column_text(stmt, 8).map { String(cString: $0) }
        let createdAt = ISO8601DateFormatter().date(from: String(cString: createdAtStr)) ?? Date()
        
        return Consultation(id: id, patientId: patientId, chiefComplaint: chiefComplaint,
                           symptoms: symptoms, duration: duration, severity: severity,
                           urgency: urgency, aiTriageLevel: triage,
                           aiRecommendations: recommendations, createdAt: createdAt)
    }
}