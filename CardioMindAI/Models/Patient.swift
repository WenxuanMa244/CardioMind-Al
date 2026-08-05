import Foundation

struct Patient: Identifiable, Codable {
    var id: UUID
    var name: String
    var gender: Gender
    var birthDate: Date
    var bloodType: BloodType?
    var heightCm: Double?
    var weightKg: Double?
    var medicalHistory: String
    var familyHistory: String
    var createdAt: Date
    var updatedAt: Date
    
    enum Gender: String, Codable, CaseIterable {
        case male = "男"
        case female = "女"
    }
    
    enum BloodType: String, Codable, CaseIterable {
        case a, b, ab, o
        var displayName: String {
            switch self {
            case .a: return "A型"
            case .b: return "B型"
            case .ab: return "AB型"
            case .o: return "O型"
            }
        }
    }
    
    var age: Int {
        Calendar.current.dateComponents([.year], from: birthDate, to: Date()).year ?? 0
    }
    
    var bmi: Double? {
        guard let height = heightCm, let weight = weightKg else { return nil }
        let heightMeters = height / 100.0
        return weight / (heightMeters * heightMeters)
    }
    
    init(id: UUID = UUID(), name: String, gender: Gender, birthDate: Date,
         bloodType: BloodType? = nil, heightCm: Double? = nil, weightKg: Double? = nil,
         medicalHistory: String = "", familyHistory: String = "",
         createdAt: Date = Date(), updatedAt: Date = Date()) {
        self.id = id
        self.name = name
        self.gender = gender
        self.birthDate = birthDate
        self.bloodType = bloodType
        self.heightCm = heightCm
        self.weightKg = weightKg
        self.medicalHistory = medicalHistory
        self.familyHistory = familyHistory
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}