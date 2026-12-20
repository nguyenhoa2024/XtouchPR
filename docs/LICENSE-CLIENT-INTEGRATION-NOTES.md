# iOS license client

The owner must set `MocServerURL = https://xtouchpr.purysever.com/api/v1/license` before deployment. The existing unconfigured mode and debug override are unchanged.

**Deployment blocker.** The checked-in `license-server/src/routes/apiV1.ts` mounts `/verify` and lacks `/check`. In `src/license/engine.ts`, the response omits epoch `expires` and signs `licenseId` without returning it. Confirm the deployed server supplies the contract below before switching the app. Missing epoch expiry always denies access.

## Contract and decisions

- POST JSON `{device,key}` to `/activate` or `/check` under the base URL. Only HTTP 200 with `valid: true` and numeric `expires` strictly after the current Unix time can unlock. Perpetual licenses still need a future epoch. Device counts are ignored.
- An absent reason or `ok` permits evaluation. Other reasons deny access. Vietnamese fallback and English messages distinguish invalid/not_found, expired, revoked, locked, device_limit, device_unknown and error. HTTP 400 can supply a denial message.
- HTTP 5xx and existing transient transport errors preserve only an active, unexpired view during rechecks. Background scheduling stays suspended pending verification. Activation failures never grant access.

## Attestation

For a signed reply the client fetches active Ed25519 SPKI PEM keys via HTTPS GET `/keys` under the same base, caching by base and kid in memory. Trust depends on HTTPS. Unsigned replies and unknown kids (including unavailable key discovery on a cache miss) use the legacy gate. Incomplete signature/kid pairs fail.

For a known kid, CryptoKit verifies the base64 signature over compact UTF-8 JSON in this order: `deviceHash` (lowercase SHA-256 hex of raw device UTF-8), `expiresAt` (original ISO string or null), `issuedAt` (original ISO string), `licenseId`, `valid`. Missing issuedAt or licenseId and invalid signatures deny access. The signature does not cover numeric expires or perpetual. It cannot independently authenticate the epoch or replace the gate.
