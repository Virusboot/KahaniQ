import { UnauthorizedException } from '@nestjs/common';
import { AuthService } from '../src/auth/auth.service';
import { getValidatedJwtSecret } from '../src/auth/jwt-config';

describe('Security & Account Lifecycle', () => {
  const origEnv = process.env.NODE_ENV;
  const origSecret = process.env.JWT_SECRET;

  afterEach(() => {
    process.env.NODE_ENV = origEnv;
    if (origSecret === undefined) {
      delete process.env.JWT_SECRET;
    } else {
      process.env.JWT_SECRET = origSecret;
    }
  });

  it('fails fast in production when JWT_SECRET is missing or weak', () => {
    process.env.NODE_ENV = 'production';
    delete process.env.JWT_SECRET;
    expect(() => getValidatedJwtSecret()).toThrow(/FATAL: JWT_SECRET/);

    process.env.JWT_SECRET = 'short-secret';
    expect(() => getValidatedJwtSecret()).toThrow(/FATAL: JWT_SECRET/);

    process.env.JWT_SECRET = 'dev-only-change-in-prod-but-still-bad';
    expect(() => getValidatedJwtSecret()).not.toThrow();
  });

  it('allows development fallback when NODE_ENV is not production', () => {
    process.env.NODE_ENV = 'development';
    delete process.env.JWT_SECRET;
    expect(getValidatedJwtSecret()).toBe('dev-only-change-in-prod');
  });

  it('AuthService.deleteAccount requires explicit confirmation and is idempotent', async () => {
    const mockTx = {
      storyEvent: { deleteMany: jest.fn().mockResolvedValue({}) },
      objectiveProgress: { deleteMany: jest.fn().mockResolvedValue({}) },
      user: { delete: jest.fn().mockResolvedValue({}) },
    };
    const mockPrisma: any = {
      user: {
        findUnique: jest
          .fn()
          .mockResolvedValueOnce({ id: 'u1' })
          .mockResolvedValueOnce(null),
      },
      $transaction: jest.fn().mockImplementation((fn) => fn(mockTx)),
    };
    const auth = new AuthService(mockPrisma, {} as any);

    await expect(auth.deleteAccount('u1', 'WRONG')).rejects.toThrow(
      UnauthorizedException,
    );

    const r1 = await auth.deleteAccount('u1', 'DELETE_MY_ACCOUNT');
    expect(r1).toEqual({ deleted: true });
    expect(mockTx.user.delete).toHaveBeenCalledWith({ where: { id: 'u1' } });

    const r2 = await auth.deleteAccount('u1', 'DELETE_MY_ACCOUNT');
    expect(r2).toEqual({ deleted: true, alreadyDeleted: true });
  });
});
