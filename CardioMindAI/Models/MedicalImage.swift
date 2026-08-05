import Foundation

struct MedicalImage: Identifiable, Codable {
    var id: UUID
    var patientId: UUID
    var consultationId: UUID?
    var imageType: ImageType
    var fileData: Data?
    var fileName: String
    var fileSizeBytes: Int64
    var aiAnalysisCompleted: Bool
    var aiAnalysisResult: ImageAnalysisResult?
    var uploadedAt: Date
    
    enum ImageType: String, Codable, CaseIterable {
        case ccta = "CCTA"
        case pet = "PET"
        case echocardiogram = "超声心动图"
        case mri = "MRI"
        case ct = "CT"
        case other = "其他"
        
        var displayName: String {
            switch self {
            case .ccta: return "冠状动脉CT血管造影"
            case .pet: return "正电子发射断层扫描"
            case .echocardiogram: return "超声心动图"
            case .mri: return "心脏磁共振"
            case .ct: return "胸部CT"
            case .other: return "其他医学影像"
            }
        }
    }
    
    struct ImageAnalysisResult: Codable {
        var findings: [String]
        var severity: Severity
        var confidence: Double
        var analysisTimestamp: Date
        
        enum Severity: String, Codable {
            case normal = "正常"
            case mild = "轻度异常"
            case moderate = "中度异常"
            case severe = "重度异常"
            case critical = "危急"
        }
    }
    
    init(id: UUID = UUID(), patientId: UUID, consultationId: UUID? = nil,
         imageType: ImageType, fileData: Data? = nil, fileName: String,
         fileSizeBytes: Int64, aiAnalysisCompleted: Bool = false,
         aiAnalysisResult: ImageAnalysisResult? = nil, uploadedAt: Date = Date()) {
        self.id = id
        self.patientId = patientId
        self.consultationId = consultationId
        self.imageType = imageType
        self.fileData = fileData
        self.fileName = fileName
        self.fileSizeBytes = fileSizeBytes
        self.aiAnalysisCompleted = aiAnalysisCompleted
        self.aiAnalysisResult = aiAnalysisResult
        self.uploadedAt = uploadedAt
    }
}