//
//  Managers.swift
//  BuildingLays
//
//  Local JSON persistence (Documents directory) and real UNUserNotificationCenter
//  scheduling. No network, no account.
//

import SwiftUI
import UserNotifications

// MARK: - Persistence

final class PersistenceManager {
    static let shared = PersistenceManager()
    private let fm = FileManager.default

    private var dir: URL {
        fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    private func url(_ name: String) -> URL { dir.appendingPathComponent(name) }

    func save<T: Encodable>(_ value: T, to file: String) {
        do {
            let data = try JSONEncoder().encode(value)
            try data.write(to: url(file), options: .atomic)
        } catch {
            print("BL save error \(file): \(error)")
        }
    }

    func load<T: Decodable>(_ type: T.Type, from file: String) -> T? {
        let u = url(file)
        guard fm.fileExists(atPath: u.path) else { return nil }
        do {
            let data = try Data(contentsOf: u)
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            print("BL load error \(file): \(error)")
            return nil
        }
    }
}

// MARK: - Notifications

final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()
    @Published var authorized = false

    func requestAuthorization(_ completion: ((Bool) -> Void)? = nil) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            DispatchQueue.main.async {
                self.authorized = granted
                completion?(granted)
            }
        }
    }

    func refreshStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.authorized = settings.authorizationStatus == .authorized
                    || settings.authorizationStatus == .provisional
            }
        }
    }

    /// Schedules a real local notification. Returns true once a request is queued.
    func schedule(_ reminder: Reminder, completion: ((Bool) -> Void)? = nil) {
        let body = reminder.areaTitle.isEmpty
            ? reminder.type.rawValue
            : "\(reminder.type.rawValue) — \(reminder.areaTitle)"

        let content = UNMutableNotificationContent()
        content.title = "Building Lays"
        content.body = body
        content.sound = .default

        let trigger: UNNotificationTrigger
        if reminder.repeatsWeekly {
            var comps = Calendar.current.dateComponents([.weekday, .hour, .minute], from: reminder.date)
            comps.second = 0
            trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        } else {
            let interval = max(2, reminder.date.timeIntervalSinceNow)
            trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        }

        let request = UNNotificationRequest(identifier: reminder.notifID, content: content, trigger: trigger)

        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            let go = {
                center.add(request) { _ in
                    DispatchQueue.main.async { completion?(true) }
                }
            }
            if settings.authorizationStatus == .notDetermined {
                self.requestAuthorization { _ in go() }
            } else {
                go()
            }
        }
    }

    func cancel(_ id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }

    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}

// MARK: - Image utilities

enum ImageTools {
    /// Downscale + JPEG-compress so photos stay light inside the JSON store.
    static func compress(_ image: UIImage, maxDimension: CGFloat = 1100, quality: CGFloat = 0.6) -> Data? {
        let size = image.size
        let scale = min(1, maxDimension / max(size.width, size.height))
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        let scaled = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: newSize)) }
        return scaled.jpegData(compressionQuality: quality)
    }
}
