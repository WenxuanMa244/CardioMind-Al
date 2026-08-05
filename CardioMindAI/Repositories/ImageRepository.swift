import Foundation
import SQLite3

final class ImageRepository {
    private let db: DatabaseManager
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    
    init(databaseManager: DatabaseManager = .shared) {
        self.db = databaseManager
    }
    
    func create(_ image: MedicalImage) throws {
        let sql = """
        INSERT INTO medical_images (id, patient_id, consultation_id, image_type, file_data,
                                   file_name, file_size_bytes, ai_analysis_completed,
                                   ai_analysis_result, uploaded_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        let uploadedAtStr = ISO8601DateFormatter().string(from: image.uploadedAt)
        
        sqlite3_bind_text(stmt, 1, image.id.uuidString, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 2, image.patientId.uuidString, -1, SQLITE_TRANSIENT)
        if let consultationId = image.consultationId {
            sqlite3_bind_text(stmt, 3, consultationId.uuidString, -1, SQLITE_TRANSIENT)
        } else {
            sqlite3_bind_null(stmt, 3)
        }
        sqlite3_bind_text(stmt, 4, image.imageType.rawValue, -1, SQLITE_TRANSIENT)
        if let fileData = image.fileData {
            sqlite3_bind_blob(stmt, 5, (fileData as NSData).bytes, Int32(fileData.count), SQLITE_TRANSIENT)
        } else {
            sqlite3_bind_null(stmt, 5)
        }
        sqlite3_bind_text(stmt, 6, image.fileName, -1, SQLITE_TRANSIENT)
        sqlite3_bind_int64(stmt, 7, image.fileSizeBytes)
        sqlite3_bind_int(stmt, 8, image.aiAnalysisCompleted ? 1 : 0)
        if let result = image.aiAnalysisResult {
            let resultData = try encoder.encode(result)
            let resultStr = String(data: resultData, encoding: .utf8) ?? "{}"
            sqlite3_bind_text(stmt, 9, resultStr, -1, SQLITE_TRANSIENT)
        } else {
            sqlite3_bind_null(stmt, 9)
        }
        sqlite3_bind_text(stmt, 10, uploadedAtStr, -1, SQLITE_TRANSIENT)
        
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw DatabaseError.queryFailed(message: "保存影像失败")
        }
    }
    
    func fetchByPatient(_ patientId: UUID) throws -> [MedicalImage] {
        let sql = "SELECT * FROM medical_images WHERE patient_id = ? ORDER BY uploaded_at DESC;"
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        sqlite3_bind_text(stmt, 1, patientId.uuidString, -1, SQLITE_TRANSIENT)
        
        var images: [MedicalImage] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let image = imageFromStatement(stmt!) {
                images.append(image)
            }
        }
        return images
    }
    
    func fetchByConsultation(_ consultationId: UUID) throws -> [MedicalImage] {
        let sql = "SELECT * FROM medical_images WHERE consultation_id = ? ORDER BY uploaded_at DESC;"
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        sqlite3_bind_text(stmt, 1, consultationId.uuidString, -1, SQLITE_TRANSIENT)
        
        var images: [MedicalImage] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let image = imageFromStatement(stmt!) {
                images.append(image)
            }
        }
        return images
    }
    
    func updateAnalysisResult(_ id: UUID, result: MedicalImage.ImageAnalysisResult) throws {
        let sql = "UPDATE medical_images SET ai_analysis_completed=1, ai_analysis_result=? WHERE id=?;"
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        let resultData = try encoder.encode(result)
        let resultStr = String(data: resultData, encoding: .utf8) ?? "{}"
        
        sqlite3_bind_text(stmt, 1, resultStr, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 2, id.uuidString, -1, SQLITE_TRANSIENT)
        
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw DatabaseError.queryFailed(message: "更新分析结果失败")
        }
    }
    
    func delete(_ id: UUID) throws {
        let sql = "DELETE FROM medical_images WHERE id = ?;"
        let stmt = try db.prepareStatement(sql: sql)
        defer { sqlite3_finalize(stmt) }
        
        sqlite3_bind_text(stmt, 1, id.uuidString, -1, SQLITE_TRANSIENT)
        
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw DatabaseError.queryFailed(message: "删除影像失败")
        }
    }
    
    private func imageFromStatement(_ stmt: OpaquePointer) -> MedicalImage? {
        guard let idStr = sqlite3_column_text(stmt, 0),
              let patientIdStr = sqlite3_column_text(stmt, 1),
              let imageTypeStr = sqlite3_column_text(stmt, 3),
              let fileNameStr = sqlite3_column_text(stmt, 5),
              let uploadedAtStr = sqlite3_column_text(stmt, 9) else {
            return nil
        }
        
        let id = UUID(uuidString: String(cString: idStr))!
        let patientId = UUID(uuidString: String(cString: patientIdStr))!
        let consultationIdRaw = sqlite3_column_text(stmt, 2).map { String(cString: $0) }
        let consultationId = consultationIdRaw.flatMap { UUID(uuidString: $0) }
        let imageType = MedicalImage.ImageType(rawValue: String(cString: imageTypeStr)) ?? .other
        
        var fileData: Data? = nil
        if let blob = sqlite3_column_blob(stmt, 4) {
            let length = sqlite3_column_bytes(stmt, 4)
            fileData = Data(bytes: blob, count: Int(length))
        }
        
        let fileName = String(cString: fileNameStr)
        let fileSizeBytes = sqlite3_column_int64(stmt, 6)
        let analysisCompleted = sqlite3_column_int(stmt, 7) == 1
        
        var analysisResult: MedicalImage.ImageAnalysisResult? = nil
        if let resultStr = sqlite3_column_text(stmt, 8) {
            let resultData = String(cString: resultStr).data(using: .utf8) ?? Data()
            analysisResult = try? decoder.decode(MedicalImage.ImageAnalysisResult.self, from: resultData)
        }
        
        let uploadedAt = ISO8601DateFormatter().date(from: String(cString: uploadedAtStr)) ?? Date()
        
        return MedicalImage(id: id, patientId: patientId, consultationId: consultationId,
                            imageType: imageType, fileData: fileData, fileName: fileName,
                            fileSizeBytes: fileSizeBytes, aiAnalysisCompleted: analysisCompleted,
                            aiAnalysisResult: analysisResult, uploadedAt: uploadedAt)
    }
}