import SwiftUI
import PhotosUI

struct ImageUploadView: View {
    let patient: Patient
    let consultation: Consultation
    @StateObject private var viewModel: ImageUploadViewModel
    @State private var selectedImageType: MedicalImage.ImageType = .ccta
    @State private var showImagePicker = false
    @State private var navigateToAnalysis = false
    
    init(patient: Patient, consultation: Consultation) {
        self.patient = patient
        self.consultation = consultation
        _viewModel = StateObject(wrappedValue: ImageUploadViewModel(patient: patient))
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: CardioTheme.largePadding) {
                imageTypeSelector
                uploadArea
                imageList
                analysisButton
            }
            .padding()
        }
        .background(CardioTheme.backgroundColor)
        .navigationTitle("影像上传")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showImagePicker) {
            PhotoPicker { data in
                if let data = data {
                    viewModel.addImage(
                        imageType: selectedImageType,
                        fileData: data,
                        fileName: "image_\(Date().timeIntervalSince1970).jpg"
                    )
                }
            }
        }
        .navigationDestination(isPresented: $navigateToAnalysis) {
            AnalysisView(
                patient: patient,
                consultation: consultation,
                images: viewModel.selectedImages
            )
        }
    }
    
    private var imageTypeSelector: some View {
        CardioCard(title: "选择影像类型", icon: "photo.on.rectangle.angled") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: CardioTheme.smallPadding) {
                    ForEach(viewModel.imageTypes, id: \.self) { type in
                        Button {
                            selectedImageType = type
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: icon(for: type))
                                    .font(.system(size: 24))
                                Text(type.rawValue)
                                    .font(CardioTheme.fontCaption)
                            }
                            .frame(width: 70, height: 70)
                            .background(selectedImageType == type ? CardioTheme.primaryColor.opacity(0.15) : CardioTheme.backgroundColor)
                            .foregroundStyle(selectedImageType == type ? CardioTheme.primaryColor : CardioTheme.textSecondary)
                            .clipShape(RoundedRectangle(cornerRadius: CardioTheme.smallCornerRadius))
                            .overlay(
                                RoundedRectangle(cornerRadius: CardioTheme.smallCornerRadius)
                                    .stroke(selectedImageType == type ? CardioTheme.primaryColor : Color.clear, lineWidth: 2)
                            )
                        }
                    }
                }
            }
        }
    }
    
    private var uploadArea: some View {
        CardioCard {
            VStack(spacing: CardioTheme.standardPadding) {
                Image(systemName: "square.and.arrow.down")
                    .font(.system(size: 50))
                    .foregroundStyle(CardioTheme.primaryColor)
                Text("上传 \(selectedImageType.rawValue) 影像")
                    .font(CardioTheme.fontHeadline)
                Text("支持从相册选择或拍照上传")
                    .font(CardioTheme.fontCaption)
                    .foregroundStyle(CardioTheme.textSecondary)
                
                Button {
                    showImagePicker = true
                } label: {
                    HStack {
                        Image(systemName: "photo.on.rectangle")
                        Text("选择影像")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(CardioTheme.primaryColor)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: CardioTheme.cardCornerRadius))
                }
                
                HStack {
                    Button {
                        viewModel.clearAll()
                    } label: {
                        Text("清空全部")
                            .foregroundStyle(CardioTheme.textSecondary)
                    }
                    Spacer()
                    Text("已选择 \(viewModel.selectedImages.count) 张影像")
                        .font(CardioTheme.fontCaption)
                        .foregroundStyle(CardioTheme.textSecondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical)
        }
    }
    
    private var imageList: some View {
        if !viewModel.selectedImages.isEmpty {
            CardioCard(title: "已选择的影像", icon: "photo.stack") {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: CardioTheme.smallPadding), count: 3), spacing: CardioTheme.smallPadding) {
                    ForEach(viewModel.selectedImages) { image in
                        ImageThumbnailView(image: image) {
                            viewModel.removeImage(image)
                        }
                    }
                }
            }
        }
    }
    
    private var analysisButton: some View {
        Button {
            Task {
                await viewModel.analyzeAll()
                if !viewModel.analysisResults.isEmpty {
                    navigateToAnalysis = true
                }
            }
        } label: {
            HStack {
                if viewModel.isAnalyzing {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.white)
                    Text(viewModel.currentStep)
                } else {
                    Image(systemName: "wand.and.stars")
                    Text("开始AI分析")
                }
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(viewModel.selectedImages.isEmpty ? CardioTheme.textSecondary.opacity(0.3) : CardioTheme.primaryColor)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: CardioTheme.cardCornerRadius))
        }
        .disabled(viewModel.selectedImages.isEmpty || viewModel.isAnalyzing)
        
        if viewModel.isAnalyzing {
            ProgressView(value: viewModel.analysisProgress)
                .progressViewStyle(.linear)
                .tint(CardioTheme.primaryColor)
        }
    }
    
    private func icon(for type: MedicalImage.ImageType) -> String {
        switch type {
        case .ccta: return "heart.text.square.fill"
        case .pet: return "atom"
        case .echocardiogram: return "waveform.path.ecg"
        case .mri: return "magnifyingglass"
        case .ct: return "scan"
        case .other: return "photo"
        }
    }
}

struct ImageThumbnailView: View {
    let image: MedicalImage
    let onRemove: () -> Void
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: CardioTheme.smallCornerRadius)
                .fill(CardioTheme.backgroundColor)
                .overlay {
                    VStack(spacing: 4) {
                        Image(systemName: "photo")
                            .font(.system(size: 30))
                            .foregroundStyle(CardioTheme.textSecondary)
                        Text(image.imageType.rawValue)
                            .font(.system(size: 10))
                            .foregroundStyle(CardioTheme.textSecondary)
                    }
                }
                .frame(height: 100)
            
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(CardioTheme.dangerColor)
                    .font(.system(size: 20))
            }
            .offset(x: 5, y: -5)
        }
    }
}

struct PhotoPicker: UIViewControllerRepresentable {
    let onPick: (Data?) -> Void
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onPick: (Data?) -> Void
        
        init(onPick: @escaping (Data?) -> Void) {
            self.onPick = onPick
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage,
               let data = image.jpegData(compressionQuality: 0.8) {
                onPick(data)
            } else {
                onPick(nil)
            }
            picker.dismiss(animated: true)
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
        }
    }
}