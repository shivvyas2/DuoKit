import Foundation
import PackagePlugin

/// Runs duo-lint from the package that uses DuoKit, with nothing to clone.
///
///     swift package duo-lint            // lints the package
///     swift package duo-lint Sources    // lints the given paths
///
/// In Xcode: right-click the project in the navigator and choose DuoLint.
@main
struct DuoLintCommand: CommandPlugin {
    func performCommand(context: PluginContext, arguments: [String]) async throws {
        let tool = try context.tool(named: "duo-lint")
        try run(tool.url, paths: arguments, defaultPath: context.package.directoryURL)
    }

    private func run(_ tool: URL, paths: [String], defaultPath: URL) throws {
        let process = Process()
        process.executableURL = tool
        process.arguments = paths.isEmpty ? [defaultPath.path] : paths
        process.currentDirectoryURL = defaultPath
        try process.run()
        process.waitUntilExit()
        // duo-lint exits 1 when it finds an error. Warnings alone are a pass.
        if process.terminationStatus != 0 {
            Diagnostics.error("duo-lint found errors")
        }
    }
}

#if canImport(XcodeProjectPlugin)
import XcodeProjectPlugin

extension DuoLintCommand: XcodeCommandPlugin {
    func performCommand(context: XcodePluginContext, arguments: [String]) throws {
        let tool = try context.tool(named: "duo-lint")
        // Xcode passes its own flags, such as --target. Lint the whole project.
        try run(tool.url, paths: [], defaultPath: context.xcodeProject.directoryURL)
    }
}
#endif
