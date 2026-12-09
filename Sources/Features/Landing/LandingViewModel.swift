import Foundation

/// `LandingViewModel` owns the Landing screen's data-loading and
/// session-exit behaviour (MBQD3-9): one `GET /api/home` call per
/// appearance (never polled, never auto-retried), the four-state screen
/// (`loading` / `loaded` / `unauthorized` / `failed`) that drives what
/// `LandingView` renders, and the two paths that end a session \u2014 a 401
/// from the service and an explicit `Log out` tap.
///
/// `ViewState`'s cases are mutually exclusive by construction (an `enum`,
/// not a handful of independent `Bool`s), so there is no "spinner and
/// error show at once" state for `LandingView` to accidentally render \u2014
/// it has exactly one case to switch on.
@MainActor
final class LandingViewModel: ObservableObject {
    /// Pinned copy for the "any other failure" branch of `GET /api/home`
    /// (docs/bootstrap.md \u00a73: "any other failure \u2192 `Unable to load your
    /// accounts.` with a `Retry` button"). Owned here \u2014 like
    /// `LoginViewModel`'s pinned strings \u2014 so the view renders this
    /// constant rather than inventing its own copy.
    static let unableToLoadMessage = "Unable to load your accounts."

    enum ViewState {
        /// No response has landed yet for the current `load()`/`retry()`
        /// call. Also the state before the very first call, so the
        /// screen shows a spinner from first appearance.
        case loading
        /// `GET /api/home` returned `200`; `content` is the decoded
        /// response mapped straight into Landing's display shape, in the
        /// service's own order \u2014 nothing here sorts or filters it.
        case loaded(LandingContent)
        /// `GET /api/home` returned `401`, or there was no session token
        /// to call it with. The session has already been cleared by the
        /// time this state is set; the owning view/coordinator (PR 2) is
        /// responsible for returning to Login.
        case unauthorized
        /// Any other failure (no connectivity, a non-401 error status, a
        /// response the decoder can't parse). The view renders
        /// `unableToLoadMessage` with a `Retry` button.
        case failed
    }

    @Published private(set) var state: ViewState = .loading

    private let bankService: BankServiceProtocol
    private let sessionStore: SessionStore

    /// Single-flight guard: a call that arrives while another is already
    /// in flight is dropped rather than queued or restarted, so `load()`/
    /// `retry()` together can never put more than one `GET /api/home`
    /// request in flight at once.
    private var isLoadInFlight = false

    // `bankService` defaults to `nil` rather than directly to
    // `BankServiceFactory.makeDefault()` for the same reason
    // `LoginViewModel` does: a default-argument expression is resolved in
    // a nonisolated context at the call site regardless of this
    // initializer's `@MainActor` isolation, so the actual construction
    // happens in the init body instead, which genuinely runs on the main
    // actor. `BankServiceFactory.makeDefault()` is nonisolated and would
    // work directly, but keeping the same shape as `bankService`'s sibling
    // in `LoginViewModel` avoids two different conventions for the same
    // kind of dependency.
    init(bankService: BankServiceProtocol? = nil, sessionStore: SessionStore) {
        self.bankService = bankService ?? BankServiceFactory.makeDefault()
        self.sessionStore = sessionStore
    }

