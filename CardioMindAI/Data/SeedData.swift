import Foundation

struct SeedData {
    static let samplePatients: [Patient] = [
        Patient(
            name: "张伟",
            gender: .male,
            birthDate: Calendar.current.date(byAdding: .year, value: -58, to: Date())!,
            bloodType: .a,
            heightCm: 172,
            weightKg: 78,
            medicalHistory: "高血压10年，2型糖尿病",
            familyHistory: "父亲冠心病，母亲高血压"
        ),
        Patient(
            name: "李秀英",
            gender: .female,
            birthDate: Calendar.current.date(byAdding: .year, value: -65, to: Date())!,
            bloodType: .o,
            heightCm: 160,
            weightKg: 65,
            medicalHistory: "高脂血症，骨质疏松",
            familyHistory: "父亲心肌梗死"
        ),
        Patient(
            name: "王芳",
            gender: .female,
            birthDate: Calendar.current.date(byAdding: .year, value: -42, to: Date())!,
            bloodType: .b,
            heightCm: 165,
            weightKg: 58,
            medicalHistory: "甲状腺功能亢进",
            familyHistory: "无"
        )
    ]
    
    static let sampleChiefComplaints: [String] = [
        "活动后胸闷气短3个月，加重2周",
        "阵发性胸痛1个月",
        "心悸心慌2周",
        "下肢水肿伴乏力",
        "头晕伴血压升高",
        "夜间阵发性呼吸困难"
    ]
    
    static let sampleSymptoms: [[Consultation.Symptom]] = [
        [
            Consultation.Symptom(name: "胸闷", severity: .moderate),
            Consultation.Symptom(name: "气短", severity: .mild),
            Consultation.Symptom(name: "出汗", severity: .mild)
        ],
        [
            Consultation.Symptom(name: "胸痛", severity: .severe),
            Consultation.Symptom(name: "压榨感", severity: .severe),
            Consultation.Symptom(name: "放射至左肩", severity: .moderate)
        ],
        [
            Consultation.Symptom(name: "心悸", severity: .moderate),
            Consultation.Symptom(name: "心慌", severity: .moderate)
        ]
    ]
}
