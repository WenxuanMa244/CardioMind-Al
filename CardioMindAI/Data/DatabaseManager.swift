import Foundation
import SQLite3

final class DatabaseManager {
    static let shared = DatabaseManager()
    
    private var db: OpaquePointer?
    private let databaseName = "cardiomind.sqlite"
    
    private init() {}
    
    var isConnected: Bool {
        return db != nil
    }
    
    func openDatabase() throws {
        let fileURL = try FileManager.default
            .url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            .appendingPathComponent(databaseName)
        
        let flags = SQLITE_OPEN_CREATE | SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX
        
        guard sqlite3_open_v2(fileURL.path, &db, flags, nil) == SQLITE_OK else {
            throw DatabaseError.connectionFailed(message: String(cString: sqlite3_errmsg(db)))
        }
        
        try enableWALMode()
        try createTablesIfNeeded()
    }
    
    func closeDatabase() {
        if let db = db {
            sqlite3_close(db)
            self.db = nil
        }
    }
    
    private func enableWALMode() throws {
        let result = sqlite3_exec(db, "PRAGMA journal_mode=WAL;", nil, nil, nil)
        guard result == SQLITE_OK else {
            throw DatabaseError.queryFailed(message: "Failed to enable WAL mode")
        }
    }
    
    private func createTablesIfNeeded() throws {
        try createPatientsTable()
        try createConsultationsTable()
        try createMedicalImagesTable()
        try createDiagnosticReportsTable()
        try createChatMessagesTable()
        try createHeartMetricsTable()
        try createIndexes()
    }
    
    private func createPatientsTable() throws {
        let sql = """
        CREATE TABLE IF NOT EXISTS patients (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            gender TEXT NOT NULL,
            birth_date TEXT NOT NULL,
            blood_type TEXT,
            height_cm REAL,
            weight_kg REAL,
            medical_history TEXT DEFAULT '',
            family_history TEXT DEFAULT '',
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
        );
        """
        try execute(sql: sql)
    }
    
    private func createConsultationsTable() throws {
        let sql = """
        CREATE TABLE IF NOT EXISTS consultations (
            id TEXT PRIMARY KEY,
            patient_id TEXT NOT NULL REFERENCES patients(id),
            chief_complaint TEXT NOT NULL,
            symptoms TEXT NOT NULL DEFAULT '[]',
            duration TEXT DEFAULT '',
            severity TEXT NOT NULL DEFAULT 'none',
            urgency TEXT NOT NULL DEFAULT 'routine',
            ai_triage_level TEXT,
            ai_recommendations TEXT,
            created_at TEXT NOT NULL
        );
        """
        try execute(sql: sql)
    }
    
    private func createMedicalImagesTable() throws {
        let sql = """
        CREATE TABLE IF NOT EXISTS medical_images (
            id TEXT PRIMARY KEY,
            patient_id TEXT NOT NULL REFERENCES patients(id),
            consultation_id TEXT REFERENCES consultations(id),
            image_type TEXT NOT NULL,
            file_data BLOB,
            file_name TEXT NOT NULL,
            file_size_bytes INTEGER NOT NULL,
            ai_analysis_completed INTEGER NOT NULL DEFAULT 0,
            ai_analysis_result TEXT,
            uploaded_at TEXT NOT NULL
        );
        """
        try execute(sql: sql)
    }
    
    private func createDiagnosticReportsTable() throws {
        let sql = """
        CREATE TABLE IF NOT EXISTS diagnostic_reports (
            id TEXT PRIMARY KEY,
            patient_id TEXT NOT NULL REFERENCES patients(id),
            consultation_id TEXT NOT NULL REFERENCES consultations(id),
            report_type TEXT NOT NULL,
            diagnosis TEXT NOT NULL,
            confidence REAL NOT NULL DEFAULT 0,
            risk_level TEXT NOT NULL DEFAULT 'low',
            cardiac_metrics TEXT NOT NULL DEFAULT '{}',
            recommendations TEXT NOT NULL DEFAULT '[]',
            medications TEXT NOT NULL DEFAULT '[]',
            follow_up_plan TEXT DEFAULT '',
            generated_at TEXT NOT NULL
        );
        """
        try execute(sql: sql)
    }
    
    private func createChatMessagesTable() throws {
        let sql = """
        CREATE TABLE IF NOT EXISTS chat_messages (
            id TEXT PRIMARY KEY,
            consultation_id TEXT NOT NULL REFERENCES consultations(id),
            role TEXT NOT NULL,
            content TEXT NOT NULL,
            timestamp TEXT NOT NULL
        );
        """
        try execute(sql: sql)
    }
    
    private func createHeartMetricsTable() throws {
        let sql = """
        CREATE TABLE IF NOT EXISTS heart_metrics (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            report_id TEXT NOT NULL REFERENCES diagnostic_reports(id),
            timestamp TEXT NOT NULL,
            heart_rate REAL,
            rhythm TEXT NOT NULL,
            contractility TEXT NOT NULL,
            perfusion_score REAL,
            segments_json TEXT NOT NULL DEFAULT '{}'
        );
        """
        try execute(sql: sql)
    }
    
    private func createIndexes() throws {
        let indexes = [
            "CREATE INDEX IF NOT EXISTS idx_consultations_patient_id ON consultations(patient_id);",
            "CREATE INDEX IF NOT EXISTS idx_medical_images_patient_id ON medical_images(patient_id);",
            "CREATE INDEX IF NOT EXISTS idx_medical_images_consultation_id ON medical_images(consultation_id);",
            "CREATE INDEX IF NOT EXISTS idx_reports_patient_id ON diagnostic_reports(patient_id);",
            "CREATE INDEX IF NOT EXISTS idx_chat_consultation_id ON chat_messages(consultation_id);",
            "CREATE INDEX IF NOT EXISTS idx_patients_name ON patients(name);"
        ]
        for indexSQL in indexes {
            try execute(sql: indexSQL)
        }
    }
    
    private func execute(sql: String) throws {
        var errorMessage: UnsafeMutablePointer<Int8>?
        let result = sqlite3_exec(db, sql, nil, nil, &errorMessage)
        if result != SQLITE_OK {
            let message = errorMessage.map { String(cString: $0) } ?? "Unknown error"
            sqlite3_free(errorMessage)
            throw DatabaseError.queryFailed(message: message)
        }
    }
    
    func prepareStatement(sql: String) throws -> OpaquePointer? {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            throw DatabaseError.prepareFailed(message: String(cString: sqlite3_errmsg(db)))
        }
        return statement
    }
    
    func lastInsertRowId() -> Int64 {
        return sqlite3_last_insert_rowid(db)
    }
    
    func changes() -> Int32 {
        return sqlite3_changes(db)
    }
}

enum DatabaseError: LocalizedError {
    case connectionFailed(message: String)
    case queryFailed(message: String)
    case prepareFailed(message: String)
    case notFound
    case encodingError
    case decodingError
    
    var errorDescription: String? {
        switch self {
        case .connectionFailed(let message): return "数据库连接失败: \(message)"
        case .queryFailed(let message): return "查询执行失败: \(message)"
        case .prepareFailed(let message): return "语句准备失败: \(message)"
        case .notFound: return "记录未找到"
        case .encodingError: return "数据编码错误"
        case .decodingError: return "数据解码错误"
        }
    }
}
