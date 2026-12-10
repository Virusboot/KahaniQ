export function validateRateLimitConfig(): void {
  const isProd = process.env.NODE_ENV === 'production';
  if (!isProd) return;

  const hasRedis = Boolean(process.env.REDIS_URL?.trim());
  const singleInstanceExplicit =
    process.env.ALLOW_SINGLE_INSTANCE_THROTTLER === 'true';

  if (!hasRedis && !singleInstanceExplicit) {
    throw new Error(
      'FATAL: REDIS_URL or ALLOW_SINGLE_INSTANCE_THROTTLER=true is required in production',
    );
  }
}
