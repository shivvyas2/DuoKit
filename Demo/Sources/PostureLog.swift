import DuoKit
import SwiftUI

/// `-duoLog YES` writes every change DuoKit sees to Documents/duo-log.txt:
/// the posture, the hinge, its angle, and the window size. For checking a
/// real fold from outside the simulator.
struct PostureLog: ViewModifier {
    @Environment(\.duoLayout) private var duo
    @State private var size: CGSize = .zero
    private let enabled = UserDefaults.standard.bool(forKey: "duoLog")

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
            .onChange(of: line, initial: true) { _, new in
                if enabled { Self.append(new) }
            }
    }

    private var line: String {
        let hinge = duo.hinge.map { "\($0)" } ?? "none"
        let angle = duo.hingeAngle.map { "\(Int($0))" } ?? "none"
        return "posture=\(duo.posture) hinge=\(hinge) angle=\(angle) size=\(Int(size.width))x\(Int(size.height))"
    }

    private static func append(_ line: String) {
        let url = URL.documentsDirectory.appending(path: "duo-log.txt")
        let stamp = Date.now.formatted(date: .omitted, time: .standard)
        let data = Data("\(stamp) \(line)\n".utf8)
        if let handle = try? FileHandle(forWritingTo: url) {
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
            try? handle.close()
        } else {
            try? data.write(to: url)
        }
    }
}
