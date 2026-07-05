//
//  StudentDetailView.swift
//  One — Ders Defteri
//
//  Öğrenci profili: dersler, ödemeler, ödevler ve iletişim bilgileri.
//

import SwiftUI
import SwiftData

struct StudentDetailView: View {
    @Bindable var student: Student
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private enum DetailTab: String, CaseIterable {
        case lessons = "Dersler"
        case payments = "Ödemeler"
        case homework = "Ödevler"
        case info = "Bilgi"
    }

    @State private var tab: DetailTab = .lessons
    @State private var showEdit = false
    @State private var showLessonForm = false
    @State private var showPaymentForm = false
    @State private var showHomeworkForm = false
    @State private var editingLesson: Lesson?
    @State private var confirmDelete = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header
                statsRow
                balanceBanner
                Picker("Bölüm", selection: $tab) {
                    ForEach(DetailTab.allCases, id: \.self) { t in
                        Text(t.rawValue).tag(t)
                    }
                }
                .pickerStyle(.segmented)

                switch tab {
                case .lessons: lessonsTab
                case .payments: paymentsTab
                case .homework: homeworkTab
                case .info: infoTab
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .background(Theme.paper.ignoresSafeArea())
        .navigationTitle(student.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button { showLessonForm = true } label: { Label("Ders Ekle", systemImage: "calendar.badge.plus") }
                    Button { showPaymentForm = true } label: { Label("Ödeme Al", systemImage: "turkishlirasign.circle") }
                    Button { showHomeworkForm = true } label: { Label("Ödev Ver", systemImage: "book") }
                    Divider()
                    Button { showEdit = true } label: { Label("Düzenle", systemImage: "pencil") }
                    Button(role: .destructive) { confirmDelete = true } label: { Label("Öğrenciyi Sil", systemImage: "trash") }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .confirmationDialog("\(student.name) ve tüm ders/ödeme/ödev kayıtları silinecek. Emin misin?",
                            isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Sil", role: .destructive) {
                context.delete(student)
                try? context.save()
                dismiss()
            }
            Button("Vazgeç", role: .cancel) {}
        }
        .sheet(isPresented: $showEdit) { StudentFormView(student: student) }
        .sheet(isPresented: $showLessonForm) { LessonFormView(defaultStudent: student) }
        .sheet(isPresented: $showPaymentForm) { PaymentFormView(student: student) }
        .sheet(isPresented: $showHomeworkForm) { HomeworkFormView(defaultStudent: student) }
        .sheet(item: $editingLesson) { lesson in
            LessonFormView(lesson: lesson)
        }
    }

    // MARK: - Başlık

