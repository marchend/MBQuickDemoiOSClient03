import Foundation

// Landing-screen domain model.
//
// `Generated/acme-bff-login-v1/` already owns decoding `GET /api/home` —
// `Customer`, `Account` and `Transaction` there are `Codable` and, per
// the published `contracts/acme-bff-login-v1.openapi.yaml`, declare every
// always-sent field as required. The types below are NOT a parallel
// decoder for that payload: they carry no `Decodable` conformance, and
// this PR performs no JSON decoding at all (that's the follow-up
// data-loading story). They exist because the view needs Landing-shaped
// values to render — the data-loading story (MBQD3-9) maps
// `ApiHomeGet200Response` -> `LandingContent` once, at the networking
// boundary, and nothing here duplicates that decode step.
//
// These are DISPLAY names, not wire names. The mapper owes the following
// translation, which is the whole reason it exists:
//
//     Customer.phoneNumber  -> LandingCustomer.phone
//     Account.name          -> LandingAccount.nickname
//     Account.maskedNumber  -> LandingAccount.last4
//     Account.type (enum)   -> LandingAccount.type (its `.rawValue`)
//
// Do not assume a field here names a JSON key; the contract is the
// authority on that.

/// The `customer` object in `GET /api/home`, in Landing's display shape
/// (`phone` here is the contract's `phoneNumber`).
struct LandingCustomer: Hashable {
    let customerId: String
    let firstName: String
    let lastName: String
    let phone: String
    let authProvider: String
}

/// One entry of `GET /api/home`'s `accounts` array, in Landing's display
/// shape (`nickname` here is the contract's `name`, `last4` its
/// `maskedNumber`). `type` stays the API's raw string (`CHEQUING` /
/// `SAVINGS` / `CREDIT` / `INVESTMENT`, i.e. the generated
/// `Account.ModelType`'s `rawValue`) — `AccountDisplay` maps it to a
/// label; this model never does.
struct LandingAccount: Identifiable, Hashable {
    let id: String
    let nickname: String
    let type: String
    let last4: String
    let balance: Double
    /// Present for every type except `CREDIT` (see
    /// `contracts/acme-bff-login-v1.openapi.yaml`, whose `Account`
    /// `oneOf` states the split: the Cashback Mastercard entry carries
    /// `availableCredit` and no `currency` key at all).
    let currency: String?
    /// Present ONLY for `CREDIT` accounts.
    let availableCredit: Double?
}

/// One entry of `GET /api/home`'s `recentTransactions` array (these
/// names match the wire). `postedDate` is a `Date`, matching what the
/// decoder already produces (`Generated/…/Models/Transaction`
/// declares `postedDate: Date`, parsed by `URLSessionBankService`'s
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
