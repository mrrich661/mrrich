 import { X509Certificate, verify as cryptoVerify } from 'crypto'; /**

* Offline verification of StoreKit 2 signed transactions (JWS).

*

* Apple signs every StoreKit 2 transaction with an ES256 JWS whose header carries the full
* x5c certificate chain (leaf -> Apple Worldwide Developer Relations intermediate -> Apple Root CA - G3).
* Apple's guidance is to verify these signatures locally: confirm the chain roots in Apple's
* pinned root certificate, verify the leaf's signature over the JWS, then trust the payload.
* No network call to Apple is required.

*/

// Apple Root CA - G3, pinned. (https://www.apple.com/certificateauthority/AppleRootCA-G3.cer) const APPLE_ROOT_CA_G3_PEM = `-----BEGIN CERTIFICATE----- MIICQzCCAcmgAwIBAgIILcX8iNLFS5UwCgYIKoZIzj0EAwMwZzEbMBkGA1UEAwwS QXBwbGUgUm9vdCBDQSAtIEczMSYwJAYDVQQLDB1BcHBsZSBDZXJ0aWZpY2F0aW9u IEF1dGhvcml0eTETMBEGA1UECgwKQXBwbGUgSW5jLjELMAkGA1UEBhMCVVMwHhcN MTQwNDMwMTgxOTA2WhcNMzkwNDMwMTgxOTA2WjBnMRswGQYDVQQDDBJBcHBsZSBS b290IENBIC0gRzMxJjAkBgNVBAsMHUFwcGxlIENlcnRpZmljYXRpb24gQXV0aG9y aXR5MRMwEQYDVQQKDApBcHBsZSBJbmMuMQswCQYDVQQGEwJVUzB2MBAGByqGSM49 AgEGBSuBBAAiA2IABJjpLz1AcqTtkyJygRMc3RCV8cWjTnHcFBbZDuWmBSp3ZHtf TjjTuxxEtX/1H7YyYl3J6YRbTzBPEVoA/VhYDKX1DyxNB0cTddqXl5dvMVztK517 145 / 316 nodejs_space/src/app-store-purchases/apple-jws.ts IDvYuVTZXpmkOlEKMaNCMEAwHQYDVR0OBBYEFLuw3qFYM4iapIqZ3r6966/ayySr MA8GA1UdEwEB/wQFMAMBAf8wDgYDVR0PAQH/BAQDAgEGMAoGCCqGSM49BAMDA2gA MGUCMQCD6cHEFl4aXTQY2e3v9GwOAEZLuN+yRhHFD/3meoyhpmvOwgPUnPWTxnS4 at+qIxUCMG1mihDK1A3UT82NQz60imOlM27jbdoXt2QfyFMm+YhidDkLF1vLUagM 6BgD56KyKA== -----END CERTIFICATE-----`; const APPLE_ROOT_FINGERPRINT_256 = '63:34:3A:BF:B8:9A:6A:03:EB:B5:7E:9B:3F:5F:A7:BE:7C:4F:5C:75:6F:30:17:B3:A8:C4:88:C3:65:3E:91:79'; const appleRoot = new X509Certificate(APPLE_ROOT_CA_G3_PEM); export interface AppleTransactionPayload { transactionId: string; originalTransactionId: string; bundleId: string; productId: string; purchaseDate?: number; // ms since epoch expiresDate?: number; // ms since epoch (subscriptions) revocationDate?: number; // ms since epoch (refunded / revoked) type?: string; inAppOwnershipType?: string; environment?: string; // 'Production' | 'Sandbox' signedDate?: number; [k: string]: unknown; } function b64urlToJson(part: string): any { return JSON.parse(Buffer.from(part, 'base64url').toString('utf8')); } function certWithinValidity(cert: X509Certificate, now: Date): boolean { const from = new Date(cert.validFrom); const to = new Date(cert.validTo); return now >= from && now <= to; } /**

* Verifies a StoreKit 2 JWS and returns its decoded, trusted payload.
* Throws on any failure (malformed JWS, broken chain, bad signature, untrusted root).

*/

export function verifyAppleJws(jws: string): AppleTransactionPayload { const parts = jws.split('.'); if (parts.length !== 3) { throw new Error('Malformed JWS: expected 3 segments'); } const [headerB64, payloadB64, signatureB64] = parts; const header = b64urlToJson(headerB64); if (header.alg !== 'ES256') { throw new Error(`Unsupported JWS alg: ${header.alg}`); } const x5c: string[] = header.x5c; if (!Array.isArray(x5c) || x5c.length < 2) { throw new Error('JWS header missing x5c certificate chain'); } // Build the certificate chain from the x5c (base64 DER) entries.

const chain = x5c.map((b64) => new X509Certificate(Buffer.from(b64, 'base64'))); const leaf = chain[0]; const root = chain[chain.length - 1]; const now = new Date(); // 1. The embedded root must be exactly Apple Root CA - G3 (pinned fingerprint).

if (root.fingerprint256 !== APPLE_ROOT_FINGERPRINT_256) {

throw new Error('JWS chain does not terminate in the pinned Apple Root CA - G3'); } // 2. Every certificate in the chain must be currently valid.

for (const cert of chain) {

if (!certWithinValidity(cert, now)) {

throw new Error('A certificate in the JWS chain is expired or not yet valid'); } } // 3. Each certificate must be signed by the next one up, up to the pinned root.

146 / 316

nodejs_space/src/app-store-purchases/apple-jws.ts

for (let i = 0; i < chain.length - 1; i++) {

if (!chain[i].verify(chain[i + 1].publicKey)) {

throw new Error('JWS certificate chain signature check failed'); } } // The top of the embedded chain must match our pinned root (defence in depth beyond fingerprint).

if (!root.verify(appleRoot.publicKey)) {

throw new Error('JWS root certificate is not the trusted Apple root'); } // 4. Verify the JWS signature over header.payload with the leaf's public key (ES256 / P1363).

const signingInput = Buffer.from(`${headerB64}.${payloadB64}`); const signature = Buffer.from(signatureB64, 'base64url'); const ok = cryptoVerify( 'sha256', signingInput, { key: leaf.publicKey, dsaEncoding: 'ieee-p1363' }, signature, ); if (!ok) { throw new Error('JWS signature verification failed'); } // 5. Trusted payload.

return b64urlToJson(payloadB64) as AppleTransactionPayload;

}

