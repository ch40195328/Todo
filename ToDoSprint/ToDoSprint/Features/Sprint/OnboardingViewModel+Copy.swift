import Foundation

/// Fixed S-01 copy (APP-FLOW 2.1, SP UX 2). Kept in the ViewModel layer; the View only lays it out.
extension OnboardingViewModel {
    var title: String { "How long are your sprints?" }

    var bodyText: String {
        "A sprint is a short stretch of time you commit to. Your tasks live in buckets, "
            + "starting with Inbox, and you choose which ones go into each sprint."
    }

    var footerText: String {
        "Today is day 1 of your first sprint. You can change the length later in Sprint settings."
    }

    var startButtonTitle: String { "Start my first sprint" }

    var alertRetryTitle: String { "Try Again" }

    var alertDismissTitle: String { "OK" }
}
