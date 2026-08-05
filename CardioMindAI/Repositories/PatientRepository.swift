import Foundation
import SQLite3

final class PatientRepository {
    private let db: DatabaseManager
    
    init(databaseManager: DatabaseManager = .shared) {
        self.db = databaseManager
    }
    
    func create(_ patient: Patient) throws {
        let sql = """
        INSERT INTO patients (id, name, gender, birth_date, blood_type, height_cm, weight_kg,
                             medical_history, family_history, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        let birthDateStr = ISO8601DateFormatter().string(from: patient.birthDate)
        let createdAtStr = ISO8601DateFormatter().string(from: patient.createdAt)
        let updatedAtStr = ISO8601DateFormatter().string(from: patient.updatedAt)
        
        sqlite3_bind_text(stmt, 1, patient.id.uuidString, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 2, patient.name, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 3, patient.gender.rawValue, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 4, birthDateStr, -1, SQLITE_TRANSIENT)
        if let bloodType = patient.bloodType {
            sqlite3_bind_text(stmt, 5, bloodType.rawValue, -1, SQLITE_TRANSIENT)
        } else {
            sqlite3_bind_null(stmt, 5)
        }
        if let height = patient.heightCm {
            sqlite3_bind_double(stmt, 6, height)
        } else {
            sqlite3_bind_null(stmt, 6)
        }
        if let weight = patient.weightKg {
            sqlite3_bind_double(stmt, 7, weight)
        } else {
            sqlite3_bind_null(stmt, 7)
        }
        sqlite3_bind_text(stmt, 8, patient.medicalHistory, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 9, patient.familyHistory, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 10, createdAtStr, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 11, updatedAtStr, -1, SQLITE_TRANSIENT)
        
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw DatabaseError.queryFailed(message: String(cString: sqlite3_errmsg(OpaquePointer(bitPattern: 0))))
        }
    }
    
    func fetchAll() throws -> [Patient] {
        let sql = "SELECT * FROM patients ORDER BY created_at DESC;"
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        var patients: [Patient] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let patient = patientFromStatement(stmt!) {
                patients.append(patient)
            }
        }
        return patients
    }
    
    func fetchById(_ id: UUID) throws -> Patient? {
        let sql = "SELECT * FROM patients WHERE id = ?;"
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        sqlite3_bind_text(stmt, 1, id.uuidString, -1, SQLITE_TRANSIENT)
        
        if sqlite3_step(stmt) == SQLITE_ROW {
            return patientFromStatement(stmt!)
        }
        return nil
    }
    
    func update(_ patient: Patient) throws {
        let sql = """
        UPDATE patients SET name=?, gender=?, birth_date=?, blood_type=?, height_cm=?, weight_kg=?,
                           medical_history=?, family_history=?, updated_at=? WHERE id=?;
        """
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        let birthDateStr = ISO8601DateFormatter().string(from: patient.birthDate)
        let updatedAtStr = ISO8601DateFormatter().string(from: Date())
        
        sqlite3_bind_text(stmt, 1, patient.name, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 2, patient.gender.rawValue, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 3, birthDateStr, -1, SQLITE_TRANSIENT)
        if let bloodType = patient.bloodType {
            sqlite3_bind_text(stmt, 4, bloodType.rawValue, -1, SQLITE_TRANSIENT)
        } else {
            sqlite3_bind_null(stmt, 4)
        }
        if let height = patient.heightCm {
            sqlite3_bind_double(stmt, 5, height)
        } else {
            sqlite3_bind_null(stmt, 5)
        }
        if let weight = patient.weightKg {
            sqlite3_bind_double(stmt, 6, weight)
        } else {
            sqlite3_bind_null(stmt, 6)
        }
        sqlite3_bind_text(stmt, 7, patient.medicalHistory, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 8, patient.familyHistory, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 9, updatedAtStr, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 10, patient.id.uuidString, -1, SQLITE_TRANSIENT)
        
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw DatabaseError.queryFailed(message: "更新失败")
        }
    }
    
    func delete(_ id: UUID) throws {
        let sql = "DELETE FROM patients WHERE id = ?;"
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        sqlite3_bind_text(stmt, 1, id.uuidString, -1, SQLITE_TRANSIENT)
        
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw DatabaseError.queryFailed(message: "删除失败")
        }
    }
    
    func searchByName(_ name: String) throws -> [Patient] {
        let sql = "SELECT * FROM patients WHERE name LIKE ? ORDER BY created_at DESC;"
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        sqlite3_bind_text(stmt, 1, "%\(name)%", -1, SQLITE_TRANSIENT)
        
        var patients: [Patient] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let patient = patientFromStatement(stmt!) {
                patients.append(patient)
            }
        }
        return patients
    }
    
    private func patientFromStatement(_ stmt: OpaquePointer) -> Patient? {
        guard let idStr = sqlite3_column_text(stmt, 0),
              let nameStr = sqlite3_column_text(stmt, 1),
              let genderStr = sqlite3_column_text(stmt, 2),
              let birthDateStr = sqlite3_column_text(stmt, 3),
              let createdAtStr = sqlite3_column_text(stmt, 9),
              let updatedAtStr = sqlite3_column_text(stmt, 10) else {
            return nil
        }
        
        let id = UUID(uuidString: String(cString: idStr))!
        let name = String(cString: nameStr)
        let gender = Patient.Gender(rawValue: String(cString: genderStr)) ?? .male
        let birthDate = ISO8601DateFormatter().date(from: String(cString: birthDateStr)) ?? Date()
        
        let bloodTypeRaw = sqlite3_column_text(stmt, 4).map { String(cString: $0) }
        let bloodType = bloodTypeRaw.flatMap { Patient.BloodType(rawValue: $0) }
        
        let height = sqlite3_column_type(stmt, 5) == SQLITE_NULL ? nil : sqlite3_column_double(stmt, 5)
        let weight = sqlite3_column_type(stmt, 6) == SQLITE_NULL ? nil : sqlite3_column_double(stmt, 6)
        
        let medicalHistory = sqlite3_column_text(stmt, 7).map { String(cString: $0) } ?? ""
        let familyHistory = sqlite3_column_text(stmt, 8).map { String(cString: $0) } ?? ""
        let createdAt = ISO8601DateFormatter().date(from: String(cString: createdAtStr)) ?? Date()
        let updatedAt = ISO8601DateFormatter().date(from: String(cString: updatedAtStr)) ?? Date()
        
        return Patient(id: id, name: name, gender: gender, birthDate: birthDate,
                       bloodType: bloodType, heightCm: height, weightKg: weight,
                       medicalHistory: medicalHistory, familyHistory: familyHistory,
                       createdAt: createdAt, updatedAt: updatedAt)
    }
}