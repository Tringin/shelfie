import AppKit
import Observation

/// Looks at the latest GitHub release and tells you when there is a newer version.
/// It only asks GitHub for the release list: nothing about you or your shortcuts is sent.
@MainActor
@Observable
final class UpdateChecker {
    static let shared = UpdateChecker()

    struct Release: Equatable {
        let version: String
        let page: URL
    }

    /// A newer release, if one was found.
    var available: Release?
    var isChecking = false

    static let releasesPage = URL(string: "https://github.com/zeaiso/shelfie/releases/latest")!
    private static let api = URL(string: "https://api.github.com/repos/zeaiso/shelfie/releases/latest")!
    private static let lastCheckKey = "lastUpdateCheck"

    var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    /// Installed with Homebrew? Then `brew upgrade` is the way to update.
    var installedWithHomebrew: Bool {
        ["/opt/homebrew/Caskroom/shelfie", "/usr/local/Caskroom/shelfie"]
            .contains { FileManager.default.fileExists(atPath: $0) }
    }

    /// Checks at most once a day, if the setting is on.
    func checkIfDue() {
        let d = UserDefaults.standard
        guard d.object(forKey: Prefs.checkForUpdates) as? Bool ?? true else { return }
        if let last = d.object(forKey: Self.lastCheckKey) as? Date, Date().timeIntervalSince(last) < 24 * 60 * 60 { return }
        Task { await check(userInitiated: false) }
    }

    /// The menu command: always checks and always answers.
    func checkNow() {
        Task { await check(userInitiated: true) }
    }

    func openDownload() {
        NSWorkspace.shared.open(available?.page ?? Self.releasesPage)
    }

    private func check(userInitiated: Bool) async {
        guard !isChecking else { return }
        isChecking = true
        defer { isChecking = false }
        do {
            var request = URLRequest(url: Self.api, timeoutInterval: 15)
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.setValue("Shelfie", forHTTPHeaderField: "User-Agent")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            let json = try JSONDecoder().decode(GitHubRelease.self, from: data)
            UserDefaults.standard.set(Date(), forKey: Self.lastCheckKey)
            let latest = Self.clean(json.tag_name)
            if Self.isNewer(latest, than: currentVersion) {
                available = Release(version: latest, page: URL(string: json.html_url) ?? Self.releasesPage)
                if userInitiated { showUpdateAlert() }
            } else {
                available = nil
                if userInitiated { showAlert("You're up to date", "Shelfie \(currentVersion) is the newest version.") }
            }
        } catch {
            if userInitiated { showAlert("Couldn't check for updates", "GitHub didn't answer. Check your connection and try again.") }
        }
    }

    func showUpdateAlert() {
        guard let release = available else { return }
        let alert = NSAlert()
        alert.messageText = "Shelfie \(release.version) is available"
        alert.informativeText = installedWithHomebrew
            ? "You have \(currentVersion). Update with: brew upgrade --cask shelfie"
            : "You have \(currentVersion). Download the new version and drag it into Applications."
        alert.addButton(withTitle: installedWithHomebrew ? "Copy Command" : "Download")
        alert.addButton(withTitle: "Later")
        if alert.runModal() == .alertFirstButtonReturn {
            if installedWithHomebrew {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString("brew upgrade --cask shelfie", forType: .string)
            } else {
                openDownload()
            }
        }
    }

    private func showAlert(_ title: String, _ text: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        alert.runModal()
    }

    // MARK: - Versions

    private struct GitHubRelease: Decodable {
        let tag_name: String
        let html_url: String
    }

    nonisolated static func clean(_ tag: String) -> String {
        tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
    }

    /// Compares versions like 0.1.0 and 0.10.2 number by number.
    nonisolated static func isNewer(_ a: String, than b: String) -> Bool {
        let x = clean(a).split(separator: ".").map { Int($0) ?? 0 }
        let y = clean(b).split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(x.count, y.count) {
            let l = i < x.count ? x[i] : 0, r = i < y.count ? y[i] : 0
            if l != r { return l > r }
        }
        return false
    }
}
