# Decisions

Why DuoKit works the way it does, newest first. Each entry says what changed, why, what else was possible, and what it costs.

## 2026-12-19: duo-lint builds each regex once per file

**What changed.** The rules wrote their regex literals inside the loop over lines. Each literal is now a constant at the top of `lintSwift` and `lintConfig`, so it is built once per file. Nothing about what is flagged changed.

**Why.** A Swift regex literal is not a compile-time constant. Every time the expression is evaluated the pattern is parsed and compiled again, and that costs far more than matching one line with it. With several literals per line, a 2,900 line `project.pbxproj` took about 5 seconds, and a large tree with many worktrees did not finish in ten minutes.

**Measured, debug build.**

| Input | Before | After |
| --- | --- | --- |
| One 2,900 line `project.pbxproj` | 5.7 s | 0.03 s |
| 211 Swift files, 29,000 lines | 26 s | 0.6 s |
| A tree with about 8,000 Swift files and 250 config files | not done after 10 min | 33 s |

Findings were identical before and after on all three.

**Alternatives.**

- `static let` constants, built once per process. Swift 6 rejects this because `Regex` is not `Sendable`, so it needs `nonisolated(unsafe)`. I measured it: 32.1 seconds against 32.9 on the large tree. Two percent was not worth an `unsafe` in the code.
- Plain string search instead of regex. It would be faster still, but the rules need word boundaries (`UIScreen.main` but not `UIScreen.mainScreen`), and that is what the regex is for.

**Tradeoffs.** The patterns now sit a few lines away from the `if` that uses them, so each has a name that says what it matches. What is left of the run time is mostly walking the folder and reading files.

**How it was found.** Not by a unit test. Tests use inputs of a few lines, where a per-line cost is invisible. It showed up when the linter was run over a real project to compare old and new output.

## 2026-12-18: duo-lint reads whole files with a small lexer

**What changed.** duo-lint used to clean each line on its own and then match rules against it. It now runs one pass over the whole file (`CodeScanner`) that replaces comments and the insides of string and regex literals with a space and keeps every newline. The rules match against that cleaned text. Code inside a string interpolation is kept, because it runs.

**Why.** Three bugs had the same cause: the linter did not know where a comment or a string began and ended once it crossed a line. A block comment or a multi-line string that mentioned `UIScreen.main` was reported as an error, which fails CI for whoever adopted the linter. A `.frame(` with `width: 320` on the next line was missed. All three are about tokens, not about the structure of the code, so the fix is a lexer.

**Alternatives.**

- SwiftSyntax. It gets comments and strings right for free. It would also make every app that adds DuoKit resolve swift-syntax, because the linter ships in the same package as the components. It would not see `Info.plist` or build settings, where half the rules live, and it has no type information, so it would not fix the `interfaceOrientation` false positive either.
- A separate lint package that uses SwiftSyntax. This keeps the components free of the dependency, at the cost of a second repo, a second release and a second install step.
- Patch the per-line cleaner with a flag for "inside a block comment". This fixes one bug and leaves multi-line strings, raw strings and split calls.

**Tradeoffs.**

- The lexer knows only the tokens that matter here: line and block comments (nested), strings (one-line, multi-line, raw), interpolation, and `#/.../#` regex literals. A bare regex literal (`/.../`) is read as code.
- A one-line string or regex that never closes ends at the end of its line. One odd line cannot blank the rest of a file.
- Still out of reach without types or data flow: a width held in a constant, and a property named `interfaceOrientation` on an unrelated type. The README says so.
- Keeping newlines is what lets a whole-file match still report `path:line`.

**How it was checked.** New tests for each case, written first and seen failing. The old and new builds were run over the Swift sources of three real apps and reported the same findings.

**Found on the way.** A Swift regex literal is built every time it is evaluated, and the rules evaluate several per line. Building each one once per file took 29,000 lines of Swift from 26 seconds to under 2 in a debug build. That is its own change and is not in this one.
