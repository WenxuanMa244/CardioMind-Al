import Foundation
import SwiftUI
import UniformTypeIdentifiers
import Combine

@MainActor
final class ImageUploadViewModel: ObservableObject {
    @Published var patient: Patient
    @Published var selectedImages: [MedicalImage] = []
    @Published var isAnalyzing = false
    @Published var analysisProgress: Double = 0.0
    @Published var currentStep: String = ""
    @Published var analysisResults: [MedicalImage.ImageAnalysisResult] = []
    @Published var errorMessage: String?
    
    private let imageAnalysisService: ImageAnalysisService
    private let imageRepository: ImageRepository
    
    init(patient: Patient,
         imageAnalysisService: ImageAnalysisService = .shared,
         imageRepository: ImageRepository = ImageRepository()) {
        self.patient = patient
        self.imageAnalysisService = imageAnalysisService
        self.imageRepository = imageRepository
    }
    
    var imageTypes: [MedicalImage.ImageType] {
        MedicalImage.ImageType.allCases.filter { $0 != .other }
    }
    
    func addImage(imageType: MedicalImage.ImageType, fileData: Data?, fileName: String) {
        let fileSize = Int64(fileData?.count ?? 0)
        let image = MedicalImage(
            patientId: patient.id,
            imageType: imageType,
            fileData: fileData,
            fileName: fileName,
            fileSizeBytes: fileSize
        )
        selectedImages.append(image)
    }
    
    func removeImage(_ image: MedicalImage) {
        selectedImages.removeAll { $0.id == image.id }
    }
    
    func analyzeAll() async {
        guard !selectedImages.isEmpty else { return }
        
        isAnalyzing = true
        defer { isAnalyzing = false }
        
        analysisResults.removeAll()
        
        for (index, image) in selectedImages.enumerated() {
            analysisProgress = Double(index) / Double(selectedImages.count)
            currentStep = "正在分析 \(image.imageType.displayName)..."
            
            do {
                let result = try await imageAnalysisService.analyzeImage(image)
                analysisResults.append(result)
                
                try? imageRepository.create(image)
            } catch {
                errorMessage = "分析 \(image.fileName) 失败：\(error.localizedDescription)"
            }
        }
        
        analysisProgress = 1.0
        currentStep = "分析完成"
    }
    
    func clearAll() {
        selectedImages.removeAll()
        analysisResults.removeAll()
        analysisProgress = 0.0
        currentStep = ""
    }
}
