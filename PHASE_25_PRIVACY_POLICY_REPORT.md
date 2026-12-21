# KAHANIQ — PHASE 25: PRIVACY POLICY REPORT

## 1. Public Privacy Policy URL
- **Primary URL**: `https://kahaniq.enzonic.dev/privacy-policy` (alias `https://kahaniq.enzonic.dev/privacy` also supported)
- **Implementation**: `backend/src/health/health.controller.ts` (`@Get('privacy-policy')`, `Content-Type: text/html; charset=utf-8`, mobile-responsive KAHANIQ dark editorial styling, no authentication required).
- **Flutter Link**: Added `Privacy Policy` entry in `lib/features/profile/settings_screen.dart`.

## 2. Data Practices Covered
- Account registration (`email`, `username`, bcrypt `passwordHash`), profile/creator info, chat messages, character memory facts, relationship/emotion states, virtual coin wallet transactions, OpenRouter AI inference, Neon PostgreSQL storage, Enzonic Deploy hosting, and `DELETE /auth/account` deletion.
- **Remaining Placeholder**: `[Insert Verified Support Email]` in Section 13 (Contact Information).

## 3. Verification
- **Backend (`npm run build && npm test`)**: **PASS** (`15/15` Jest suites, `45/45` tests).
- **Flutter (`flutter analyze && flutter test`)**: **PASS** (`No issues found!`, `1/1` widget test).
