import Foundation

public enum Severity: String, Sendable {
    case error, warning
}

/// Things that keep an app from feeling native on iPhone Duo, from Apple's
/// "Prepare your app for iPhone Duo" guidance.
public enum Rule: String, Sendable, CaseIterable {
    case mainScreen = "main-screen"
    case idiomLayout = "idiom-layout"
    case orientationLayout = "orientation-layout"
    case fixedWidth = "fixed-width"
    case portraitOnly = "portrait-only"
    case requiresFullScreen = "requires-full-screen"

    public var severity: Severity {
        self == .mainScreen ? .error : .warning
    }

    public var message: String {
        switch self {
        case .mainScreen:
            "UIScreen.main is ambiguous on a two-display device and is being deprecated. Use the window scene's screen, or traitCollection.displayScale for scale."
        case .idiomLayout:
            "Laying out by device idiom treats the Duo as a phone even when it is open. Use horizontal and vertical size classes."
        case .orientationLayout:
            "The inner display does not honor supported orientations, so orientation says little about available space. Use size classes or the container's size."
        case .fixedWidth:
            "A fixed width of a phone's size leaves the inner display looking like a stretched phone. Use maxWidth, a flexible layout, or DuoGrid."
        case .portraitOnly:
            "Portrait-only is ignored on the inner display, and people prop the Duo open in landscape. Make sure layouts adapt instead of assuming portrait."
        case .requiresFullScreen:
            "UIRequiresFullScreen is a compatibility mode Apple says will be ignored in a future release. Remove it once the app adapts to any size."
        }
    }
}

public struct Finding: Equatable, Sendable {
    public var path: String
    public var line: Int
    public var rule: Rule

    public var severity: Severity { rule.severity }

    /// `path:line: severity: [rule] message`, which Xcode shows inline when
    /// run from a build phase.
    public var formatted: String {
        "\(path):\(line): \(severity.rawValue): [\(rule.rawValue)] \(rule.message)"
    }
}

public enum DuoLint {
    /// A fixed width at or above this is a phone-sized column.
    static let fixedWidthThreshold: Double = 300

    public static func lintSwift(_ source: String, path: String) -> [Finding] {
        // Comments and literals are gone from `code`, and its lines are the
        // file's lines, so a rule can match on one line or across several.
        let code = CodeScanner.codeOnly(source)
        let fixedWidthLines = Set(
            code.matches(of: #/\.frame\(\s*width:\s*(\d+(?:\.\d+)?)/#)
                .filter { Double($0.1).map { $0 >= fixedWidthThreshold } ?? false }
                .map { lineNumber(of: $0.range.lowerBound, in: code) }
        )

        // A regex literal is built again every time it is evaluated, which
        // costs far more than matching a line with it. So each one is made
        // here, once per file, and not inside the loop.
        let mainScreen = #/UIScreen\.main(?![A-Za-z0-9_])/#
        let orientation = #/UIDevice\.current\.orientation(?![A-Za-z0-9_])|(?:^|[^A-Za-z0-9_])interfaceOrientation(?![A-Za-z0-9_])/#

        var findings: [Finding] = []
        for (index, line) in code.components(separatedBy: "\n").enumerated() {
            func flag(_ rule: Rule) { findings.append(Finding(path: path, line: index + 1, rule: rule)) }

            if line.contains(mainScreen) { flag(.mainScreen) }
            if line.contains("userInterfaceIdiom") { flag(.idiomLayout) }
            if line.contains(orientation) { flag(.orientationLayout) }
            // Reported where `.frame(` opens, even if the width is on a later line.
            if fixedWidthLines.contains(index + 1) { flag(.fixedWidth) }
        }
        return findings
    }

    static func lineNumber(of position: String.Index, in text: String) -> Int {
        text[..<position].utf8.count(where: { $0 == UInt8(ascii: "\n") }) + 1
    }

    /// Info.plist, xcodegen project.yml, or project.pbxproj build settings.
    public static func lintConfig(_ text: String, path: String) -> [Finding] {
        let lines = text.components(separatedBy: "\n")
        // Made once per file, for the same reason as in lintSwift.
        let plistString = #/<string>(.*?)</string>/#
        let yamlOrientations = #/UISupportedInterfaceOrientations:\s*(.*)/#
        let yamlFullScreen = #/UIRequiresFullScreen:\s*(true|YES)/#
        let settingOrientations = #/INFOPLIST_KEY_UISupportedInterfaceOrientations(?:_iPhone)?\s*=\s*"?([^";]*)"?;/#
        let settingFullScreen = #/INFOPLIST_KEY_UIRequiresFullScreen\s*=\s*YES/#
        var findings: [Finding] = []

        for (index, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            let following = lines.dropFirst(index + 1)
            func flag(_ rule: Rule) { findings.append(Finding(path: path, line: index + 1, rule: rule)) }

            // Info.plist
            if trimmed == "<key>UISupportedInterfaceOrientations</key>" {
                let values = following
                    .prefix { !$0.contains("</array>") }
                    .compactMap { $0.firstMatch(of: plistString).map { String($0.1) } }
                if isPortraitOnly(values) { flag(.portraitOnly) }
            }
            if trimmed == "<key>UIRequiresFullScreen</key>",
               following.first(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty })?.contains("<true/>") == true {
                flag(.requiresFullScreen)
            }

            // project.yml
            if let match = trimmed.wholeMatch(of: yamlOrientations) {
                let inline = String(match.1).trimmingCharacters(in: CharacterSet(charactersIn: "[] "))
                let values = inline.isEmpty
                    ? following
                        .prefix { $0.trimmingCharacters(in: .whitespaces).hasPrefix("-") }
                        .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "- ")) }
                    : inline.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }
                if isPortraitOnly(values) { flag(.portraitOnly) }
            }
            if trimmed.wholeMatch(of: yamlFullScreen) != nil { flag(.requiresFullScreen) }

            // project.pbxproj
            if let match = trimmed.firstMatch(of: settingOrientations) {
                if isPortraitOnly(match.1.split(separator: " ").map(String.init)) { flag(.portraitOnly) }
            }
            if trimmed.contains(settingFullScreen) { flag(.requiresFullScreen) }
        }
        return findings
    }

    static func isPortraitOnly(_ orientations: [String]) -> Bool {
        !orientations.isEmpty && orientations.allSatisfy { $0.contains("Portrait") }
    }
}
