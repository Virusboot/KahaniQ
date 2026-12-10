# KAHANIQ — AI Quality, Conversation Intelligence & Production Reliability Audit

**Baseline Commit**: `f936c76` on `main`  
**Audit Scope**: NestJS backend AI routing, prompt construction, memory, story continuity, wallet/concurrency, security, and Flutter chat UX.

---

## 1. Executive Summary
KAHANIQ has a working, cloud-only `FREE` AI pipeline (`OpenRouterAiProvider` with `nvidia/nemotron-3-ultra-550b-a55b:free`), deterministic Hindi/Hinglish/English `MemoryFact` extraction, `StoryEngineService` + `ObjectiveProgressionService`, atomic wallet debit/refund, and `helmet` + `@nestjs/throttler` security hardening.

---

## 2. Prioritized Findings

### High Priority
1. **In-Memory Rate Limiting (`ThrottlerModule`)**
   - **Location**: `backend/src/app.module.ts`
   - **Root Cause**: Default in-memory throttler storage is single-instance only.
   - **User Impact**: Multi-instance horizontal scaling would not share rate-limit counters.
   - **Recommended Fix**: Keep single-instance for ₹0 Render Free launch; add Redis throttler storage before scaling horizontally.
   - **Verification**: `POST /auth/login` 12-request burst test (`HTTP 429` on 11th/12th).

2. **No Refresh Token / Token Revocation List**
   - **Location**: `backend/src/auth/jwt.strategy.ts`, `backend/src/auth/auth.service.ts`
   - **Root Cause**: Stateless 7-day JWTs without server-side revocation.
   - **User Impact**: Deleted accounts are rejected by DB lookups on DB-backed endpoints, but `/auth/me` only reads JWT payload.
   - **Recommended Fix**: Validate user existence in `JwtStrategy.validate()` or maintain a lightweight revocation check for deleted accounts.

### Medium Priority
3. **No Moderation / Content Safety Filter on User/AI Text**
   - **Location**: `backend/src/chat/chat.service.ts`
   - **Root Cause**: No server-side pre/post-filter for underage sexualization, self-harm crisis messages, or targeted threats.
   - **User Impact**: Relies solely on upstream model safety filters.
   - **Recommended Fix**: Add lightweight server-side keyword/policy guardrails and crisis-response handling before public launch.

4. **No Admin AI Diagnostics Endpoint**
   - **Location**: `backend/src/ai/ai-router.service.ts`
   - **Root Cause**: `AiUsageLog` is persisted in PostgreSQL, but no admin-only aggregation endpoint exposes success rate, p90/p95 latency, or 429 counts.
   - **Recommended Fix**: Add an admin-guarded diagnostics endpoint reading `AiUsageLog`.

### Low Priority
5. **Android Release Signing & Production `API_BASE_URL`**
   - **Location**: `lib/data/api_client.dart`, `android/app/build.gradle.kts`
   - **Root Cause**: `ApiClient` enforces HTTPS `API_BASE_URL` in `kReleaseMode`, but production Neon/Render URLs and release keystore are not yet provisioned.
   - **Recommended Fix**: Provision Neon + Render and build release AAB with `--dart-define=API_BASE_URL=https://...`.

---

## 3. Verified Working Systems (No Regression)
- **Cloud-Only `FREE` Routing**: `OpenRouterAiProvider` (`nvidia/nemotron-3-ultra-550b-a55b:free`) verified live (`4/4` `HTTP 201`, `0` Ollama calls, `0` paid calls).
- **Hindi/Hinglish Memory**: `Ananya`, `Jaipur`, `masala dosa` extracted and recalled live; User A/B isolation verified.
- **Story Engine**: `hidden_library_test` Branch A (`ending_truth_revealed`) and Branch B (`ending_silent_departure`) verified live.
- **Security**: `getValidatedJwtSecret()` fail-fast, `helmet()`, `@nestjs/throttler`, `DELETE /auth/account`, `DELETE /conversations/:conversationId`.
