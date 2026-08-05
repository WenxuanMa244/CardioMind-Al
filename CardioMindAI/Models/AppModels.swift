import Foundation

struct DashboardStats: Codable {
    var totalPatients: Int
    var todayConsultations: Int
    var pendingAnalyses: Int
    var criticalCases: Int
    var averageAnalysisTimeMinutes: Double
}

struct ChatMessage: Identifiable, Codable {
    var id: UUID
    var role: Role
    var content: String
    var timestamp: Date
    
    enum Role: String, Codable {
        case user
        case assistant
        case system
    }
}

struct HeartAnalysisSnapshot: Codable {
    var timestamp: Date
    var heartRate: Double
    var rhythm: RhythmType
    var contractility: ContractilityLevel
    var perfusionScore: Double
    var segmentalWallMotion: [Segment]
    
    enum RhythmType: String, Codable {
        case normal = "窦性心律"
        case tachycardia = "心动过速"
        case bradycardia = "心动过缓"
        case atrialFibrillation = "心房颤动"
        case unknown = "未知"
    }
    
    enum ContractilityLevel: String, Codable {
        case normal = "正常"
        case mildImpairment = "轻度减低"
        case moderateImpairment = "中度减低"
        case severeImpairment = "重度减低"
    }
    
    struct Segment: Codable, Identifiable {
        var id: Int
        var name: String
        var wallMotion: WallMotion
        var bloodFlow: BloodFlow
        
        enum WallMotion: String, Codable {
            case normal = "正常"
            case hypokinesis = "运动减弱"
            case akinesis = "无运动"
            case dyskinesis = "反常运动"
        }
        
        enum BloodFlow: String, Codable {
            case normal = "正常灌注"
            case reduced = "灌注减低"
            case absent = "无灌注"
        }
    }
}