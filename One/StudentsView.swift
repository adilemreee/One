//
//  StudentsView.swift
//  One — Ders Defteri
//
//  Öğrenci listesi ve öğrenci ekleme/düzenleme formu.
//

import SwiftUI
import SwiftData

struct StudentsView: View {
    @Query(sort: \Student.name) private var students: [Student]
    @State private var search = ""
    @State private var showForm = false

    private var filtered: [Student] {
        let active = students.filter { !$0.isArchived }
        guard !search.isEmpty else { return active }
        return active.filter {
            $0.name.localizedCaseInsensitiveContains(search) ||
            $0.subject.localizedCaseInsensitiveContains(search) ||
            $0.grade.localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 12) {
                    if !filtered.isEmpty {
                        HStack {
                            Text("\(filtered.count) öğrenci")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.inkSoft)
                            Spacer()
                        }
                        .padding(.top, 4)
                    }
                    ForEach(filtered) { student in
                        NavigationLink {
                            StudentDetailView(student: student)
                        } label: {
                            StudentCard(student: student)
                        }
                        .buttonStyle(.plain)
                    }
                    if filtered.isEmpty {
                        EmptyStateView(icon: "graduationcap",
                                       title: search.isEmpty ? "Henüz öğrenci yok" : "Sonuç bulunamadı",
                                       message: search.isEmpty ? "Sağ üstteki + ile ilk öğrencini ekle." : "")
                            .padding(.top, 40)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationTitle("Öğrenciler")
            .searchable(text: $search, prompt: "Öğrenci, ders veya sınıf ara")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showForm = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showForm) {
                StudentFormView()
            }
        }
    }
}

// MARK: - Öğrenci kartı

struct StudentCard: View {
    let student: Student

    var body: some View {
        HStack(spacing: 14) {
            StudentAvatar(student: student, size: 50)
            VStack(alignment: .leading, spacing: 5) {
                Text(student.name)
                    .font(.headline)
                    .fontDesign(.serif)
                    .foregroundStyle(Theme.ink)
                Text("\(student.subject) • \(student.grade)")
                    .font(.caption)
                    .foregroundStyle(Theme.inkSoft)
                HStack(spacing: 6) {
                    Chip(text: "\(Fmt.money(student.hourlyRate))/sa", tint: Theme.board)
                    Chip(text: "\(student.completedLessons.count) ders", tint: Theme.blue)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 6) {
                BalanceBadge(balance: student.balance)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.inkSoft.opacity(0.5))
            }
        }
        .card(14)
    }
}

// MARK: - Öğrenci formu (ekle / düzenle)

struct StudentFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    var student: Student? = nil

    @State private var name: String
    @State private var subject: String
    @State private var grade: String
    @State private var phone: String
    @State private var parentName: String
    @State private var parentPhone: String
    @State private var hourlyRate: Double
    @State private var startDate: Date
    @State private var colorIndex: Int
    @State private var notes: String

    private let subjectSuggestions = ["Matematik", "Fizik", "Kimya", "Biyoloji", "İngilizce", "Türkçe", "Edebiyat", "Tarih"]

    init(student: Student? = nil) {
        self.student = student
        _name = State(initialValue: student?.name ?? "")
        _subject = State(initialValue: student?.subject ?? "")
        _grade = State(initialValue: student?.grade ?? "")
        _phone = State(initialValue: student?.phone ?? "")
        _parentName = State(initialValue: student?.parentName ?? "")
        _parentPhone = State(initialValue: student?.parentPhone ?? "")
        _hourlyRate = State(initialValue: student?.hourlyRate ?? 0)
        _startDate = State(initialValue: student?.startDate ?? Date())
        _colorIndex = State(initialValue: student?.colorIndex ?? Int.random(in: 0..<Theme.palette.count))
        _notes = State(initialValue: student?.notes ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Öğrenci") {
                    TextField("Ad Soyad", text: $name)
                    TextField("Ders (ör. Matematik)", text: $subject)
                    if subject.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(subjectSuggestions, id: \.self) { s in
                                    Button(s) { subject = s }
                                        .font(.caption.weight(.semibold))
                                        .buttonStyle(.bordered)
                                        .buttonBorderShape(.capsule)
                                        .controlSize(.mini)
                                        .tint(Theme.board)
                                }
                            }
                        }
                    }
                    TextField("Sınıf (ör. 11. Sınıf)", text: $grade)
                }

                Section("Ücret") {
                    HStack {
                        Text("Saatlik ücret")
                        Spacer()
                        TextField("0", value: $hourlyRate, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 110)
                        Text("₺")
                            .foregroundStyle(Theme.inkSoft)
                    }
                }

                Section("İletişim") {
                    TextField("Öğrenci telefonu", text: $phone)
                        .keyboardType(.phonePad)
                    TextField("Veli adı", text: $parentName)
                    TextField("Veli telefonu", text: $parentPhone)
                        .keyboardType(.phonePad)
                }

                Section("Diğer") {
                    DatePicker("Başlangıç tarihi", selection: $startDate, displayedComponents: .date)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Renk")
                        HStack(spacing: 10) {
                            ForEach(0..<Theme.palette.count, id: \.self) { i in
                                Circle()
                                    .fill(Theme.palette[i])
                                    .frame(width: 30, height: 30)
                                    .overlay {
                                        if i == colorIndex {
                                            Image(systemName: "checkmark")
                                                .font(.caption.weight(.black))
                                                .foregroundStyle(.white)
                                        }
                                    }
                                    .onTapGesture { colorIndex = i }
                            }
                        }
                    }
                    TextField("Notlar (hedef, seviye, vb.)", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.paper)
            .navigationTitle(student == nil ? "Yeni Öğrenci" : "Öğrenciyi Düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func save() {
        if let student {
            student.name = name
            student.subject = subject
            student.grade = grade
            student.phone = phone
            student.parentName = parentName
            student.parentPhone = parentPhone
            student.hourlyRate = hourlyRate
            student.startDate = startDate
            student.colorIndex = colorIndex
            student.notes = notes
        } else {
            let new = Student(name: name,
                              subject: subject,
                              grade: grade,
                              phone: phone,
                              parentName: parentName,
                              parentPhone: parentPhone,
                              hourlyRate: hourlyRate,
                              startDate: startDate,
                              colorIndex: colorIndex,
                              notes: notes)
            context.insert(new)
        }
        try? context.save()
        dismiss()
    }
}
