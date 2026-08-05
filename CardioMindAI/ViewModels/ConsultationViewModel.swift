import Foundation
import Combine

@MainActor
final class ConsultationViewModel: ObservableObject {
    @Published var patient: Patient
    @Published var chiefComplaint: String = ""
    @Published var selectedSymptoms: [Consultation.Symptom] = []
    @Published var duration: String = ""
    @Published var severity: Consultation.Severity = .none
    @Published var urgency: Consultation.UrgencyLevel = .routine
    @Published var isAnalyzing = false
    @Published var triageResult: Consultation.TriageLevel?
    @Published var aiRecommendations: String?
    @Published var followUpQuestions: [String] = []
    @Published var errorMessage: String?
    
    private let llmService: LLMService
    private let triageService: TriageService
    private let consultationRepository: ConsultationRepository
    
    init(patient: Patient,
         llmService: LLMService = .shared,
         triageService: TriageService = .shared,
         consultationRepository: ConsultationRepository = ConsultationRepository()) {
        self.patient = patient
        self.llmService = llmService
        self.triageService = triageService
        self.consultationRepository = consultationRepository
    }
    
    var symptomOptions: [String] {
        ["胸痛", "胸闷", "气短", "心悸", "出汗", "乏力", "头晕", "水肿", "恶心", "呼吸困难"]
    }
    
    var severityOptions: [Consultation.Severity] {
        Consultation.Severity.allCases
    }
    
    var urgencyOptions: [Consultation.UrgencyLevel] {
        Consultation.UrgencyLevel.allCases
    }
    
    func toggleSymptom(_ name: String) {
        if let index = selectedSymptoms.firstIndex(where: { $0.name == name }) {
            selectedSymptoms.remove(at: index)
        } else {
            selectedSymptoms.append(Consultation.Symptom(name: name, severity: .moderate))
        }
    }
    
    func updateSymptomSeverity(for name: String, severity: Consultation.Symptom.Intensity) {
        if let index = selectedSymptoms.firstIndex(where: { $0.name == name }) {
            selectedSymptoms[index].severity = severity
        }
    }
    
    func performTriage() async {
        isAnalyzing = true
        defer { isAnalyzing = false }
        
        do {
            let consultation = buildConsultation()
            let level = try await triageService.performTriage(consultation, patient: patient)
            triageResult = level
            aiRecommendations = triageService.generateTriageRecommendation(level)
            followUpQuestions = llmService.generateFollowUpQuestions(consultation)
            
            try? consultationRepository.updateTriage(consultation.id, level: level, recommendations: aiRecommendations ?? "")
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func saveConsultation() async {
        let consultation = buildConsultation()
        do {
            try consultationRepository.create(consultation)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    private func buildConsultation() -> Consultation {
        Consultation(
            patientId: patient.id,
            chiefComplaint: chiefComplaint,
            symptoms: selectedSymptoms,
            duration: duration,
            severity: severity,
            urgency: urgency,
            aiTriageLevel: triageResult,
            aiRecommendations: aiRecommendations,
            createdAt: Date()
        )
    }
}
