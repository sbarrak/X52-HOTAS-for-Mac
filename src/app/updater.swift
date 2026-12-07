// "Update and restart": downloads the release's disk image, checks that it is signed with the project's key and
// holds this app at the newer version, puts it where this app is and opens it again. The person asks for it; nothing
// is downloaded or installed by itself. Any failure leaves the running app as it is.
import AppKit

final class Updater: NSObject {
    static let shared = Updater()

    /// The project's public signing key, built into the app. Without it the app only points to the release page.
    static var publicKey: String? {
        Bundle.main.url(forResource: "update-public-key", withExtension: "txt")
            .flatMap { try? String(contentsOf: $0, encoding: .utf8) }
    }

    /// Whether this copy can replace itself with that release.
    static func canUpdate(_ r: UpdateCheck.Release) -> Bool {
        let app = Bundle.main.bundleURL, fm = FileManager.default
        return r.dmg != nil && r.signature != nil && publicKey != nil && !runningFromDownload
            && fm.isWritableFile(atPath: app.deletingLastPathComponent().path) && fm.isWritableFile(atPath: app.path)
    }

    private struct Failure: LocalizedError {
        let errorDescription: String?
        init(_ why: String) { errorDescription = why }
    }

    private var window: NSWindow?
    private let label = NSTextField(labelWithString: "")
    private let bar = NSProgressIndicator()
    private let cancelButton = NSButton(title: "Cancel", target: nil, action: nil)
    private var task: URLSessionTask?
    private var watching: NSKeyValueObservation?
    private var release: UpdateCheck.Release?   // set while an update is running

