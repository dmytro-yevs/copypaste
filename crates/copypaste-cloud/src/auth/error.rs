//! Why an auth call failed — and the one rule that decides it.
//!
//! [`classify`] and [`GrantKind`] live here rather than beside the request
//! helper because the disambiguation *is* the difference between two of these
//! variants. Reading the `400` handling and the variants it produces should not
//! require opening two files.

use reqwest::{Response, StatusCode};

use super::http::{error_detail, retry_after_secs};
use crate::rest::body::{read_capped, read_prefix};

/// Far above any session or error body GoTrue sends.
const MAX_AUTH_BODY_BYTES: usize = 64 * 1024;

/// Why an auth call failed.
///
/// No variant carries free text: every one is a fixed shape the caller can
/// branch on, which is also what structurally guarantees that no token, email
/// or filesystem path reaches a user-facing string.
#[derive(Debug, thiserror::Error)]
pub enum AuthError {
    /// The password was wrong. Distinct from [`AuthError::SessionExpired`] even
    /// though GoTrue reports both as `invalid_grant`; the two need opposite
    /// recoveries (prompt the user vs. silently re-authenticate).
    #[error("email or password is incorrect")]
    InvalidCredentials,

    /// The refresh token is dead — expired, revoked, or already rotated away.
    /// The user must sign in again; retrying the refresh cannot help.
    ///
    /// Reported only when GoTrue says so in a machine-readable code (see
    /// [`refresh_token_is_dead`]). A caller may forget the stored session on
    /// it, so a refusal that proves less is [`AuthError::RefreshRefused`].
    #[error("the session has expired; sign in again")]
    SessionExpired,

    /// The refresh grant was refused without saying the refresh token is dead:
    /// a proxy or WAF page, a gateway's API-key check, or a GoTrue code this
    /// client does not know. Transient: the request is retried, and the
    /// session is kept.
    #[error("the account service did not renew the session (status {status})")]
    RefreshRefused { status: u16 },

    /// GoTrue is throttling. `retry_after_secs` is the `Retry-After` header in
    /// its delta-seconds form; the HTTP-date form is deliberately unsupported
    /// (manifest §4.6.3 — Supabase emits integer seconds and date parsing buys
    /// nothing).
    #[error("too many attempts; try again later")]
    RateLimited { retry_after_secs: Option<u64> },

    /// The request never got an answer. The URL is stripped from the underlying
    /// error before it is kept.
    #[error("could not reach the account service")]
    Network(#[source] reqwest::Error),

    /// The service faulted (5xx). Transient — this is what gets retried.
    #[error("the account service returned status {status}")]
    Server { status: u16 },

    /// A 4xx that is not a grant failure, a 401 or a 429: a weak password, an
    /// already-registered email, a malformed request.
    ///
    /// *Addition to the requested enum.* Folding these into
    /// [`AuthError::InvalidCredentials`] would tell a user that their password
    /// was wrong when the real problem is that the account already exists, and
    /// folding them into [`AuthError::Server`] would blame the backend for a
    /// client-side mistake. The human-readable detail is logged, not carried.
    #[error("the account service rejected the request (status {status})")]
    Rejected { status: u16 },

    /// Sign-up succeeded but returned no session, because the project requires
    /// email confirmation first.
    ///
    /// *Addition to the requested enum.* This is a correct, common deployment
    /// configuration; reporting it as [`AuthError::Malformed`] would tell the
    /// user their backend is broken when in fact they have mail waiting.
    #[error("check your email to confirm the account before signing in")]
    EmailConfirmationRequired,

    /// A 2xx whose body was not a session we can use.
    #[error("the account service returned an unexpected response")]
    Malformed,
}

impl AuthError {
    pub(super) fn from_reqwest(err: reqwest::Error) -> Self {
        // `without_url` drops the project URL from the message. Nothing secret
        // lives there, but errors are user-facing and the project ref is noise.
        AuthError::Network(err.without_url())
    }

