import Foundation

/// Derives avatar initials from a customer's first/last name — never a
/// hard-coded string (story AC 8).
enum InitialsFormatting {
    /// `initials(firstName: "Bankuser", lastName: "One") == "BO"`.
    static func initials(firstName: String, lastName: String) -> String {
        let firstInitial = firstName.first.map(String.init) ?? ""
        let lastInitial = lastName.first.map(String.init) ?? ""
        return (firstInitial + lastInitial).uppercased()
    }
}
