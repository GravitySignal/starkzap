# Starkzap Due Diligence (2026-02-23)

This document records a full technical pass over the current upstream codebase and requests targeted team verification.

## Validation Run Summary
- `npm install` completed.
- `npm run typecheck` passed.
- `npm run build` passed.
- Unit tests: **327 passed / 5 failed**.
- Integration tests: **deploy + ERC20 passed**, **staking integration failed in non-forked devnet**.

## Observations
1. **Publishability mismatch**
- `README.md` instructs `npm install starkzap`.
- `npm view starkzap` currently returns 404 (package not found).

2. **Repository metadata drift**
- `package.json` points to old repo slug (`keep-starknet-strange/x`) in `homepage`, `bugs`, and `repository`.

3. **License reference mismatch**
- `README.md` references `LICENSE`, but no root `LICENSE` file exists.

4. **Naming consistency gaps in examples**
- `examples/flappy-bird` still imports package alias `x` instead of `starkzap`.

5. **Mobile example docs not curated**
- `examples/mobile/README.md` remains generic Expo boilerplate.

6. **Unit-test expectation mismatch (Privy URL policy)**
- `tests/privy-signer.test.ts` expects insecure non-localhost `http://` URL rejection.
- Current implementation in `src/utils/url.ts` allows both `http://` and `https://`.

7. **"Unit" sponsorship tests require live RPC**
- `tests/sponsorship.test.ts` calls `sdk.connectWallet()` without mocking chain RPC.
- This causes network-dependent failures under isolated CI.

8. **Staking integration precondition mismatch**
- Integration setup launches plain devnet by default.
- `tests/integration/staking.test.ts` assumes forked staking contracts and fails with `Contract not found` when not forked.

9. **Example server hardening gaps (pre-production)**
- `examples/server/server.ts` uses local JSON for wallet/account mappings.
- `/api/wallet/sign` signs by `walletId` without auth middleware in sample flow.
- Acceptable for demo usage; should be hardened for production guidance.

## Suggested Priority
- **P0**: Decide package publish strategy (`starkzap` name + release process).
- **P0**: Align package metadata and add missing `LICENSE`.
- **P1**: Stabilize test taxonomy (pure unit vs network/fork integration).
- **P1**: Fix naming consistency in examples (`x` vs `starkzap`).
- **P1**: Harden example server auth/signing boundaries and docs.
- **P2**: Replace mobile README boilerplate with project-specific instructions.

## Review Requests
Please review this file and reply with pass/fail + blockers for your area:
- Publish/release readiness
- Test reliability/environment gating
- Security hardening for example server
- Docs/example consistency
