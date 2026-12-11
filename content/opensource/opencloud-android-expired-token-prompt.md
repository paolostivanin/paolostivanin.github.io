---
title: "Why my Android app kept saying the access token had expired"
date: 2026-12-11T09:48:00+01:00
draft: false
tags: ["opencloud", "android", "oauth", "mtls", "security"]
summary: "OpenCloud's Android app treated every failed token refresh as an expired login. Four upstream pull requests tell a network error from a rejected token, and keep tokens out of the logs."
---

**TL;DR:** The OpenCloud Android app sent users back to the login screen with
"The access token has expired or become invalid" whenever a silent token
refresh failed, a dropped connection included. In the identity provider log of
one affected user, no refresh had been rejected. Four pull requests, the last
two merged on 7 and 8 December, tell a rejected token from a transient failure,
send the client certificate on the whole refresh path, stop a race that
discarded refreshed tokens, and keep tokens out of the logs users send to
support. The latest tagged release, 1.3.2, does not have them yet.

## How I got here

I use the app against my own OpenCloud server behind Cloudflare, which requires
a client certificate (mTLS). [#116](https://github.com/opencloud-eu/android/pull/116)
added certificate support through the Android KeyChain.
[#205](https://github.com/opencloud-eu/android/pull/205) fixed a re-login that
lost the certificate: the server's HTTP 403 page was parsed as JSON and shown
as "Malformed server configuration", and only a reinstall recovered the
account. [guruz](https://github.com/guruz) reviewed and merged both.

## What the app did

When the access token has expired, the app's authenticator trades the refresh
token for a new one. In the old code, any failure of that exchange returned no
token: a timeout, no network, a 5xx from the identity provider, a failed
discovery request. The account manager got an intent for the login screen
instead. The failed request was retried with an empty header, literally
`Bearer `, got a second 401, and surfaced as an expired session. Background
uploads were marked as permanently failed. On an mTLS server the probe that
checks the token had no client certificate, so an expired token was never
detected there.

## What the identity provider saw

A user on Authelia 4.39.28 with OpenCloud 9.1.1, on a LAN without mTLS, posted
[a field report](https://github.com/opencloud-eu/android/pull/237#issuecomment-7238597577).
Their refresh token chain kept rotating, every refresh succeeded, and the
Authelia log had no `invalid_grant`. In app 1.3.2, each "expired" prompt came
right after a burst of parallel requests that all got a 401, followed by
exactly one refresh. That fits a race: a parallel request wiped the token that
another one had just refreshed.

With the fix, the same user saw the access token expire three times (14:51,
16:00, 18:09). Each time 3 or 4 parallel requests got a 401, one refresh
followed within a second, and no prompt appeared. After they revoked the
refresh token in Authelia, the refresh was rejected and the app asked for a new
login, which is what should happen
([second report](https://github.com/opencloud-eu/android/pull/237#issuecomment-7260642602)).
A second user,
[behind Cloudflare mTLS on mobile data](https://github.com/opencloud-eu/android/pull/237#issuecomment-7047043963),
saw the refresh go through with the client certificate and closed their own
duplicate pull request.

## The fixes

[#237](https://github.com/opencloud-eu/android/pull/237) changed 25 files (744
lines added, 104 removed, tests included) and took 57 days from opening to
merge. Two of its new unit tests fail on the old code.

| What the user saw | Cause | Fix |
|---|---|---|
| "Malformed server configuration" on re-login behind mTLS | Certificate lost on re-login, HTML 403 parsed as JSON | #205 |
| "Access token expired" after a dropped connection | Any failed refresh treated as a rejected token | #237: only a rejection by the identity provider asks for a new login |
| The same prompt on an mTLS server | The probe, discovery and refresh sent no client certificate | #237 |
| The same prompt after parallel requests | Refreshes not serialised; `clearPassword` wiped a fresh token | #237: refreshes run under a lock |
| Tokens in the logs | See below | #237, [#282](https://github.com/opencloud-eu/android/pull/282) |

## The logs

The app can write its logs to files, and users share them with support. The old
authenticator logged the refresh token before each refresh and the new tokens
after each successful one, and #237 takes them out of those lines. Review by
[wernrab](https://github.com/wernrab) found that the sign-in path still logged
the full token response, with the 30-day refresh token in it, and the
authorization code. Two follow-up commits remove those lines and the client
registration response (it holds the client secret), mask secrets in the
`toString()` of `TokenResponse` and `ClientRegistrationInfo` on wernrab's
suggestion, and log the redirect URI without its query, which carries the
authorization code. Tests check that `toString()` contains none of the secrets.

#282 covers the HTTP logs, a separate setting. The interceptor hid only the
`Authorization` header. Request and response bodies, session cookies and
share-link passwords were logged as they were. They are now masked behind the
existing redaction setting (on by default, set through MDM). wernrab reviewed
and merged #237 and #282.

## Not verified

I ran the unit tests and installed the build as an update on a phone with my
mTLS setup. I did not test against a real identity provider myself, and the
pull request says so. A user did, with Authelia, on the first log fix (commit
101da8b99) and not on the final commits. Authelia is the only identity provider
named in the reports. The maintainer announced 1.3.3 for Open Testing on 9
December. I have not checked whether it contains #282. The log fixes cover what
review and a code search found. Another statement may still log a secret.

---

**How this was made**\
AI help: an AI agent traced the token refresh and login redirect code paths,
searched the code for log statements that print secrets, and wrote the unit
tests.\
Code: reviewed line by line by me, like any other patch, and checked on my
device and in the users' field tests.