    private var header: some View {
        HStack(spacing: 16) {
            StudentAvatar(student: student, size: 64)
            VStack(alignment: .leading, spacing: 6) {
                Text(student.name)
                    .font(.title3.weight(.bold))
                    .fontDesign(.serif)
                    .foregroundStyle(Theme.ink)
                HStack(spacing: 6) {
                    Chip(text: student.subject.isEmpty ? "Ders yok" : student.subject, tint: student.color, filled: true)
                    if !student.grade.isEmpty {
                        Chip(text: student.grade, tint: Theme.inkSoft)
                    }
                }
                Text("Saatlik ücret: \(Fmt.money(student.hourlyRate)) • Başlangıç: \(Fmt.dayMonthShort.string(from: student.startDate))")
                    .font(.caption)
                    .foregroundStyle(Theme.inkSoft)
            }
            Spacer()
        }
        .card()
        .padding(.top, 8)
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            miniStat(value: "\(student.completedLessons.count)", label: "İşlenen Ders")
            miniStat(value: Fmt.hours(student.totalMinutes), label: "Toplam Süre")
            miniStat(value: Fmt.money(student.totalEarned), label: "Hak Edilen")
        }
    }

    private func miniStat(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline.weight(.bold))
                .fontDesign(.serif)
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.caption2)
                .foregroundStyle(Theme.inkSoft)
        }
        .frame(maxWidth: .infinity)
        .card(12)
    }

    @ViewBuilder
    private var balanceBanner: some View {
        if student.balance > 0.5 {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.white)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Bekleyen ödeme: \(Fmt.money(student.balance))")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                    Text("\(Fmt.money(student.totalPaid)) ödendi / \(Fmt.money(student.totalEarned)) hak edildi")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
                Button("Ödeme Al") { showPaymentForm = true }
                    .font(.caption.weight(.bold))
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .controlSize(.small)
                    .tint(.white.opacity(0.22))
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.red))
        } else {
            HStack {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(Theme.green)
                Text(student.balance < -0.5
                     ? "Avans var: \(Fmt.money(-student.balance))"
                     : "Tüm ödemeler alındı")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                Spacer()
            }
            .card(14)
        }
    }

    // MARK: - Dersler sekmesi

    private var lessonsTab: some View {
        VStack(spacing: 10) {
            if sortedLessons.isEmpty {
                EmptyStateView(icon: "calendar", title: "Ders kaydı yok",
                               message: "Sağ üst menüden ders ekleyebilirsin.")
            } else {
                ForEach(sortedLessons) { lesson in
                    LessonRow(lesson: lesson, showDate: true)
                        .onTapGesture { editingLesson = lesson }
                        .contextMenu {
                            ForEach(LessonStatus.allCases, id: \.self) { status in
                                if status != lesson.status {
                                    Button {
                                        lesson.status = status
                                        try? context.save()
                                    } label: {
                                        Label(status.title, systemImage: status.icon)
                                    }
                                }
                            }
                            Divider()
                            Button(role: .destructive) {
                                context.delete(lesson)
                                try? context.save()
                            } label: {
                                Label("Sil", systemImage: "trash")
                            }
                        }
                }
            }
        }
    }

    private var sortedLessons: [Lesson] {
        student.allLessons.sorted { $0.date > $1.date }
    }

    // MARK: - Ödemeler sekmesi

    private var paymentsTab: some View {
        VStack(spacing: 10) {
            if sortedPayments.isEmpty {
                EmptyStateView(icon: "turkishlirasign.circle", title: "Ödeme kaydı yok")
            } else {
                ForEach(sortedPayments) { payment in
                    PaymentRow(payment: payment, showStudent: false)
                        .contextMenu {
                            Button(role: .destructive) {
                                context.delete(payment)
                                try? context.save()
                            } label: {
                                Label("Sil", systemImage: "trash")
                            }
                        }
                }
            }
        }
    }

    private var sortedPayments: [Payment] {
        student.allPayments.sorted { $0.date > $1.date }
    }

    // MARK: - Ödevler sekmesi

    private var homeworkTab: some View {
        VStack(spacing: 10) {
            if sortedHomeworks.isEmpty {
                EmptyStateView(icon: "book", title: "Ödev yok")
            } else {
                ForEach(sortedHomeworks) { hw in
                    HStack(spacing: 12) {
                        Button {
                            hw.isDone.toggle()
                            hw.doneDate = hw.isDone ? Date() : nil
                            try? context.save()
                        } label: {
                            Image(systemName: hw.isDone ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(hw.isDone ? Theme.green : Theme.inkSoft)
                        }
                        .buttonStyle(.plain)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(hw.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.ink)
                                .strikethrough(hw.isDone)
                            Text(hw.isLate ? "Gecikti! Son: \(Fmt.dayMonthShort.string(from: hw.dueDate))"
                                           : "Son: \(Fmt.dayMonthShort.string(from: hw.dueDate))")
                                .font(.caption)
                                .foregroundStyle(hw.isLate ? Theme.red : Theme.inkSoft)
                        }
                        Spacer()
                    }
                    .card(12)
                    .contextMenu {
                        Button(role: .destructive) {
                            context.delete(hw)
                            try? context.save()
                        } label: {
                            Label("Sil", systemImage: "trash")
                        }
                    }
                }
            }
        }
    }

    private var sortedHomeworks: [Homework] {
        student.allHomeworks.sorted { $0.dueDate > $1.dueDate }
    }

    // MARK: - Bilgi sekmesi

    private var infoTab: some View {
        VStack(spacing: 10) {
            infoRow(icon: "phone.fill", label: "Öğrenci", value: student.phone)
            infoRow(icon: "person.fill", label: "Veli", value: student.parentName)
            infoRow(icon: "phone.fill", label: "Veli Telefonu", value: student.parentPhone)
            infoRow(icon: "calendar", label: "Başlangıç", value: Fmt.long.string(from: student.startDate))
            if !student.notes.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Notlar", systemImage: "note.text")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.inkSoft)
                    Text(student.notes)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .card(14)
            }
        }
    }

    private func infoRow(icon: String, label: String, value: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(Theme.board)
                .frame(width: 28)
            Text(label)
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)
            Spacer()
            Text(value.isEmpty ? "—" : value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.ink)
        }
        .card(14)
    }
}

// MARK: - Ödeme satırı (ortak)

struct PaymentRow: View {
    let payment: Payment
    var showStudent: Bool = true

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: payment.method.icon)
                .font(.subheadline)
                .foregroundStyle(Theme.green)
                .frame(width: 36, height: 36)
                .background(Circle().fill(Theme.green.opacity(0.12)))
            VStack(alignment: .leading, spacing: 2) {
                Text(showStudent ? (payment.student?.name ?? "—") : payment.method.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Theme.inkSoft)
                    .lineLimit(1)
            }
            Spacer()
            Text("+\(Fmt.money(payment.amount))")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.green)
        }
        .card(12)
    }

    private var subtitle: String {
        var parts = [Fmt.dayMonthShort.string(from: payment.date)]
        if showStudent { parts.append(payment.method.title) }
        if !payment.note.isEmpty { parts.append(payment.note) }
        return parts.joined(separator: " • ")
    }
}
