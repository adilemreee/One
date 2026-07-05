//
//  DashboardView.swift
//  One — Ders Defteri
//
//  Özet ekranı: günün dersleri, haftalık yük, kazanç ve bekleyen alacaklar.
//

import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Lesson.date) private var lessons: [Lesson]
    @Query(sort: \Student.name) private var students: [Student]
    @Query(sort: \Homework.dueDate) private var homeworks: [Homework]

    @State private var payingStudent: Student?
    @State private var showResetConfirm = false
    @State private var showSettings = false
    @State private var showStudentForm = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    if students.isEmpty {
                        welcomeContent
                    } else {
                        headerBoard
                        statsGrid
                        todaySection
                        upcomingSection
                        debtorsSection
                        homeworkSection
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationTitle("Ders Defteri")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        ReportsView()
                    } label: {
                        Image(systemName: "chart.bar.xaxis")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showSettings = true
                        } label: {
                            Label("Ayarlar", systemImage: "gearshape")
                        }
                        Divider()
                        Button(role: .destructive) {
                            showResetConfirm = true
                        } label: {
                            Label("Tüm Verileri Sil", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .confirmationDialog("Tüm öğrenciler, dersler, ödemeler ve ödevler silinecek. Emin misin?",
                                isPresented: $showResetConfirm, titleVisibility: .visible) {
                Button("Hepsini Sil", role: .destructive) { deleteAllData() }
                Button("Vazgeç", role: .cancel) {}
            }
            .sheet(item: $payingStudent) { student in
                PaymentFormView(student: student)
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .sheet(isPresented: $showStudentForm) {
                StudentFormView()
            }
        }
    }

    // MARK: - Hoş geldin (boş başlangıç)

    private var welcomeContent: some View {
        VStack(spacing: 22) {
            Chalkboard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Hoş geldin Öğretmenim 👋")
                        .font(.title2.weight(.bold))
                        .fontDesign(.serif)
                        .foregroundStyle(.white)
                    Text("Ders Defteri; özel ders programını, ücretleri, ödemeleri ve ödevleri tek yerden takip etmen için hazır. İlk öğrencini ekleyerek başla.")
                        .font(.subheadline)
                        .fontDesign(.serif)
                        .italic()
                        .foregroundStyle(.white.opacity(0.88))
                }
            }
            .padding(.top, 4)

            VStack(spacing: 10) {
                featureRow(icon: "graduationcap.fill", tint: Theme.blue,
                           title: "Öğrenci kartları",
                           text: "Ders, sınıf, saatlik ücret ve veli bilgileri")
                featureRow(icon: "calendar", tint: Theme.amber,
                           title: "Haftalık program",
                           text: "Dersleri planla, işle ya da iptal et")
                featureRow(icon: "turkishlirasign.circle.fill", tint: Theme.green,
                           title: "Ödeme takibi",
                           text: "Kim ne kadar ödedi, kimde bakiye kaldı")
                featureRow(icon: "bell.badge.fill", tint: Theme.red,
                           title: "Ders hatırlatıcıları",
                           text: "Ders yaklaşınca bildirim al")
                featureRow(icon: "icloud.fill", tint: Theme.board,
                           title: "iCloud yedekleme",
                           text: "Verilerin cihazların arasında eşitlenir")
            }

            Button {
                showStudentForm = true
            } label: {
                Label("İlk Öğrencini Ekle", systemImage: "plus")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.board)
        }
    }

    private func featureRow(icon: String, tint: Color, title: String, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 36, height: 36)
                .background(Circle().fill(tint.opacity(0.12)))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .fontDesign(.serif)
                    .foregroundStyle(Theme.ink)
                Text(text)
                    .font(.caption)
                    .foregroundStyle(Theme.inkSoft)
            }
            Spacer()
        }
        .card(12)
    }

    // MARK: - Kara tahta başlık

    private var headerBoard: some View {
        Chalkboard {
            VStack(alignment: .leading, spacing: 6) {
                Text(Fmt.long.string(from: Date()) + " · " + Fmt.weekday.string(from: Date()))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.65))
                Text(greeting)
                    .font(.title2.weight(.bold))
                    .fontDesign(.serif)
                    .foregroundStyle(.white)
                Text(todaySummary)
                    .font(.subheadline)
                    .fontDesign(.serif)
                    .italic()
                    .foregroundStyle(.white.opacity(0.88))
            }
        }
        .padding(.top, 4)
    }

    private var greeting: String {
        let hour = Calendar.tr.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Günaydın Öğretmenim 👋"
        case 12..<18: return "İyi dersler Öğretmenim 👋"
        default: return "İyi akşamlar Öğretmenim 👋"
        }
    }

    private var todaySummary: String {
        let active = todayLessons.filter { $0.status != .cancelled }
        if active.isEmpty { return "Bugün ders yok — kendine bir çay ısmarla ☕️" }
        let minutes = active.reduce(0) { $0 + $1.duration }
        let expected = active.reduce(0.0) { $0 + $1.fee }
        return "Bugün \(active.count) ders • \(Fmt.hours(minutes)) • \(Fmt.money(expected))"
    }

    // MARK: - İstatistikler

    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
            StatCard(icon: "sun.max.fill", title: "Bugünkü Ders",
                     value: "\(todayLessons.filter { $0.status != .cancelled }.count)",
                     tint: Theme.amber)
            StatCard(icon: "clock.fill", title: "Bu Hafta",
                     value: Fmt.hours(weekMinutes),
                     tint: Theme.blue)
            StatCard(icon: "banknote.fill", title: "Bu Ay Kazanç",
                     value: Fmt.money(monthEarned),
                     tint: Theme.green)
            StatCard(icon: "exclamationmark.circle.fill", title: "Bekleyen Alacak",
                     value: Fmt.money(pendingTotal),
                     tint: Theme.red)
        }
    }

    // MARK: - Bugünün dersleri

    private var todaySection: some View {
        VStack(spacing: 10) {
            SectionHeader(title: "Bugünün Dersleri", systemImage: "sun.max.fill")
            if todayLessons.isEmpty {
                EmptyStateView(icon: "moon.zzz", title: "Bugün ders yok",
                               message: "Program sekmesinden yeni ders ekleyebilirsin.")
            } else {
                ForEach(todayLessons) { lesson in
                    dashboardLessonRow(lesson)
                }
            }
        }
    }

    private func dashboardLessonRow(_ lesson: Lesson) -> some View {
        HStack(spacing: 10) {
            LessonRow(lesson: lesson)
            if lesson.status == .planned {
                Button {
                    lesson.status = .completed
                    try? context.save()
                } label: {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(Theme.green)
                }
                .buttonStyle(.plain)
            }
        }
        .contextMenu { statusMenu(for: lesson) }
    }

    @ViewBuilder
    private func statusMenu(for lesson: Lesson) -> some View {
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
    }

    // MARK: - Yaklaşan dersler

    private var upcomingSection: some View {
        VStack(spacing: 10) {
            SectionHeader(title: "Yaklaşan Dersler", systemImage: "calendar.badge.clock")
            if upcomingLessons.isEmpty {
                EmptyStateView(icon: "calendar", title: "Planlanmış ders yok")
            } else {
                ForEach(upcomingLessons) { lesson in
                    LessonRow(lesson: lesson, showDate: true)
                        .contextMenu { statusMenu(for: lesson) }
                }
            }
        }
    }

    // MARK: - Ödeme bekleyenler

    @ViewBuilder
    private var debtorsSection: some View {
        if !debtors.isEmpty {
            VStack(spacing: 10) {
                SectionHeader(title: "Ödeme Bekleyenler", systemImage: "turkishlirasign")
                ForEach(debtors) { student in
                    HStack(spacing: 12) {
                        StudentAvatar(student: student, size: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(student.name)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.ink)
                            Text("\(student.completedLessons.count) işlenen ders • \(Fmt.money(student.totalPaid)) ödendi")
                                .font(.caption)
                                .foregroundStyle(Theme.inkSoft)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 4) {
                            Text(Fmt.money(student.balance))
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Theme.red)
                            Button("Ödeme Al") {
                                payingStudent = student
                            }
                            .font(.caption.weight(.bold))
                            .buttonStyle(.bordered)
                            .buttonBorderShape(.capsule)
                            .controlSize(.mini)
                            .tint(Theme.green)
                        }
                    }
                    .card(12)
                }
            }
        }
    }

    // MARK: - Aktif ödevler

    private var homeworkSection: some View {
        VStack(spacing: 10) {
            SectionHeader(title: "Aktif Ödevler", systemImage: "book.fill")
            if activeHomeworks.isEmpty {
                EmptyStateView(icon: "checkmark.seal", title: "Bekleyen ödev yok")
            } else {
                ForEach(activeHomeworks.prefix(4)) { hw in
                    HStack(spacing: 12) {
                        Circle()
                            .fill(hw.student?.color ?? Theme.inkSoft)
                            .frame(width: 8, height: 8)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(hw.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.ink)
                                .lineLimit(1)
                            Text(hw.student?.name ?? "—")
                                .font(.caption)
                                .foregroundStyle(Theme.inkSoft)
                        }
                        Spacer()
                        Text(hw.isLate ? "Gecikti!" : "Son: " + Fmt.dayMonthShort.string(from: hw.dueDate))
                            .font(.caption.weight(.bold))
                            .foregroundStyle(hw.isLate ? Theme.red : Theme.inkSoft)
                    }
                    .card(12)
                }
            }
        }
    }

    // MARK: - Hesaplamalar

    private var todayLessons: [Lesson] {
        lessons.filter { $0.date.isToday }
    }

    private var upcomingLessons: [Lesson] {
        let now = Date()
        return Array(lessons.filter { $0.status == .planned && $0.date > now && !$0.date.isToday }.prefix(3))
    }

    private var weekMinutes: Int {
        let start = Date().startOfWeek
        let end = start.adding(days: 7)
        return lessons
            .filter { $0.date >= start && $0.date < end && $0.status != .cancelled }
            .reduce(0) { $0 + $1.duration }
    }

    private var monthEarned: Double {
        let start = Date().startOfMonth
        return lessons
            .filter { $0.status == .completed && $0.date >= start }
            .reduce(0) { $0 + $1.fee }
    }

    private var pendingTotal: Double {
        students.reduce(0) { $0 + max($1.balance, 0) }
    }

    private var debtors: [Student] {
        students.filter { $0.balance > 0.5 }.sorted { $0.balance > $1.balance }
    }

    private var activeHomeworks: [Homework] {
        homeworks.filter { !$0.isDone }
    }

    private func deleteAllData() {
        for student in students { context.delete(student) }
        for lesson in lessons where lesson.student == nil { context.delete(lesson) }
        for hw in homeworks where hw.student == nil { context.delete(hw) }
        try? context.save()
    }
}
