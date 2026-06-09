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
        #expect(filter.shouldSkip(appName: "KeePassXC", windowTitle: "Database"))
        #expect(filter.shouldSkip(appName: "Strongbox", windowTitle: "Passwords"))
        #expect(filter.shouldSkip(appName: "Safari", windowTitle: "Private Browsing"))
        #expect(filter.shouldSkip(appName: "Arc", windowTitle: "Incognito"))
        #expect(filter.shouldSkip(appName: "Microsoft Edge", windowTitle: "InPrivate"))
        #expect(filter.shouldSkip(appName: "Terminal", windowTitle: "export OPENAI_API_KEY"))
        #expect(!filter.shouldSkip(appName: "Notes", windowTitle: "Daily plan"))
    }

    @Test func secretAssignmentsKeepTheFieldNameWhenRedacted() {
        let filter = PrivacyFilter()
        let text = "api_key=abcdefghi access-token: zyxwvuts secret='supersecret'"

        let result = filter.filter(text)

        #expect(result.text.contains("api_key=[REDACTED:secret]"))
        #expect(result.text.contains("access-token=[REDACTED:secret]"))
        #expect(result.text.contains("secret=[REDACTED:secret]"))
        #expect(!result.text.contains("abcdefghi"))
        #expect(!result.text.contains("zyxwvuts"))
        #expect(!result.text.contains("supersecret"))
    }

    @Test func commonCloudAndGitProviderTokensAreRedacted() {
        let filter = PrivacyFilter()
        let text = "github ghp_1234567890abcdef1234567890abcdef1234 aws AKIA1234567890ABCDEF"

        let result = filter.filter(text)

        #expect(!result.text.contains("ghp_1234567890abcdef1234567890abcdef1234"))
        #expect(!result.text.contains("AKIA1234567890ABCDEF"))
        #expect(result.text.contains("[REDACTED:token]"))
    }

    @Test func datesTimesAndVersionsAreNotRedactedAsPhoneNumbers() {
        let filter = PrivacyFilter()
        let text = "date 2024-01-01 time 10:30 version 1.2.3 phone +1 415 555 0199"

        let result = filter.filter(text)

        #expect(result.text.contains("2024-01-01"))
        #expect(result.text.contains("10:30"))
        #expect(result.text.contains("1.2.3"))
        #expect(!result.text.contains("+1 415 555 0199"))
        #expect(result.text.contains("[REDACTED:phone]"))
    }

    @Test func cardLikeRedactionDoesNotRemoveDashedDates() {
        let filter = PrivacyFilter()
        let text = "range 2024-01-01 to 2024-01-07 card 4111 1111 1111 1111"

        let result = filter.filter(text)

        #expect(result.text.contains("2024-01-01"))
        #expect(result.text.contains("2024-01-07"))
        #expect(!result.text.contains("4111 1111 1111 1111"))
        #expect(result.text.contains("[REDACTED:card]"))
    }

    @Test func cardRedactionUsesChecksumToAvoidLongNumberFalsePositives() {
        let filter = PrivacyFilter()
        let text = "timestamp 1704067200000 order 1234567890123 card 4111 1111 1111 1111"

        let result = filter.filter(text)

        #expect(result.text.contains("1704067200000"))
        #expect(result.text.contains("1234567890123"))
        #expect(!result.text.contains("4111 1111 1111 1111"))
        #expect(result.text.contains("[REDACTED:card]"))
    }
}
