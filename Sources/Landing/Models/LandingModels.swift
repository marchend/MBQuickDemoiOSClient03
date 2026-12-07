import Foundation

// Landing-screen domain model.
//
// `Generated/acme-mock-backend-api-v1/` already owns decoding `GET
// /api/home` — `Customer`, `Account` and `Transaction` there are
// `Codable`, with every field declared optional (per the generated
// OpenAPI schema, which marks nothing `required`). The types below are
// NOT a parallel decoder for that payload: they carry no `Decodable`
// conformance, and this PR performs no JSON decoding at all (that's the
// follow-up data-loading story). They exist because the view needs
// non-optional, Landing-shaped values to render without re-unwrapping
// Generated's optionals in every component — the data-loading story maps
// `ApiHomeGet200Response` -> `LandingContent` once, at the networking
// boundary, and nothing here duplicates that decode step.

/// Matches the wire shape of the `customer` object in `GET /api/home`.
struct LandingCustomer: Hashable {
    let customerId: String
    let firstName: String
    let lastName: String
    let phone: String
    let authProvider: String
}

/// Matches the wire shape of one entry in `GET /api/home`'s `accounts`
/// array. `type` stays the API's raw string (`CHEQUING` / `SAVINGS` /
/// `CREDIT` / `INVESTMENT`) — `AccountDisplay` maps it to a label; this
/// model never does.
struct LandingAccount: Identifiable, Hashable {
    let id: String
    let nickname: String
    let type: String
    let last4: String
    let balance: Double
    /// Present for every type except `CREDIT` (see
    /// `contracts/acme-mock-backend-api-v1.openapi.yaml`'s example: the
    /// Cashback Mastercard entry carries `availableCredit` and no
    /// `currency` key at all).
    let currency: String?
    /// Present ONLY for `CREDIT` accounts.
    let availableCredit: Double?
}

/// Matches the wire shape of one entry in `GET /api/home`'s
/// `recentTransactions` array. `postedDate` is a `Date`, matching what
/// the decoder already produces (`Generated/…/Models/Transaction`
/// declares `postedDate: Date?`, parsed by `URLSessionBankService`'s
/// fixed-locale/UTC `DateFormatter`): the data-loading story's
/// `ApiHomeGet200Response` → `LandingContent` mapper hands that `Date`
/// straight across, with no `Date` → `String` → `Date` round-trip
/// through a second formatter to shift the calendar day.
/// `LandingDateFormatting.formatDisplayDate(_:)` renders it with a fixed
/// locale/UTC time zone so the displayed day never shifts with the
/// device's.
struct LandingTransaction: Identifiable, Hashable {
    let id: String
    let description: String
    let amount: Double
    let postedDate: Date
}

/// Everything the Landing screen renders, in exactly the order the
/// service returns it — no client-side sorting anywhere downstream of
/// this type.
struct LandingContent {
    let customer: LandingCustomer
    let accounts: [LandingAccount]
    let transactions: [LandingTransaction]
}
