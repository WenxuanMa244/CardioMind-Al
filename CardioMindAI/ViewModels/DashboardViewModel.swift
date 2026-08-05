import Foundation
import Combine

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published var stats: DashboardStats = DashboardStats(totalPatients: 0, todayConsultations: 0, pendingAnalyses: 0, criticalCases: 0, averageAnalysisTimeMinutes: 0)
    @Published var recentReports: [DiagnosticReport] = []
    @Published var isLoading = false
    
    private let reportRepository: ReportRepository
    private let patientRepository: PatientRepository
    
    init(reportRepository: ReportRepository = ReportRepository(),
         patientRepository: PatientRepository = PatientRepository()) {
        self.reportRepository = reportRepository
        self.patientRepository = patientRepository
    }
    
    func loadData() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            stats = try reportRepository.fetchStats()
            recentReports = try reportRepository.fetchRecent(limit: 5)
        } catch {
            recentReports = []
        }
    }
}
