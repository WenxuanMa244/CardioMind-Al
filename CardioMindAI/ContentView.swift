import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tabItem {
                    Image(systemName: "heart.fill")
                    Text("首页")
                }
                .tag(0)
            
            NavigationStack {
                ConsultationContainerView()
            }
            .tabItem {
                Image(systemName: "stethoscope")
                Text("智能问诊")
            }
            .tag(1)
            
            NavigationStack {
                PatientListView()
            }
            .tabItem {
                Image(systemName: "person.2.fill")
                Text("患者")
            }
            .tag(2)
            
            NavigationStack {
                ReportListView()
            }
            .tabItem {
                Image(systemName: "doc.text.fill")
                Text("报告")
            }
            .tag(3)
            
            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Image(systemName: "gearshape.fill")
                Text("我的")
            }
            .tag(4)
        }
        .tint(CardioTheme.primaryColor)
        .toolbarBackground(Color(.systemBackground), for: .tabBar)
    }
}

struct ConsultationContainerView: View {
    @State private var selectedPatient: Patient?
    @State private var showPatientPicker = false
    
    var body: some View {
        VStack {
            if let patient = selectedPatient {
                ConsultationView(patient: patient)
            } else {
                PatientSelectionView { patient in
                    selectedPatient = patient
                }
            }
        }
        .navigationTitle("智能问诊")
    }
}

struct ReportListView: View {
    var body: some View {
        Text("报告列表")
            .navigationTitle("诊断报告")
    }
}

struct SettingsView: View {
    var body: some View {
        List {
            Section(header: Text("关于")) {
                HStack {
                    Image(systemName: "heart.circle.fill")
                        .foregroundStyle(CardioTheme.primaryColor)
                        .font(.system(size: 40))
                    VStack(alignment: .leading, spacing: 4) {
                        Text("CardioMind AI")
                            .font(CardioTheme.fontHeadline)
                        Text("双模型驱动的心脏问诊APP")
                            .font(CardioTheme.fontCaption)
                            .foregroundStyle(CardioTheme.textSecondary)
                    }
                }
                .padding(.vertical, 8)
            }
            
            Section(header: Text("版本信息")) {
                HStack {
                    Text("版本")
                    Spacer()
                    Text("1.0.0")
                        .foregroundStyle(CardioTheme.textSecondary)
                }
                HStack {
                    Text("构建号")
                    Spacer()
                    Text("1")
                        .foregroundStyle(CardioTheme.textSecondary)
                }
            }
            
            Section(header: Text("技术架构")) {
                HStack {
                    Text("LLM模型")
                    Spacer()
                    Text("GPT-based")
                        .foregroundStyle(CardioTheme.textSecondary)
                }
                HStack {
                    Text("MoE专家数")
                    Spacer()
                    Text("5")
                        .foregroundStyle(CardioTheme.textSecondary)
                }
                HStack {
                    Text("数据库")
                    Spacer()
                    Text("SQLite")
                        .foregroundStyle(CardioTheme.textSecondary)
                }
            }
        }
        .navigationTitle("我的")
    }
}

struct PatientSelectionView: View {
    @StateObject private var viewModel = PatientListViewModel()
    let onSelect: (Patient) -> Void
    
    var body: some View {
        VStack {
            Text("选择或添加患者")
                .font(CardioTheme.fontHeadline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            
            if viewModel.isLoading {
                ProgressView()
            } else if viewModel.patients.isEmpty {
                EmptyStateView(
                    icon: "person.2.slash",
                    title: "暂无患者",
                    message: "请先添加一位患者信息"
                )
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(viewModel.patients) { patient in
                            Button {
                                onSelect(patient)
                            } label: {
                                PatientCard(patient: patient)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }
            }
            
            Spacer()
            
            Button {
                let newPatient = Patient(
                    name: "新患者",
                    gender: .male,
                    birthDate: Date(),
                    medicalHistory: "",
                    familyHistory: ""
                )
                Task {
                    await viewModel.addPatient(newPatient)
                }
            } label: {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("添加新患者")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(CardioTheme.primaryColor)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: CardioTheme.cardCornerRadius))
            }
            .padding()
        }
        .task {
            await viewModel.loadPatients()
        }
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundStyle(CardioTheme.textSecondary.opacity(0.5))
            Text(title)
                .font(CardioTheme.fontHeadline)
            Text(message)
                .font(CardioTheme.fontBody)
                .foregroundStyle(CardioTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
