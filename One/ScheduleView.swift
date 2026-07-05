//
//  ScheduleView.swift
//  One — Ders Defteri
//
//  Haftalık ders programı ve ders ekleme/düzenleme formu.
//

import SwiftUI
import SwiftData

struct ScheduleView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Lesson.date) private var lessons: [Lesson]

    @State private var selectedDate = Date()
    @State private var showForm = false
    @State private var editingLesson: Lesson?

    private var weekStart: Date { selectedDate.startOfWeek }
    private var weekDays: [Date] { (0..<7).map { weekStart.adding(days: $0) } }

    private var dayLessons: [Lesson] {
        lessons.filter { $0.date.isSameDay(as: selectedDate) }
    }

    private var weekLessons: [Lesson] {
        let end = weekStart.adding(days: 7)
        return lessons.filter { $0.date >= weekStart && $0.date < end && $0.status != .cancelled }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                weekHeader
                dayStrip
                ScrollView {
                    VStack(spacing: 12) {
                        dayTitle
                        if dayLessons.isEmpty {
                            EmptyStateView(icon: "moon.zzz",
                                           title: "Bu gün ders yok",
                                           message: "Sağ üstteki + ile ders ekleyebilirsin.")
                        } else {
                            ForEach(dayLessons) { lesson in
                                ScheduleLessonCard(lesson: lesson) {
                                    editingLesson = lesson
                                }
                            }
                        }
                        weekSummary
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 24)
                }
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationTitle("Program")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Bugün") {
                        withAnimation { selectedDate = Date() }
                    }
                    .disabled(selectedDate.isToday)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showForm = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showForm) {
                LessonFormView(defaultDate: selectedDate)
            }
            .sheet(item: $editingLesson) { lesson in
                LessonFormView(lesson: lesson)
            }
        }
    }

    // MARK: - Hafta gezinme

    private var weekHeader: some View {
        HStack {
            Button {
                withAnimation { selectedDate = selectedDate.adding(days: -7) }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.subheadline.weight(.bold))
            }
            Spacer()
            Text("\(Fmt.dayMonthShort.string(from: weekStart)) – \(Fmt.dayMonthShort.string(from: weekStart.adding(days: 6)))")
                .font(.headline)
                .fontDesign(.serif)
                .foregroundStyle(Theme.ink)
            Spacer()
            Button {
                withAnimation { selectedDate = selectedDate.adding(days: 7) }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.bold))
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
    }

    private var dayStrip: some View {
        HStack(spacing: 6) {
            ForEach(weekDays, id: \.self) { day in
                dayCell(day)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }

    private func dayCell(_ day: Date) -> some View {
        let isSelected = day.isSameDay(as: selectedDate)
        let dayLs = lessons.filter { $0.date.isSameDay(as: day) && $0.status != .cancelled }
        return Button {
            withAnimation(.snappy) { selectedDate = day }
        } label: {
            VStack(spacing: 4) {
                Text(Fmt.weekdayShort.string(from: day))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(isSelected ? .white.opacity(0.8) : Theme.inkSoft)
                Text("\(Calendar.tr.component(.day, from: day))")
                    .font(.headline.weight(.bold))
                    .fontDesign(.serif)
                    .foregroundStyle(isSelected ? .white : Theme.ink)
                HStack(spacing: 3) {
                    ForEach(Array(dayLs.prefix(3).enumerated()), id: \.offset) { _, lesson in
                        Circle()
                            .fill(isSelected ? .white : (lesson.student?.color ?? Theme.inkSoft))
                            .frame(width: 4, height: 4)
                    }
                }
                .frame(height: 5)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected ? Theme.board : Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(day.isToday && !isSelected ? Theme.amber : Theme.line,
                            lineWidth: day.isToday && !isSelected ? 1.8 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var dayTitle: some View {
        HStack {
            Text("\(Fmt.dayMonth.string(from: selectedDate)) \(Fmt.weekday.string(from: selectedDate))")
                .font(.subheadline.weight(.bold))
                .fontDesign(.serif)
                .foregroundStyle(Theme.ink)
            if selectedDate.isToday {
                Chip(text: "Bugün", tint: Theme.amber, filled: true)
            }
            Spacer()
            if !dayLessons.isEmpty {
                Text("\(dayLessons.count) ders")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.inkSoft)
            }
        }
    }

    @ViewBuilder
    private var weekSummary: some View {
        if !weekLessons.isEmpty {
            let minutes = weekLessons.reduce(0) { $0 + $1.duration }
            let expected = weekLessons.reduce(0.0) { $0 + $1.fee }
            Chalkboard {
                HStack(spacing: 16) {
                    Image(systemName: "sum")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.85))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Bu haftanın özeti")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.65))
                        Text("\(weekLessons.count) ders • \(Fmt.hours(minutes)) • \(Fmt.money(expected))")
                            .font(.subheadline.weight(.bold))
                            .fontDesign(.serif)
                            .foregroundStyle(.white)
                    }
                    Spacer()
                }
            }
            .padding(.top, 6)
        }
    }
}

// MARK: - Program ders kartı

struct ScheduleLessonCard: View {
    @Environment(\.modelContext) private var context
    let lesson: Lesson
    var onEdit: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(spacing: 2) {
                Text(Fmt.time.string(from: lesson.date))
                    .font(.headline.weight(.bold))
                    .fontDesign(.serif)
                    .foregroundStyle(Theme.ink)
                Text(Fmt.time.string(from: lesson.endDate))
                    .font(.caption)
                    .foregroundStyle(Theme.inkSoft)
            }
            .frame(width: 56)

            Capsule()
                .fill(lesson.student?.color ?? Theme.inkSoft)
                .frame(width: 4, height: 46)

            VStack(alignment: .leading, spacing: 4) {
                Text(lesson.student?.name ?? "—")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.ink)
                HStack(spacing: 6) {
                    if let subject = lesson.student?.subject, !subject.isEmpty {
                        Chip(text: subject, tint: lesson.student?.color ?? Theme.inkSoft)
                    }
                    if !lesson.topic.isEmpty {
                        Text(lesson.topic)
                            .font(.caption)
                            .foregroundStyle(Theme.inkSoft)
                            .lineLimit(1)
                    }
                }
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 5) {
                Text(Fmt.money(lesson.fee))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.ink)
                StatusChip(status: lesson.status)
            }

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
        .card(14)
        .contentShape(Rectangle())
        .onTapGesture { onEdit() }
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
            Button { onEdit() } label: { Label("Düzenle", systemImage: "pencil") }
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

