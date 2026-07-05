//
//  SettingsView.swift
//  One — Ders Defteri
//
//  Bildirim tercihleri ve veri bilgisi.
//

import SwiftUI
import SwiftData
import UserNotifications

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @AppStorage("remindersEnabled") private var remindersEnabled = true
    @AppStorage("reminderMinutes") private var reminderMinutes = 60
    @State private var permissionDenied = false

    private let leadOptions = [15, 30, 60, 120]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Ders hatırlatıcıları", isOn: $remindersEnabled)
                    if remindersEnabled {
                        Picker("Ne kadar önce?", selection: $reminderMinutes) {
                            ForEach(leadOptions, id: \.self) { m in
                                Text(m >= 60 ? "\(m / 60) saat önce" : "\(m) dakika önce").tag(m)
                            }
                        }
                    }
                    if permissionDenied {
                        Label("Bildirim izni kapalı. iPhone Ayarlar > Bildirimler > One'dan izin verebilirsin.",
                              systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(Theme.red)
                    }
                } header: {
                    Text("Bildirimler")
                } footer: {
                    Text("Planlanan her ders için, ders saatinden önce hatırlatma bildirimi gönderilir.")
                }

                Section("Veriler") {
                    Label {
                        Text("Verilerin iCloud hesabında saklanır ve iCloud'a giriş yapılmış cihazlar arasında otomatik eşitlenir.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.inkSoft)
                    } icon: {
                        Image(systemName: "icloud.fill")
                            .foregroundStyle(Theme.blue)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.paper)
            .navigationTitle("Ayarlar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Tamam") { dismiss() }
                }
            }
            .task {
                let settings = await UNUserNotificationCenter.current().notificationSettings()
                permissionDenied = settings.authorizationStatus == .denied
            }
            .onChange(of: remindersEnabled) {
                Task { await AppNotifications.resync(context: context) }
            }
            .onChange(of: reminderMinutes) {
                Task { await AppNotifications.resync(context: context) }
            }
        }
    }
}
