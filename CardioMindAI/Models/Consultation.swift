import Foundation

struct Consultation: Identifiable, Codable {
    var id: UUID
    var patientId: UUID
    var chiefComplaint: String
    var symptoms: [Symptom]
    var duration: String
    var severity: Severity
    var urgency: UrgencyLevel
    var aiTriageLevel: TriageLevel?
    var aiRecommendations: String?
    var createdAt: Date
    
    struct Symptom: Codable, Identifiable, Hashable {
        var id: UUID = UUID()
        var name: String
        var severity: Intensity
        
        enum Intensity: String, Codable, CaseIterable {
            case mild = "轻微"
            case moderate = "中等"
            case severe = "严重"
        }
    }
    
    enum Severity: String, Codable, CaseIterable {
        case none = "无"
        case mild = "轻度"
        case moderate = "中度"
        case severe = "重度"
        case critical = "危急"
    }
    
    enum UrgencyLevel: String, Codable, CaseIterable {
        case emergency = "紧急"
        case urgent = "尽快"
        case routine = "常规"
    }
    
    enum TriageLevel: String, Codable {
        case critical = "需立即就医"
        case high = "尽快就医"
        case medium = "建议就医"
        case low = "可常规就诊"
    }
    
    init(id: UUID = UUID(), patientId: UUID, chiefComplaint: String,
         symptoms: [Symptom] = [], duration: String = "",
         severity: Severity = .none, urgency: UrgencyLevel = .routine,
         aiTriageLevel: TriageLevel? = nil, aiRecommendations: String? = nil,
         createdAt: Date = Date()) {
        self.id = id
        self.patientId = patientId
        self.chiefComplaint = chiefComplaint
        self.symptoms = symptoms
        self.duration = duration
        self.severity = severity
        self.urgency = urgency
        self.aiTriageLevel = aiTriageLevel
        self.aiRecommendations = aiRecommendations
        self.createdAt = createdAt
    }
}