    /// Whether retrying the identical request could plausibly succeed.
    pub(super) fn is_transient(&self) -> bool {
        matches!(
            self,
            AuthError::Network(_) | AuthError::Server { .. } | AuthError::RefreshRefused { .. }
        )
    }
}

/// GoTrue's codes for a refresh token that can never be exchanged again:
/// unknown or deleted, reused after rotation, or its session ended, timed out
/// or belongs to a banned or deleted user.
const DEAD_REFRESH_CODES: &[&str] = &[
    "refresh_token_not_found",
    "refresh_token_already_used",
    "session_not_found",
    "session_expired",
    "user_not_found",
    "user_banned",
];

/// Whether a refused refresh says, in a machine-readable code, that the
/// refresh token is dead.
///
/// Older GoTrue answers the OAuth shape `{"error":"invalid_grant"}`; newer
/// GoTrue answers `{"error_code":"refresh_token_not_found"}`, or `"code"`
/// with a string under the 2024-01-01 API version. The human-readable message
/// is never read. A body that is none of these proves nothing: a proxy, a WAF
/// or a gateway rejecting the API key can also answer 400 or 401.
pub(super) fn refresh_token_is_dead(body: &str) -> bool {
    #[derive(serde::Deserialize)]
    struct Envelope {
        error: Option<serde_json::Value>,
        error_code: Option<serde_json::Value>,
        code: Option<serde_json::Value>,
    }
    let Ok(envelope) = serde_json::from_str::<Envelope>(body) else {
        return false;
    };
    let named = |value: &Option<serde_json::Value>| {
        value
            .as_ref()
            .and_then(serde_json::Value::as_str)
            .is_some_and(|code| DEAD_REFRESH_CODES.contains(&code))
    };
    envelope.error.as_ref().and_then(serde_json::Value::as_str) == Some("invalid_grant")
        || named(&envelope.error_code)
        || named(&envelope.code)
}

/// Which grant we asked for. **This, not the response body, decides how a
/// `400`/`422` is reported** (manifest §4.6.1).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum GrantKind {
    /// `POST /auth/v1/signup`.
    SignUp,
    /// `grant_type=password` — a rejection means the credentials are wrong.
    Password,
    /// `grant_type=refresh_token` — a rejection means the session is dead.
    Refresh,
    /// `POST /auth/v1/recover` and the recovery `verify` — a rejection means
    /// the email or the code is wrong. GoTrue refuses a stale code with `403`.
    Recovery,
    /// A call authenticated by an existing access token (logout, password).
    Bearer,
}

/// Turn a response into its body text, or into the error the status means.
///
/// `grant` decides what a `400`/`422`/`401` means: bad credentials for the
/// password grant, a dead session for the refresh grant. For the refresh
/// grant, GoTrue's error code then decides whether the refusal is definitive.
pub(super) async fn classify(response: Response, grant: GrantKind) -> Result<String, AuthError> {
    let status = response.status();
    if status.is_success() {
        let body = read_capped(response, MAX_AUTH_BODY_BYTES)
            .await
            .map_err(|_| AuthError::Malformed)?;
        let text = String::from_utf8_lossy(&body).into_owned();
        return Ok(if text.is_empty() {
            "{}".to_string()
        } else {
            text
        });
    }

    let retry_after = retry_after_secs(response.headers());
    let code = status.as_u16();
    // Read the body before deciding so the failure is diagnosable. Only a
    // refused refresh reads it, for GoTrue's machine-readable code.
    let body =
        String::from_utf8_lossy(&read_prefix(response, MAX_AUTH_BODY_BYTES).await).into_owned();
    let detail = error_detail(&body);

    if status == StatusCode::TOO_MANY_REQUESTS {
        tracing::warn!(status = code, retry_after_secs = ?retry_after, detail = %detail, "auth throttled");
        return Err(AuthError::RateLimited {
            retry_after_secs: retry_after,
        });
    }

    if status.is_server_error() {
        tracing::warn!(status = code, detail = %detail, "auth service faulted");
        return Err(AuthError::Server { status: code });
    }

    // The disambiguation. GoTrue says `invalid_grant` for a wrong password and
    // for a dead refresh token; the grant we asked for is what tells them
    // apart (manifest §4.6.1). Never parse `detail` to decide this. A refused
    // refresh still has to name a dead token before it ends the session.
    let grant_failure = matches!(
        status,
        StatusCode::BAD_REQUEST | StatusCode::UNPROCESSABLE_ENTITY | StatusCode::UNAUTHORIZED
    ) || (grant == GrantKind::Recovery && status == StatusCode::FORBIDDEN);
    if grant_failure {
        match grant {
            GrantKind::Password | GrantKind::Recovery => {
                tracing::debug!(status = code, detail = %detail, "credential grant rejected");
                return Err(AuthError::InvalidCredentials);
            }
            GrantKind::Refresh if refresh_token_is_dead(&body) => {
                tracing::debug!(status = code, detail = %detail, "refresh token is dead");
                return Err(AuthError::SessionExpired);
            }
            GrantKind::Refresh | GrantKind::SignUp | GrantKind::Bearer => {}
        }
    }

    // A refusal that does not prove the token dead must not end the session:
    // callers forget the stored credentials on `SessionExpired`.
    if grant == GrantKind::Refresh {
        tracing::warn!(status = code, detail = %detail, "refresh refused; keeping the session");
        return Err(AuthError::RefreshRefused { status: code });
    }

    tracing::warn!(status = code, detail = %detail, "auth request rejected");
    Err(AuthError::Rejected { status: code })
}

