import Foundation
import Combine

@MainActor
final class PatientListViewModel: ObservableObject {
    @Published var patients: [Patient] = []
    @Published var searchText: String = ""
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let patientRepository: PatientRepository
    
    init(patientRepository: PatientRepository = PatientRepository()) {
        self.patientRepository = patientRepository
    }
    
    var filteredPatients: [Patient] {
        if searchText.isEmpty {
            return patients
        }
        return patients.filter { $0.name.contains(searchText) }
    }
    
    func loadPatients() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            patients = try patientRepository.fetchAll()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func addPatient(_ patient: Patient) async {
        do {
            try patientRepository.create(patient)
            await loadPatients()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func deletePatient(_ patient: Patient) async {
        do {
            try patientRepository.delete(patient.id)
            await loadPatients()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
