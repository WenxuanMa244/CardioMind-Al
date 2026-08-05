import Foundation
import Combine

final class LLMService: ObservableObject {
    static let shared = LLMService()
    
    @Published var isAnalyzing = false
    private let knowledgeBase = CardioKnowledgeBase.shared
    
    private init() {}
    
    func analyzeConsultation(_ consultation: Consultation, patient: Patient) async throws -> (Consultation.TriageLevel, String) {
        isAnalyzing = true
        defer { isAnalyzing = false }
        
        try await Task.sleep(nanoseconds: 500_000_000)
        
        let triageLevel = determineTriageLevel(consultation: consultation, patient: patient)
        let diagnosis = generatePreliminaryDiagnosis(consultation: consultation, patient: patient)
        
        return (triageLevel, diagnosis)
    }
    
    func generateFollowUpQuestions(_ consultation: Consultation) -> [String] {
        var questions: [String] = []
        
        if consultation.symptoms.contains(where: { $0.name.contains("胸痛") || $0.name.contains("胸闷") }) {
            questions.append("胸痛是否放射至左肩、左臂或下颚？")
            questions.append("胸痛持续时间大约多久？")
            questions.append("休息或含服硝酸甘油后是否缓解？")
        }
        
        if consultation.symptoms.contains(where: { $0.name.contains("气短") || $0.name.contains("呼吸困难") }) {
            questions.append("呼吸困难是否在夜间加重？")
            questions.append("是否需要坐起来才能呼吸？")
            questions.append("活动后气短加重的程度如何？")
        }
        
        if consultation.symptoms.contains(where: { $0.name.contains("心悸") }) {
            questions.append("心悸是突然发作还是逐渐加重？")
            questions.append("是否感觉心跳不规则？")
        }
        
        if consultation.duration.isEmpty {
            questions.append("症状持续多长时间了？")
        }
        
        questions.append("是否有高血压、糖尿病或心脏病史？")
        questions.append("目前正在服用哪些药物？")
        
        return questions
    }
    
    private func determineTriageLevel(consultation: Consultation, patient: Patient) -> Consultation.TriageLevel {
        let redFlags = ["剧烈胸痛", "持续胸痛", "呼吸困难", "意识丧失", "严重心悸"]
        let hasRedFlag = consultation.symptoms.contains { symptom in
            redFlags.contains { symptom.contains(symptom.name) } && symptom.severity == .severe
        }
        
        if hasRedFlag || consultation.urgency == .emergency {
            return .critical
        }
        
        if consultation.severity == .severe || consultation.severity == .critical {
            return .high
        }
        
        if consultation.severity == .moderate || consultation.urgency == .urgent {
            return .medium
        }
        
        let highRiskAge = patient.age > 65
        let hasComorbidities = !patient.medicalHistory.isEmpty
        if highRiskAge || hasComorbidities {
            return .medium
        }
        
        return .low
    }
    
    private func generatePreliminaryDiagnosis(consultation: Consultation, patient: Patient) -> String {
        var possibleConditions: [String] = []
        
        let symptomNames = consultation.symptoms.map { $0.name }
        
        if symptomNames.contains(where: { $0.contains("胸痛") || $0.contains("胸闷") }) {
            if symptomNames.contains("放射至左肩") || consultation.symptoms.contains(where: { $0.name.contains("压榨") }) {
                possibleConditions.append("疑似急性冠脉综合征")
            } else {
                possibleConditions.append("胸痛待查，需排除冠心病")
            }
        }
        
        if symptomNames.contains(where: { $0.contains("气短") || $0.contains("呼吸困难") }) {
            if symptomNames.contains(where: { $0.name.contains("夜间") || $0.name.contains("阵发") }) {
                possibleConditions.append("疑似左心衰")
            } else {
                possibleConditions.append("呼吸困难待查")
            }
        }
        
        if symptomNames.contains(where: { $0.contains("心悸") }) {
            possibleConditions.append("心悸待查，需排除心律失常")
        }
        
        if symptomNames.contains(where: { $0.name.contains("水肿") || $0.name.contains("乏力") }) {
            possibleConditions.append("疑似心功能不全")
        }
        
        if possibleConditions.isEmpty {
            possibleConditions.append("心血管系统检查建议")
        }
        
        return possibleConditions.joined(separator: "；")
    }
}

final class CardioKnowledgeBase {
    static let shared = CardioKnowledgeBase()
    
    struct DrugInfo {
        let name: String
        let category: String
        let indications: [String]
    }
    
    let drugDatabase: [DrugInfo] = [
        DrugInfo(name: "阿司匹林", category: "抗血小板", indications: ["冠心病", "心肌梗死", "脑卒中"]),
        DrugInfo(name: "阿托伐他汀", category: "调脂", indications: ["高脂血症", "冠心病", "脑卒中预防"]),
        DrugInfo(name: "氨氯地平", category: "钙通道阻滞剂", indications: ["高血压", "心绞痛"]),
        DrugInfo(name: "美托洛尔", category: "β受体阻滞剂", indications: ["高血压", "冠心病", "心律失常"]),
        DrugInfo(name: "依那普利", category: "ACE抑制剂", indications: ["高血压", "心力衰竭", "糖尿病肾病"]),
        DrugInfo(name: "呋塞米", category: "利尿剂", indications: ["心力衰竭", "高血压", "水肿"]),
        DrugInfo(name: "华法林", category: "抗凝", indications: ["心房颤动", "肺栓塞", "人工瓣膜"]),
        DrugInfo(name: "硝酸甘油", category: "硝酸酯", indications: ["心绞痛", "心肌梗死", "高血压危象"])
    ]
    
    struct ClinicalGuideline {
        let title: String
        let recommendations: [String]
    }
    
    let guidelines: [ClinicalGuideline] = [
        ClinicalGuideline(title: "急性冠脉综合征", recommendations: [
            "立即评估生命体征",
            "12导联心电图检查",
            "肌钙蛋白检测",
            "阿司匹林300mg嚼服",
            "硝酸甘油舌下含服",
            "紧急联系导管室"
        ]),
        ClinicalGuideline(title: "心力衰竭", recommendations: [
            "评估容量状态",
            "利尿剂缓解症状",
            "β受体阻滞剂长期治疗",
            "ACE抑制剂/ARB",
            "低盐饮食",
            "定期监测体重"
        ])
    ]
    
    private init() {}
}