// Tests
//
// Asserted through a real `reqwest` round trip against wiremock: the rule under
// test is what a status does to the *caller*, which includes whether the request
// was retried at all.

#[cfg(test)]
mod tests {
    use super::super::stub::{Reply, Stub};
    use super::super::testkit::{client, fast_retry, password, session_body, ANON, INVALID_GRANT};
    use super::*;
    use crate::auth::SupabaseAuth;
    use crate::CloudConfig;

    // -- the disambiguation, both directions ------------------------------

    #[tokio::test]
    async fn invalid_grant_on_the_password_grant_is_bad_credentials() {
        let stub = Stub::start(vec![Reply::json(400, INVALID_GRANT)], 1).await;
        let err = client(&stub)
            .sign_in("alice@example.com", &password())
            .await
            .expect_err("should fail");
        assert!(
            matches!(err, AuthError::InvalidCredentials),
            "password grant must not report a dead session, got {err:?}"
        );
    }

    #[tokio::test]
    async fn the_same_body_on_the_refresh_grant_is_an_expired_session() {
        let stub = Stub::start(vec![Reply::json(400, INVALID_GRANT)], 1).await;
        let err = client(&stub)
            .refresh("dead-refresh-token")
            .await
            .expect_err("should fail");
        assert!(
            matches!(err, AuthError::SessionExpired),
            "refresh grant must not report bad credentials, got {err:?}"
        );
    }

    #[tokio::test]
    async fn the_disambiguation_holds_for_422_and_401_too() {
        for status in [422, 401] {
            let stub = Stub::start(vec![Reply::json(status, INVALID_GRANT)], 1).await;
            let err = client(&stub)
                .sign_in("a@b.co", &password())
                .await
                .unwrap_err();
            assert!(matches!(err, AuthError::InvalidCredentials), "{status}");

            let stub = Stub::start(vec![Reply::json(status, INVALID_GRANT)], 1).await;
            let err = client(&stub).refresh("t").await.unwrap_err();
            assert!(matches!(err, AuthError::SessionExpired), "{status}");
        }
    }

