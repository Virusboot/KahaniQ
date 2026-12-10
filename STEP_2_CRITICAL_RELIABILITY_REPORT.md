# KAHANIQ — STEP 2: Critical Reliability & Security Remediation Report

**Baseline**: `f936c76` on `main`  
**Scope**: High-priority findings from `AI_QUALITY_AUDIT.md` only.

---

## 1. High Priority A — Production-Safe Rate Limiting
- **Root Cause**: `@nestjs/throttler` defaulted to in-memory storage, which is single-instance only.
- **Fix**: Added `validateRateLimitConfig()` in `backend/src/auth/throttler-config.ts` and wired it into `ThrottlerModule.forRootAsync` in `backend/src/app.module.ts`.
  - In `NODE_ENV=production`, startup fails fast (`FATAL: REDIS_URL or ALLOW_SINGLE_INSTANCE_THROTTLER=true is required in production`) unless `REDIS_URL` or `ALLOW_SINGLE_INSTANCE_THROTTLER=true` is explicitly configured.
  - Multi-instance distributed Redis testing is **BLOCKED** (₹0 local environment has no Redis instance).

## 2. High Priority B — Invalidate JWT Access After Account Deletion
- **Root Cause**: `JwtStrategy.validate()` returned the JWT payload without checking PostgreSQL.
- **Fix**: Injected `PrismaService` into `JwtStrategy` (`backend/src/auth/jwt.strategy.ts`) to verify `prisma.user.findUnique({ where: { id: payload.sub } })` and throw `UnauthorizedException` (`HTTP 401`) if the account is deleted or missing.

## 3. Verification Results
- **Live Deleted-User JWT Test**: **PASS** (`User A /me before: 200 | DELETE /auth/account: 200 | User A /me after: 401 | User B /me: 200`).
- **Backend Build & Jest (`npm run build && npm test`)**: **PASS** (`9` suites, `26` tests passed, including `security.spec.ts`).
- **Flutter Analyze & Test**: **PASS** (`No issues found!`, `1` test passed).
