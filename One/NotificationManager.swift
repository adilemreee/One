//
//  NotificationManager.swift
//  One — Ders Defteri
//
//  Yaklaşan dersler için yerel bildirim planlama.
//

import Foundation
import SwiftData
import UserNotifications

enum AppNotifications {
    static func requestPermissionIfNeeded() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    /// Planlanan dersler için bekleyen bildirimleri baştan kurar.
    /// Her veri kaydından sonra çağrılır; böylece eklenen, taşınan,
    /// iptal edilen veya silinen dersler her zaman güncel kalır.
    @MainActor
    static func resync(context: ModelContext) async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        let defaults = UserDefaults.standard
        let enabled = defaults.object(forKey: "remindersEnabled") as? Bool ?? true
        guard enabled else { return }
        let leadMinutes = defaults.object(forKey: "reminderMinutes") as? Int ?? 60

        let plannedRaw = LessonStatus.planned.rawValue
        let now = Date()
        var descriptor = FetchDescriptor<Lesson>(
            predicate: #Predicate { $0.statusRaw == plannedRaw && $0.date > now },
            sortBy: [SortDescriptor(\.date)]
        )
        // iOS bekleyen bildirim sayısını 64 ile sınırlar
        descriptor.fetchLimit = 60
        guard let lessons = try? context.fetch(descriptor) else { return }

        for lesson in lessons {
            let fireDate = lesson.date.addingTimeInterval(-Double(leadMinutes) * 60)
            guard fireDate > now else { continue }

            let content = UNMutableNotificationContent()
            content.title = "Yaklaşan ders 📚"
            let time = Fmt.time.string(from: lesson.date)
            let name = lesson.student?.name ?? "Öğrenci"
            let subject = lesson.student?.subject ?? ""
            content.body = subject.isEmpty
                ? "\(time) — \(name)"
                : "\(time) — \(name) • \(subject)"
            content.sound = .default

            let comps = Calendar.tr.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let request = UNNotificationRequest(identifier: UUID().uuidString,
                                                content: content,
                                                trigger: trigger)
            try? await center.add(request)
        }
    }
}