// MARK: - Ders formu (ekle / düzenle)

struct LessonFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Student.name) private var students: [Student]

    var lesson: Lesson? = nil
    var defaultStudent: Student? = nil
    var defaultDate: Date = Date()

    @State private var studentID: PersistentIdentifier?
    @State private var day: Date
    @State private var time: Date
    @State private var duration: Int
    @State private var status: LessonStatus
    @State private var topic: String
    @State private var note: String
    @State private var useCustomFee: Bool
    @State private var customFee: Double
    @State private var repeatWeeks: Int = 0

    init(lesson: Lesson? = nil, defaultStudent: Student? = nil, defaultDate: Date = Date()) {
        self.lesson = lesson
        self.defaultStudent = defaultStudent
        self.defaultDate = defaultDate

        let initialStudent = lesson?.student ?? defaultStudent
        _studentID = State(initialValue: initialStudent?.persistentModelID)
        _day = State(initialValue: lesson?.date ?? defaultDate)

        if let lesson {
            _time = State(initialValue: lesson.date)
            _status = State(initialValue: lesson.status)
        } else {
            var comps = Calendar.tr.dateComponents([.year, .month, .day], from: defaultDate)
            comps.hour = 17
            comps.minute = 0
            _time = State(initialValue: Calendar.tr.date(from: comps) ?? defaultDate)
            _status = State(initialValue: .planned)
        }
        _duration = State(initialValue: lesson?.duration ?? 60)
        _topic = State(initialValue: lesson?.topic ?? "")
        _note = State(initialValue: lesson?.note ?? "")
        _useCustomFee = State(initialValue: lesson?.feeOverride != nil)
        _customFee = State(initialValue: lesson?.feeOverride ?? 0)
    }

    private var selectedStudent: Student? {
        students.first { $0.persistentModelID == studentID }
    }

    private var durationOptions: [Int] {
        Array(Set([45, 60, 90, 120, 150, 180] + [duration])).sorted()
    }

    private var defaultFee: Double {
        Double(duration) / 60.0 * (selectedStudent?.hourlyRate ?? 0)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Ders") {
                    Picker("Öğrenci", selection: $studentID) {
                        Text("Seçiniz").tag(nil as PersistentIdentifier?)
                        ForEach(students.filter { !$0.isArchived }) { s in
                            Text("\(s.name) — \(s.subject)").tag(Optional(s.persistentModelID))
                        }
                    }
                    DatePicker("Tarih", selection: $day, displayedComponents: .date)
                    DatePicker("Saat", selection: $time, displayedComponents: .hourAndMinute)
                    Picker("Süre", selection: $duration) {
                        ForEach(durationOptions, id: \.self) { d in
                            Text("\(d) dk").tag(d)
                        }
                    }
                    Picker("Durum", selection: $status) {
                        ForEach(LessonStatus.allCases, id: \.self) { s in
                            Text(s.title).tag(s)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("İçerik") {
                    TextField("Konu (ör. Türev)", text: $topic)
                    TextField("Not", text: $note, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("Ücret") {
                    LabeledContent("Standart ücret", value: Fmt.money(defaultFee))
                    Toggle("Derse özel ücret", isOn: $useCustomFee)
                    if useCustomFee {
                        HStack {
                            Text("Özel ücret")
                            Spacer()
                            TextField("0", value: $customFee, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 110)
                            Text("₺")
                                .foregroundStyle(Theme.inkSoft)
                        }
                    }
                }

                if lesson == nil {
                    Section("Tekrar") {
                        Stepper(repeatWeeks == 0 ? "Tekrar yok"
                                                 : "Sonraki \(repeatWeeks) hafta aynı gün/saat",
                                value: $repeatWeeks, in: 0...12)
                    }
                }

                if let lesson {
                    Section {
                        Button("Dersi Sil", role: .destructive) {
                            context.delete(lesson)
                            try? context.save()
                            dismiss()
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.paper)
            .navigationTitle(lesson == nil ? "Yeni Ders" : "Dersi Düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") { save() }
                        .disabled(studentID == nil)
                }
            }
        }
    }

    private func save() {
        guard let student = selectedStudent else { return }
        let cal = Calendar.tr
        var comps = cal.dateComponents([.year, .month, .day], from: day)
        let t = cal.dateComponents([.hour, .minute], from: time)
        comps.hour = t.hour
        comps.minute = t.minute
        let start = cal.date(from: comps) ?? day
        let fee: Double? = useCustomFee ? customFee : nil

        if let lesson {
            lesson.student = student
            lesson.date = start
            lesson.duration = duration
            lesson.status = status
            lesson.topic = topic
            lesson.note = note
            lesson.feeOverride = fee
        } else {
            for i in 0...repeatWeeks {
                let lessonDate = start.adding(days: 7 * i)
                let new = Lesson(date: lessonDate,
                                 duration: duration,
                                 status: i == 0 ? status : .planned,
                                 topic: i == 0 ? topic : "",
                                 note: i == 0 ? note : "",
                                 feeOverride: fee)
                context.insert(new)
                new.student = student
            }
        }
        try? context.save()
        dismiss()
    }
}
