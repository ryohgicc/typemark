import Foundation

public struct PrivacyFilterResult: Equatable, Sendable {
    public let text: String
    public let filteredCount: Int

    public init(text: String, filteredCount: Int) {
        self.text = text
        self.filteredCount = filteredCount
    }
}

public struct PrivacyFilter: Sendable {
    public init() {}

    public func shouldSkip(appName: String, windowTitle: String?) -> Bool {
        let app = appName.lowercased()
        let title = (windowTitle ?? "").lowercased()

        let blockedApps = [
            "1password",
            "bitwarden",
            "dashlane",
            "keeper",
            "keepass",
            "lastpass",
            "keychain access",
            "strongbox"
        ]

        if blockedApps.contains(where: { app.contains($0) }) {
            return true
        }

        if title.contains("private browsing") || title.contains("incognito") || title.contains("inprivate") {
            return true
        }

        if app.contains("terminal") || app.contains("iterm") || app.contains("warp") {
            let secretTerms = ["api_key", "apikey", "secret", "token", "password", "passwd"]
            return secretTerms.contains(where: { title.contains($0) })
        }

        return false
    }

    public func filter(_ text: String) -> PrivacyFilterResult {
        var filtered = text
        var count = 0

        let replacements: [(String, String)] = [
            (#"(?i)\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b"#, "[REDACTED:email]"),
            (#"(?i)\b(?:sk|pk|rk|gh[pousr]|github_pat|xox[baprs])-?[A-Za-z0-9_\-]{16,}\b"#, "[REDACTED:token]"),
            (#"\b(?:AKIA|ASIA)[A-Z0-9]{16}\b"#, "[REDACTED:token]"),
            (#"(?i)\b(api[_-]?key|access[_-]?token|secret|token)\s*[:=]\s*['"]?[A-Za-z0-9_\-./+=]{8,}['"]?"#, "$1=[REDACTED:secret]"),
            (#"(?i)\b(password|passwd|pwd)\s*[:=]\s*['"]?[^ \n\t'"]{4,}['"]?"#, "$1=[REDACTED:secret]"),
            (#"(?i)([?&](?:token|key|secret|password|api_key)=)[^&\s]+"#, "$1[REDACTED:secret]")
        ]

        for (pattern, replacement) in replacements {
            let output = replace(pattern: pattern, in: filtered, with: replacement)
            filtered = output.text
            count += output.filteredCount
        }

        let cardOutput = redactCardNumbers(in: filtered)
        filtered = cardOutput.text
        count += cardOutput.filteredCount

        let phoneOutput = redactPhoneNumbers(in: filtered)
        filtered = phoneOutput.text
        count += phoneOutput.filteredCount

        return PrivacyFilterResult(text: filtered, filteredCount: count)
    }

    private func replace(pattern: String, in text: String, with replacement: String) -> PrivacyFilterResult {
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return PrivacyFilterResult(text: text, filteredCount: 0)
        }

        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        let matches = regex.matches(in: text, range: range)
        let filtered = regex.stringByReplacingMatches(in: text, range: range, withTemplate: replacement)

        return PrivacyFilterResult(text: filtered, filteredCount: matches.count)
    }

    private func redactCardNumbers(in text: String) -> PrivacyFilterResult {
        let pattern = #"\b(?:\d[ -]*?){13,19}\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return PrivacyFilterResult(text: text, filteredCount: 0)
        }

        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        let matches = regex.matches(in: text, range: range)
            .filter { match in
                guard let matchRange = Range(match.range, in: text) else { return false }
                let digits = text[matchRange].filter(\.isNumber).compactMap(\.wholeNumberValue)
                return (13...19).contains(digits.count) && passesLuhn(digits)
            }

        var filtered = text
        for match in matches.reversed() {
            guard let matchRange = Range(match.range, in: filtered) else { continue }
            filtered.replaceSubrange(matchRange, with: "[REDACTED:card]")
        }

        return PrivacyFilterResult(text: filtered, filteredCount: matches.count)
    }

    private func passesLuhn(_ digits: [Int]) -> Bool {
        var sum = 0
        var shouldDouble = false

        for digit in digits.reversed() {
            var value = digit
            if shouldDouble {
                value *= 2
                if value > 9 {
                    value -= 9
                }
            }
            sum += value
            shouldDouble.toggle()
        }

        return sum % 10 == 0
    }

    private func redactPhoneNumbers(in text: String) -> PrivacyFilterResult {
        let pattern = #"(?<![\d-])\+?\d[\d ()-]{7,}\d(?![\d-])"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return PrivacyFilterResult(text: text, filteredCount: 0)
        }

        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        let matches = regex.matches(in: text, range: range)
            .filter { match in
                guard let matchRange = Range(match.range, in: text) else { return false }
                let candidate = String(text[matchRange])
                let digitCount = candidate.filter(\.isNumber).count
                let hasPhoneSeparator = candidate.contains(" ") || candidate.contains("(") || candidate.contains(")")
                return candidate.contains("+") || (hasPhoneSeparator && digitCount >= 10)
            }

        var filtered = text
        for match in matches.reversed() {
            guard let matchRange = Range(match.range, in: filtered) else { continue }
            filtered.replaceSubrange(matchRange, with: "[REDACTED:phone]")
        }

        return PrivacyFilterResult(text: filtered, filteredCount: matches.count)
    }
}
