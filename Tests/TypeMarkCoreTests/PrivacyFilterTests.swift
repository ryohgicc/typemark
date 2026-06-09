import Testing
@testable import TypeMarkCore

struct PrivacyFilterTests {
    @Test func sensitiveContentIsRedactedBeforePersistence() {
        let filter = PrivacyFilter()
        let text = "email me at hello@example.com with token sk-1234567890abcdef1234567890abcdef and password=hunter2"

        let result = filter.filter(text)

        #expect(!result.text.contains("hello@example.com"))
        #expect(!result.text.contains("sk-1234567890abcdef1234567890abcdef"))
        #expect(!result.text.contains("hunter2"))
        #expect(result.text.contains("[REDACTED:email]"))
        #expect(result.text.contains("[REDACTED:token]"))
        #expect(result.text.contains("password=[REDACTED:secret]"))
        #expect(result.filteredCount == 3)
    }

    @Test func highRiskApplicationsAreSkipped() {
        let filter = PrivacyFilter()

        #expect(filter.shouldSkip(appName: "1Password", windowTitle: "Login"))
        #expect(filter.shouldSkip(appName: "Safari", windowTitle: "Private Browsing"))
        #expect(filter.shouldSkip(appName: "Terminal", windowTitle: "export OPENAI_API_KEY"))
        #expect(!filter.shouldSkip(appName: "Notes", windowTitle: "Daily plan"))
    }
}
