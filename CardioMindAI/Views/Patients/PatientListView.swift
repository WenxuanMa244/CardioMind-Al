import SwiftUI

struct PatientListView: View {
    @StateObject private var viewModel = PatientListViewModel()
    @State private var showAddPatient = false
    
    var body: some View {
        NavigationStack {
            VStack {
                HStack {
                    TextField("搜索患者姓名...", text: $viewModel.searchText)
                        .textFieldStyle(.roundedBorder)
                        .overlay(
                            HStack {
                                Spacer()
                                Image(systemName: "magnifyingglass")
                                    .foregroundStyle(CardioTheme.textSecondary)
                                    .padding(.trailing, 12)
                            }
                        )
                }
                .padding(.horizontal)
                
                if viewModel.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding()
                } else if viewModel.filteredPatients.isEmpty {
                    EmptyStateView(
                        icon: "person.2.slash",
                        title: viewModel.searchText.isEmpty ? "暂无患者" : "未找到匹配的患者",
                        message: viewModel.searchText.isEmpty ? "点击右上角添加新患者" : "尝试其他搜索词"
                    )
                    .frame(maxWidth: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(viewModel.filteredPatients) { patient in
                                PatientCard(patient: patient)
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            Task {
                                                await viewModel.deletePatient(patient)
                                            }
                                        } label: {
                                            Label("删除", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .navigationTitle("患者管理")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddPatient = true
                    } label: {
                        Image(systemName: "person.badge.plus")
                    }
                }
            }
            .sheet(isPresented: $showAddPatient) {
                AddPatientView { patient in
                    Task {
                        await viewModel.addPatient(patient)
                    }
                }
            }
            .task {
                await viewModel.loadPatients()
            }
        }
    }
}

struct AddPatientView: View {
    let onSave: (Patient) -> Void
    @State private var name = ""
    @State private var gender: Patient.Gender = .male
    @State private var birthDate = Date()
    @State private var bloodType: Patient.BloodType? = nil
    @State private var heightText = ""
    @State private var weightText = ""
    @State private var medicalHistory = ""
    @State private var familyHistory = ""
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("基本信息")) {
                    TextField("姓名", text: $name)
                    Picker("性别", selection: $gender) {
                        ForEach(Patient.Gender.allCases, id: \.self) { g in
                            Text(g.rawValue).tag(g)
                        }
                    }
                    DatePicker("出生日期", selection: $birthDate, displayedComponents: .date)
                        .tint(CardioTheme.primaryColor)
                    Picker("血型", selection: Binding(
                        get: { bloodType ?? .a },
                        set: { bloodType = $0 }
                    )) {
                        Text("未知").tag(nil as Patient.BloodType?)
                        ForEach(Patient.BloodType.allCases, id: \.self) { b in
                            Text(b.displayName).tag(b as Patient.BloodType?)
                        }
                    }
                }
                
                Section(header: Text("体格数据")) {
                    HStack {
                        TextField("身高", text: $heightText)
                            .keyboardType(.decimalPad)
                        Text("cm")
                            .foregroundStyle(CardioTheme.textSecondary)
                    }
                    HStack {
                        TextField("体重", text: $weightText)
                            .keyboardType(.decimalPad)
                        Text("kg")
                            .foregroundStyle(CardioTheme.textSecondary)
                    }
                }
                
                Section(header: Text("病史")) {
                    TextField("既往病史", text: $medicalHistory, axis: .vertical)
                        .lineLimit(3...5)
                    TextField("家族病史", text: $familyHistory, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle("添加患者")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        let patient = Patient(
                            name: name.isEmpty ? "新患者" : name,
                            gender: gender,
                            birthDate: birthDate,
                            bloodType: bloodType,
                            heightCm: Double(heightText),
                            weightKg: Double(weightText),
                            medicalHistory: medicalHistory,
                            familyHistory: familyHistory
                        )
                        onSave(patient)
                        dismiss()
                    }
                    .disabled(name.isEmpty)
                }
            }
        }
    }
}