    private var workDir: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent((Bundle.main.bundleIdentifier ?? "X52Pro") + "/update", isDirectory: true)
    }

    func start(_ r: UpdateCheck.Release) {
        if release != nil { window?.makeKeyAndOrderFront(nil); return }
        guard let dmg = r.dmg, let sig = r.signature, let key = Updater.publicKey else { return }
        release = r
        show("Downloading X52 Pro \(r.version)...")
        let work = workDir
        try? FileManager.default.removeItem(at: work)
        do { try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true) }
        catch { return failed(error) }

        fetch(sig) { [weak self] signatureFile in
            guard let self = self else { return }
            guard let signature = try? String(contentsOf: signatureFile, encoding: .utf8) else {
                return self.failed(Failure("The signature could not be read."))
            }
            self.fetch(dmg) { [weak self] downloaded in
                guard let self = self else { return }
                let image = work.appendingPathComponent("update.dmg")
                do { try FileManager.default.moveItem(at: downloaded, to: image) } catch { return self.failed(error) }
                try? FileManager.default.removeItem(at: downloaded.deletingLastPathComponent())
                self.install(image, signature: signature, publicKey: key, tag: r.version)
            }
        }
    }

    /// Downloads `url`; `then` gets the file (in a folder of its own, in the work folder) on the main thread.
    private func fetch(_ url: URL, then: @escaping (URL) -> Void) {
        let keep = workDir.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let t = URLSession.shared.downloadTask(with: url) { [weak self] file, response, error in
            var result: Result<URL, Error>
            if let error = error {
                result = .failure(error)
            } else if let code = (response as? HTTPURLResponse)?.statusCode, code != 200 {
                result = .failure(Failure("The server answered \(code)."))
            } else if let file = file {
                // The downloaded file is gone when this returns: move it first.
                result = Result {
                    try FileManager.default.createDirectory(at: keep, withIntermediateDirectories: true)
                    let to = keep.appendingPathComponent("file")
                    try FileManager.default.moveItem(at: file, to: to)
                    return to
                }
            } else {
                result = .failure(Failure("Nothing was downloaded."))
            }
            DispatchQueue.main.async {
                guard let self = self, self.release != nil else { return }   // cancelled
                switch result {
                case .success(let f): then(f)
                case .failure(let e): self.failed(e)
                }
            }
        }
        task = t
        watching = t.progress.observe(\.fractionCompleted) { [weak self] p, _ in
            DispatchQueue.main.async { self?.bar.doubleValue = p.fractionCompleted }
        }
        t.resume()
    }

    private func install(_ image: URL, signature: String, publicKey: String, tag: String) {
        label.stringValue = "Checking and installing..."
        bar.isIndeterminate = true
        bar.startAnimation(nil)
        cancelButton.isEnabled = false   // from here on it runs to the end
        let app = Bundle.main.bundleURL, id = Bundle.main.bundleIdentifier ?? "", work = workDir
        DispatchQueue.global(qos: .userInitiated).async {
            let result = Result { try Updater.replace(app, with: image, signature: signature, publicKey: publicKey,
                                                       tag: tag, id: id, work: work) }
            DispatchQueue.main.async {
                try? FileManager.default.removeItem(at: work)
                switch result {
                case .success: self.reopen()
                case .failure(let e): self.failed(e)
                }
            }
        }
    }

    private static func run(_ tool: String, _ args: [String], or why: String) throws {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: tool)
        p.arguments = args
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        try p.run()
        p.waitUntilExit()
        if p.terminationStatus != 0 { throw Failure(why) }
    }

    private static func replace(_ app: URL, with image: URL, signature: String, publicKey: String, tag: String,
                                id: String, work: URL) throws {
        let fm = FileManager.default
        let data = try Data(contentsOf: image, options: .mappedIfSafe)
        guard updateSignatureValid(data, signature: signature, publicKey: publicKey) else {
            try? fm.removeItem(at: image)
            throw Failure("The download is not signed by X52 Pro, so it was not installed.")
        }
        let mount = work.appendingPathComponent("mount", isDirectory: true)
        try fm.createDirectory(at: mount, withIntermediateDirectories: true)
        try run("/usr/bin/hdiutil", ["attach", "-nobrowse", "-readonly", "-noautoopen", "-quiet",
                                     "-mountpoint", mount.path, image.path], or: "The disk image could not be opened.")
        defer { try? run("/usr/bin/hdiutil", ["detach", "-quiet", "-force", mount.path], or: "") }

        let new = mount.appendingPathComponent("X52 Pro.app")
        let info = NSDictionary(contentsOf: new.appendingPathComponent("Contents/Info.plist"))
        guard x52_acceptable_update(appVersion, tag, id, info?["CFBundleIdentifier"] as? String ?? "",
                                    info?["CFBundleShortVersionString"] as? String ?? "") != 0 else {
            throw Failure("The download does not hold the version it names, so it was not installed.")
        }
        let intact = ["--verify", "--strict"]
        try run("/usr/bin/codesign", intact + [new.path], or: "The app in the download is damaged.")

        // Copied next to this app first, so swapping the two is only a pair of renames.
        let folder = app.deletingLastPathComponent()
        let staged = folder.appendingPathComponent(".X52 Pro update.app")
        let old = folder.appendingPathComponent(".X52 Pro old.app")
        try? fm.removeItem(at: staged)
        try? fm.removeItem(at: old)
        defer { try? fm.removeItem(at: staged) }
        try run("/usr/bin/ditto", [new.path, staged.path], or: "The new app could not be copied.")
        try run("/usr/bin/codesign", intact + [staged.path], or: "The new app was not copied whole.")
        try fm.moveItem(at: app, to: old)
        do {
            try fm.moveItem(at: staged, to: app)
        } catch {
            try? fm.moveItem(at: old, to: app)
            throw error
        }
        try? fm.removeItem(at: old)
    }

    /// The app allows one copy of itself, so a small shell waits for this one to quit and then opens the new one.
    private func reopen() {
        var args = ["-c", "while /bin/kill -0 \"$0\" 2>/dev/null; do /bin/sleep 0.2; done; exec /usr/bin/open \"$@\"",
                    String(ProcessInfo.processInfo.processIdentifier)]
        if sandboxDir != nil {   // a test run stays a test run
            for name in ["X52_SANDBOX", "X52_UPDATE_FEED"] {
                if let value = ProcessInfo.processInfo.environment[name] { args += ["--env", "\(name)=\(value)"] }
            }
        }
        args.append(Bundle.main.bundleURL.path)
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = args
        do { try p.run() } catch { return failed(Failure("The new version is installed. Quit X52 Pro and open it again.")) }
        NSApp.terminate(nil)
    }

    private func failed(_ error: Error) {
        let page = release?.page
        close()
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = "X52 Pro was not updated"
        a.informativeText = error.localizedDescription + " You can download the new version from the release page."
        a.addButton(withTitle: "Open release page")
        a.addButton(withTitle: "Close")
        if a.runModal() == .alertFirstButtonReturn, let page = page { NSWorkspace.shared.open(page) }
    }

    @objc private func cancel() {
        task?.cancel()
        close()
        try? FileManager.default.removeItem(at: workDir)
    }

    private func close() {
        release = nil
        task = nil
        watching = nil
        window?.orderOut(nil)
        window = nil
    }

    private func show(_ text: String) {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 360, height: 110), styleMask: [.titled],
                         backing: .buffered, defer: false)
        w.title = "Updating X52 Pro"
        w.isReleasedWhenClosed = false
        label.stringValue = text
        label.frame = NSRect(x: 20, y: 74, width: 320, height: 18)
        bar.frame = NSRect(x: 20, y: 48, width: 320, height: 18)
        bar.isIndeterminate = false
        bar.minValue = 0
        bar.maxValue = 1
        bar.doubleValue = 0
        cancelButton.target = self
        cancelButton.action = #selector(cancel)
        cancelButton.isEnabled = true
        cancelButton.bezelStyle = .rounded
        cancelButton.frame = NSRect(x: 256, y: 8, width: 90, height: 32)
        [label, bar, cancelButton].forEach { w.contentView?.addSubview($0) }
        w.center()
        window = w
        NSApp.activate(ignoringOtherApps: true)
        w.makeKeyAndOrderFront(nil)
    }
}
