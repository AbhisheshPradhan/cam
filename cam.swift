// cam — opens a window that shows the camera. Nothing else.
// Build:  swiftc cam.swift -o cam
// Run:    cam        (runs detached — returns your prompt, survives closing the terminal)
// Quit:   close the window, press Esc / Q, or run `cam exit`
// Only one copy runs at a time; launching again brings the existing window forward.

import Cocoa
import AVFoundation

// MARK: - Command line

/// Other running copies of this same executable (matched by path, not name).
func otherInstances() -> [NSRunningApplication] {
    let me = Bundle.main.executableURL?.resolvingSymlinksInPath()
    return NSWorkspace.shared.runningApplications.filter {
        $0.processIdentifier != getpid() && $0.executableURL?.resolvingSymlinksInPath() == me
    }
}

let args = Array(CommandLine.arguments.dropFirst())

if args.first == "exit" {
    let running = otherInstances()
    if running.isEmpty { print("cam is not running.") }
    running.forEach { $0.terminate() }
    exit(0)
}

if let existing = otherInstances().first {
    print("cam is already running.")
    existing.activate()
    exit(0)
}

let isDetachedChild = ProcessInfo.processInfo.environment["CAM_DETACHED"] == "1"

if !isDetachedChild {
    // Relaunch ourselves in the background with output silenced, then return the prompt.
    let child = Process()
    child.executableURL = Bundle.main.executableURL
    child.environment = ProcessInfo.processInfo.environment.merging(["CAM_DETACHED": "1"]) { $1 }
    child.standardInput = FileHandle.nullDevice
    child.standardOutput = FileHandle.nullDevice
    child.standardError = FileHandle.nullDevice
    do { try child.run() } catch { print("Could not start detached: \(error)"); exit(1) }
    exit(0)
}

if isDetachedChild {
    // Leave the terminal's session so closing the terminal doesn't send us SIGHUP.
    setsid()
    signal(SIGHUP, SIG_IGN)
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    let session = AVCaptureSession()

    func applicationDidFinishLaunching(_ notification: Notification) {
        AVCaptureDevice.requestAccess(for: .video) { granted in
            DispatchQueue.main.async {
                guard granted else {
                    print("Camera access denied. Allow Terminal in System Settings > Privacy & Security > Camera.")
                    NSApp.terminate(nil)
                    return
                }
                self.startCamera()
            }
        }
    }

    func startCamera() {
        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            print("No camera found.")
            NSApp.terminate(nil)
            return
        }
        session.addInput(input)

        // Camera view
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 320, height: 240))
        view.wantsLayer = true
        view.layer = CALayer()
        view.layer?.backgroundColor = NSColor.black.cgColor

        let preview = AVCaptureVideoPreviewLayer(session: session)
        preview.videoGravity = .resizeAspectFill
        preview.frame = view.bounds
        preview.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]
        if let conn = preview.connection, conn.isVideoMirroringSupported {
            conn.automaticallyAdjustsVideoMirroring = false
            conn.isVideoMirrored = true   // mirror like a selfie camera
        }
        view.layer?.addSublayer(preview)

        // Window with no visible title bar — just the camera
        window = NSWindow(
            contentRect: view.frame,
            styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true   // drag anywhere on the video to move
        window.contentView = view
        // Start in the bottom-right corner, clear of the Dock.
        if let area = NSScreen.main?.visibleFrame {
            let margin: CGFloat = 20
            window.setFrameOrigin(NSPoint(x: area.maxX - window.frame.width - margin,
                                          y: area.minY + margin))
        }
        window.level = .floating   // stay above other apps' windows
        // Show the window without taking focus, so you keep typing where you were.
        window.orderFrontRegardless()

        // Esc or Q quits
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53 || event.charactersIgnoringModifiers?.lowercased() == "q" {
                NSApp.terminate(nil)
                return nil
            }
            return event
        }

        DispatchQueue.global(qos: .userInitiated).async { self.session.startRunning() }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