    #[tokio::test]
    async fn every_gotrue_spelling_of_a_dead_refresh_token_ends_the_session() {
        for code in DEAD_REFRESH_CODES {
            for body in [
                format!(r#"{{"code":400,"error_code":"{code}","msg":"Invalid Refresh Token"}}"#),
                format!(r#"{{"code":"{code}","message":"Invalid Refresh Token"}}"#),
            ] {
                let stub = Stub::start(vec![Reply::json(400, &body)], 1).await;
                let err = client(&stub).refresh("dead").await.unwrap_err();
                assert!(matches!(err, AuthError::SessionExpired), "{body}: {err:?}");
            }
        }
    }

    #[tokio::test]
    async fn a_refused_refresh_that_names_no_dead_token_is_retried_and_kept() {
        // A WAF page, a gateway that rejects the API key, a GoTrue code that
        // says nothing about the token, and an unrecognised code: none of them
        // proves the refresh token dead, so none may end the session.
        for (status, reply) in [
            (403, Reply::text(403, "<html>Request blocked</html>")),
            (401, Reply::json(401, r#"{"message":"Invalid API key"}"#)),
            (
                400,
                Reply::json(400, r#"{"code":400,"error_code":"validation_failed"}"#),
            ),
            (
                400,
                Reply::json(400, r#"{"error":"temporarily_unavailable"}"#),
            ),
            (422, Reply::text(422, "")),
        ] {
            let stub = Stub::start(vec![reply], 1..).await;
            let err = client(&stub).refresh("live").await.unwrap_err();
            assert!(
                matches!(err, AuthError::RefreshRefused { status: s } if s == status),
                "{status}: {err:?}"
            );
            assert!(stub.request_count().await > 1, "{status} was not retried");
        }
    }

    #[tokio::test]
    async fn a_refused_refresh_recovers_once_the_proxy_lets_it_through() {
        let stub = Stub::start(
            vec![
                Reply::text(403, "<html>blocked</html>"),
                Reply::json(200, &session_body("at", "rt", 60)),
            ],
            2,
        )
        .await;
        let session = client(&stub).refresh("live").await.expect("refresh");
        assert_eq!(session.refresh_token, "rt");
    }

    #[test]
    fn only_a_machine_readable_code_proves_a_refresh_token_dead() {
        assert!(refresh_token_is_dead(INVALID_GRANT));
        for body in [
            "",
            "not json",
            "[]",
            r#"{"msg":"Invalid Refresh Token: Refresh Token Not Found"}"#,
            r#"{"error_description":"refresh_token_not_found"}"#,
            r#"{"error":{"code":"invalid_grant"}}"#,
            r#"{"code":400}"#,
        ] {
            assert!(!refresh_token_is_dead(body), "{body}");
        }
    }

    #[tokio::test]
    async fn a_grant_failure_is_not_retried() {
        let stub = Stub::start(vec![Reply::json(400, INVALID_GRANT)], 1).await;
        let _ = client(&stub).sign_in("a@b.co", &password()).await;
        assert_eq!(
            stub.request_count().await,
            1,
            "a wrong password is permanent"
        );
    }

    // -- 429 ---------------------------------------------------------------

    #[tokio::test]
    async fn a_429_surfaces_retry_after_in_seconds() {
        let stub = Stub::start(
            vec![Reply::json(429, r#"{"message":"too many requests"}"#)
                .with_header("retry-after", "42")],
            1,
        )
        .await;
        let err = client(&stub)
            .sign_in("a@b.co", &password())
            .await
            .unwrap_err();
        match err {
            AuthError::RateLimited { retry_after_secs } => {
                assert_eq!(retry_after_secs, Some(42));
            }
            other => panic!("expected RateLimited, got {other:?}"),
        }
        assert_eq!(
            stub.request_count().await,
            1,
            "a 429 must not be retried here"
        );
    }

    #[tokio::test]
    async fn a_429_without_the_header_still_reports_rate_limiting() {
        let stub = Stub::start(vec![Reply::json(429, "{}")], 1).await;
        let err = client(&stub)
            .sign_in("a@b.co", &password())
            .await
            .unwrap_err();
        assert!(
            matches!(
                err,
                AuthError::RateLimited {
                    retry_after_secs: None
                }
            ),
            "{err:?}"
        );
    }

    // -- 5xx and retry ------------------------------------------------------

    #[tokio::test]
    async fn a_5xx_is_transient_and_is_retried() {
        let stub = Stub::start(
            vec![
                Reply::text(502, "<html>bad gateway</html>"),
                Reply::json(200, &session_body("at", "rt", 60)),
            ],
            2,
        )
        .await;
        let session = client(&stub)
            .sign_in("a@b.co", &password())
            .await
            .expect("sign-in");
        assert_eq!(session.access_token, "at");
        assert_eq!(stub.request_count().await, 2);
    }

    #[tokio::test]
    async fn a_permanent_5xx_gives_up_and_reports_the_status() {
        let stub = Stub::start(vec![Reply::text(503, "down")], 1..).await;
        let err = client(&stub)
            .sign_in("a@b.co", &password())
            .await
            .unwrap_err();
        assert!(matches!(err, AuthError::Server { status: 503 }), "{err:?}");
        assert!(
            stub.request_count().await > 1,
            "a 5xx should have been retried"
        );
    }

    #[tokio::test]
    async fn a_signup_rejection_is_neither_bad_credentials_nor_a_server_fault() {
        let stub = Stub::start(
            vec![Reply::json(
                422,
                r#"{"code":422,"msg":"User already registered"}"#,
            )],
            1,
        )
        .await;
        let err = client(&stub)
            .sign_up("taken@example.com", &password())
            .await
            .unwrap_err();
        assert!(
            matches!(err, AuthError::Rejected { status: 422 }),
            "{err:?}"
        );
    }

    // -- no paths in errors -------------------------------------------------

    #[tokio::test]
    async fn a_network_failure_message_carries_no_url_or_path() {
        // Port 1 on loopback refuses immediately.
        let auth =
            SupabaseAuth::new(CloudConfig::new_loopback("http://127.0.0.1:1", ANON).unwrap())
                .with_retry_policy(fast_retry());
        let err = auth.sign_in("a@b.co", &password()).await.unwrap_err();
        assert!(matches!(err, AuthError::Network(_)), "{err:?}");
        let rendered = format!("{err}");
        assert!(!rendered.contains('/'), "no path-shaped text: {rendered}");
    }
}
