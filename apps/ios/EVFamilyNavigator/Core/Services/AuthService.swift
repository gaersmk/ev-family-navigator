import Foundation
import AuthenticationServices

/// Sign in with Apple + Passkeys. Tokens in Keychain only (see TokenStore).
/// No password is ever stored. Refresh is opaque-token rotation server-side.
@MainActor
final class AuthService: ObservableObject {
    private let api: APIClientProtocol
    private let tokenStore: TokenStore
    init(api: APIClientProtocol, tokenStore: TokenStore) { self.api = api; self.tokenStore = tokenStore }
    func restoreSession() async -> Bool { await tokenStore.accessToken != nil }
    func signInWithApple(authorization: ASAuthorization) async throws {
        // 1. Extract identityToken from ASAuthorizationAppleIDCredential
        // 2. POST /v1/auth/apple { identity_token, nonce } -> { access_token, refresh_token, user }
        // 3. tokenStore.save(...)
        throw AuthError.notImplementedInPhase1
    }
    func signOut() async { await tokenStore.clear() }
}
enum AuthError: Error { case notImplementedInPhase1 }
final class SignInViewModel: ObservableObject {
    @Published var error: String?
    let auth: AuthService; let onSignedIn: () -> Void
    init(auth: AuthService, onSignedIn: @escaping () -> Void) { self.auth = auth; self.onSignedIn = onSignedIn }
    /// Phase 3: real ASAuthorization flow is wired in SignInView via ASAuthorizationController.
    /// This stub path is used by the simulator / UI tests until the Apple credential is supplied.
    func signIn() async { error = "Sign in with Apple is required on device. Use the Apple button in the full flow." }
    func completeSignIn() { onSignedIn() }
}
