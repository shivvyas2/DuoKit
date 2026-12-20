/// Reads Swift source once and keeps only what is code.
///
/// Comments and the insides of string and regex literals are replaced by a
/// space, so a log message or a pattern that mentions `UIScreen.main` is not
/// mistaken for a use of it. Every newline is kept, so a line in the result is
/// the same line in the file. Code inside a string interpolation is kept,
/// because it runs.
///
/// This is a lexer for the few tokens that matter here, not a parser. A bare
/// regex literal (`/.../`) is read as code, which is harmless unless it holds
/// a quote.
struct CodeScanner {
    private let source: [Unicode.Scalar]
    private var index = 0
    private var code = String.UnicodeScalarView()

    static func codeOnly(_ source: String) -> String {
        var scanner = CodeScanner(source: Array(source.unicodeScalars))
        scanner.scanCode(untilClosingParenthesis: false)
        return String(scanner.code)
    }

    private func peek(_ offset: Int = 0) -> Unicode.Scalar? {
        index + offset < source.count ? source[index + offset] : nil
    }

    private func starts(with scalars: [Unicode.Scalar]) -> Bool {
        source[index...].starts(with: scalars)
    }

    /// Code to the end of the file. Inside an interpolation, code to the
    /// parenthesis that closes it.
    private mutating func scanCode(untilClosingParenthesis: Bool) {
        var openParentheses = 0
        while let scalar = peek() {
            if scalar == "/", peek(1) == "/" {
                skipLineComment()
            } else if scalar == "/", peek(1) == "*" {
                skipBlockComment()
            } else if let hashes = literalHashes(before: "\"") {
                skipString(hashes: hashes)
            } else if let hashes = literalHashes(before: "/"), hashes > 0 {
                skipRegex(hashes: hashes)
            } else if scalar == ")", untilClosingParenthesis, openParentheses == 0 {
                index += 1
                return
            } else {
                if scalar == "(" { openParentheses += 1 }
                if scalar == ")" { openParentheses -= 1 }
                code.append(scalar)
                index += 1
            }
        }
    }

    /// The number of `#` before `opener` when a literal starts here: 0 for
    /// `"`, 1 for `#"` or `#/`. Nil when what follows is something else, such
    /// as `#if`.
    private func literalHashes(before opener: Unicode.Scalar) -> Int? {
        var hashes = 0
        while peek(hashes) == "#" { hashes += 1 }
        return peek(hashes) == opener ? hashes : nil
    }

    private mutating func skipLineComment() {
        while let scalar = peek(), scalar != "\n" { index += 1 }
    }

    /// Block comments nest in Swift, so this counts depth.
    private mutating func skipBlockComment() {
        var depth = 0
        code.append(" ")
        while let scalar = peek() {
            if scalar == "/", peek(1) == "*" {
                depth += 1
                index += 2
            } else if scalar == "*", peek(1) == "/" {
                depth -= 1
                index += 2
                if depth == 0 { return }
            } else {
                if scalar == "\n" { code.append(scalar) }
                index += 1
            }
        }
    }

    /// A string of any kind: `"a"`, `"""a"""`, `#"a"#`. With hashes the
    /// string is raw, and both its closing quote and its escapes need the
    /// same number of them.
    private mutating func skipString(hashes: Int) {
        index += hashes
        let multiline = starts(with: ["\"", "\"", "\""])
        let quotes: [Unicode.Scalar] = multiline ? ["\"", "\"", "\""] : ["\""]
        let pounds = [Unicode.Scalar](repeating: "#", count: hashes)
        let closer = quotes + pounds
        let escape = ["\\"] + pounds
        index += quotes.count
        code.append(" ")

        while let scalar = peek() {
            if starts(with: closer) {
                index += closer.count
                return
            }
            if starts(with: escape) {
                index += escape.count
                if peek() == "(" {
                    index += 1
                    scanCode(untilClosingParenthesis: true)
                    code.append(" ")
                } else if let escaped = peek(), escaped != "\n" {
                    index += 1  // An escaped quote does not close the string.
                }
                continue
            }
            if scalar == "\n" {
                // A one-line string cannot cross a line. If it tries, it is
                // unterminated, and the damage stops here.
                if !multiline { return }
                code.append(scalar)
            }
            index += 1
        }
    }

    /// An extended regex literal: `#/a/#`. Swift reads it as multi-line only
    /// when the line ends right after the opening delimiter.
    private mutating func skipRegex(hashes: Int) {
        let closer = ["/"] + [Unicode.Scalar](repeating: "#", count: hashes)
        index += closer.count
        code.append(" ")

        var afterOpener = 0
        while let scalar = peek(afterOpener), scalar == " " || scalar == "\t" || scalar == "\r" { afterOpener += 1 }
        let multiline = peek(afterOpener) == "\n"

        while let scalar = peek() {
            if starts(with: closer) {
                index += closer.count
                return
            }
            if scalar == "\n" {
                if !multiline { return }
                code.append(scalar)
            } else if scalar == "\\", let escaped = peek(1), escaped != "\n" {
                index += 1
            }
            index += 1
        }
    }
}