    /// Fetches `GET /api/home` using the token currently held by
    /// `sessionStore`, mapping the outcome onto `state`:
    ///
    /// - No token (already signed out) or a `401` \u2192 `.unauthorized`,
    ///   clearing the session first so the caller never observes a stale
    ///   token alongside the unauthorized state.
    /// - A decoded `200` \u2192 `.loaded(content)`.
    /// - Anything else \u2014 transport failure, non-200/401 status, a
    ///   response the decoder can't parse \u2014 \u2192 `.failed`.
    ///
    /// Guarded single-flight: a call made while one is already in flight
    /// returns immediately without touching `state` or the service.
    ///
    /// Session-guarded too: if the session ends while the request is
    /// suspended (a `Log out` tap during the spinner), the response is
    /// dropped instead of written - see `isStillCurrent(_:)`.
    func load() async {
        guard !isLoadInFlight else { return }
        isLoadInFlight = true
        defer { isLoadInFlight = false }

        state = .loading

        guard let token = sessionStore.token else {
            // No session to fetch with at all \u2014 already signed out, so
            // there is nothing left to clear.
            state = .unauthorized
            return
        }

        do {
            let response = try await bankService.loadHome(token: token)
            guard isStillCurrent(token) else { return }
            state = .loaded(LandingContent(apiHomeResponse: response))
        } catch BankServiceError.unauthorized {
            guard isStillCurrent(token) else { return }
            sessionStore.signOut()
            state = .unauthorized
        } catch {
            guard isStillCurrent(token) else { return }
            // Covers `BankServiceError.transportFailure` (including any
            // decode failure) and anything else that isn't a 401 \u2014 the
            // pinned copy makes no distinction beyond "not a session
            // problem".
            state = .failed
        }
    }

    /// Whether the session that `load()` started with is still the one
    /// the store holds.
    ///
    /// `load()` suspends across `bankService.loadHome`, and the main
    /// actor is free for the whole of that window: a `Log out` tap (or
    /// any other `signOut()`) can land while the request is in flight.
    /// Without this check the resuming continuation would overwrite the
    /// `.unauthorized` state that `logOut()` just set with `.loaded` or
    /// `.failed`, i.e. a signed-out session showing a populated Landing
    /// screen. The single-flight guard does not cover this: it stops a
    /// second request, not a state write from a request whose session
    /// has since been discarded.
    ///
    /// A `nil` token (signed out) and a different token (signed out and
    /// back in while suspended) both mean the same thing here: this
    /// response belongs to a session nobody is looking at any more, so
    /// its result is dropped rather than published.
    private func isStillCurrent(_ token: String) -> Bool {
        sessionStore.token == token
    }

    /// What the `Retry` button calls. A thin re-invocation of `load()` \u2014
    /// there is deliberately no special-casing beyond that: the explicit
    /// tap is the only trigger, there is no automatic re-fetch anywhere
    /// in this type.
    func retry() async {
        await load()
    }

    /// What the `Log out` action calls. Clears the in-memory session and
    /// moves to a terminal state; the owning view/coordinator (PR 2)
    /// observes the cleared session (or this state) and performs the
    /// actual transition back to Login with empty fields.
    func logOut() {
        sessionStore.signOut()
        state = .unauthorized
    }
}

// MARK: - `ApiHomeGet200Response` -> `LandingContent` mapping

/// The one place `GET /api/home`'s wire names
/// (`Generated/acme-mock-backend-home-v1/`'s
/// `Customer`/`Account`/`Transaction`)
/// become Landing's display names \u2014 see `LandingModels.swift`'s header
/// comment for the exact translation table this follows. Preserves the
/// service's array order for both `accounts` and `recentTransactions`;
/// nothing here sorts or filters.
private extension LandingContent {
    init(apiHomeResponse response: ApiHomeGet200Response) {
        self.init(
            customer: LandingCustomer(apiCustomer: response.customer),
            accounts: response.accounts.map(LandingAccount.init(apiAccount:)),
            transactions: response.recentTransactions.map(LandingTransaction.init(apiTransaction:))
        )
    }
}

private extension LandingCustomer {
    init(apiCustomer customer: Customer) {
        self.init(
            customerId: customer.customerId,
            firstName: customer.firstName,
            lastName: customer.lastName,
            phone: customer.phoneNumber,
            authProvider: customer.authProvider
        )
    }
}

private extension LandingAccount {
    init(apiAccount account: Account) {
        self.init(
            id: account.accountId,
            nickname: account.name,
            type: account.type.rawValue,
            last4: account.maskedNumber,
            balance: account.balance,
            currency: account.currency,
            availableCredit: account.availableCredit
        )
    }
}

private extension LandingTransaction {
    init(apiTransaction transaction: Transaction) {
        self.init(
            id: transaction.transactionId,
            description: transaction.description,
            amount: transaction.amount,
            postedDate: transaction.postedDate
        )
    }
}
