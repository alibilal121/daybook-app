# Independent mobile configuration (review candidate)

Default API origin: http://127.0.0.1:3000
Default website/media origin: http://127.0.0.1:5173

Set your own origins using Dart compile-time defines. Example:

    flutter run -d chrome --dart-define=ERYDU_API_ORIGIN=http://127.0.0.1:3000 --dart-define=ERYDU_WEBSITE_ORIGIN=http://127.0.0.1:5173

The API origin must not contain a trailing slash or the /api suffix.
For physical devices use a reachable development host and appropriate HTTPS configuration; device loopback is not the development computer.

Push is disabled by default. To enable it, configure your own Firebase project and provide ERYDU_ENABLE_FIREBASE=true, ERYDU_FIREBASE_API_KEY, ERYDU_FIREBASE_APP_ID, ERYDU_FIREBASE_SENDER_ID, and ERYDU_FIREBASE_PROJECT_ID. Web push also requires an independently configured worker and VAPID public key and explicit ERYDU_FIREBASE_WEB_WORKER_CONFIGURED=true. Native integration and enabled-push paths require separate validation. Do not place private credentials in Dart defines or client code.

This is a private review candidate, not a certified standalone distribution. Existing educational fixtures, references and native signing identifiers remain to be reviewed before public distribution. No original learning data is intentionally deleted. The local API is not included in this branch.

Verification: Flutter static analysis passed; 497 tests passed, 11 skipped, zero failed, including local-default configuration and disabled push tests. Production deployment unchanged.

## Fixture privacy review

Eight tracked educational JSON fixtures have been verified to differ only by replacement of the original hosted API origin with a reserved example media domain. Runtime translation values use local service references. Three test email identities were replaced consistently by synthetic addresses under example.invalid. No educational question, answer, number, or path was intentionally removed. The 497-test suite still passed. These checks do not clear third-party rights, native signing identifiers, or the live database for publication.
