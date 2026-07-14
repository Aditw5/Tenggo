import { BadRequestException } from '@nestjs/common';
import { User } from '@prisma/client';
import { EmailOtpService } from './email-otp.service';

describe('EmailOtpService', () => {
  const user = {
    id: 'user-1',
    firebaseUid: 'firebase-1',
    email: 'user@example.com',
  } as User;

  function setup() {
    let challenge: Record<string, any> | null = null;
    let deliveredCode = '';
    const challengeRepository = {
      findFirst: jest.fn(async () => challenge),
      updateMany: jest.fn(async ({ data }) => {
        if (challenge) Object.assign(challenge, data);
        return { count: challenge ? 1 : 0 };
      }),
      create: jest.fn(async ({ data }) => {
        challenge = {
          id: 'otp-1',
          attempts: 0,
          consumedAt: null,
          createdAt: new Date(),
          ...data,
        };
        return challenge;
      }),
      update: jest.fn(async ({ data }) => {
        if (challenge) Object.assign(challenge, data);
        return challenge;
      }),
      delete: jest.fn(),
    };
    const prisma = {
      emailOtpChallenge: challengeRepository,
      $transaction: jest.fn(async (action) =>
        action({ emailOtpChallenge: challengeRepository }),
      ),
    };
    const firebase = {
      isEmailVerified: jest.fn(async () => false),
      markEmailVerified: jest.fn(async () => undefined),
    };
    const mail = {
      sendEmailOtp: jest.fn(async (_email: string, code: string) => {
        deliveredCode = code;
      }),
    };
    const config = { get: jest.fn(() => 'test-pepper') };
    const service = new EmailOtpService(
      prisma as any,
      firebase as any,
      mail as any,
      config as any,
    );

    return {
      service,
      prisma,
      firebase,
      mail,
      getChallenge: () => challenge,
      getDeliveredCode: () => deliveredCode,
    };
  }

  it('sends a six digit OTP and stores only its hash', async () => {
    const fixture = setup();
    const result = await fixture.service.request(user);

    expect(result).toMatchObject({ sent: true, retryAfterSeconds: 60 });
    expect(fixture.getDeliveredCode()).toMatch(/^\d{6}$/);
    expect(fixture.getChallenge()?.codeHash).toMatch(/^[a-f0-9]{64}$/);
    expect(fixture.getChallenge()?.codeHash).not.toBe(
      fixture.getDeliveredCode(),
    );
  });

  it('verifies the delivered OTP once and marks Firebase email verified', async () => {
    const fixture = setup();
    await fixture.service.request(user);
    await expect(
      fixture.service.verify(user, fixture.getDeliveredCode()),
    ).resolves.toEqual({ verified: true });

    expect(fixture.firebase.markEmailVerified).toHaveBeenCalledWith(
      user.firebaseUid,
    );
    expect(fixture.getChallenge()?.consumedAt).toBeInstanceOf(Date);
  });

  it('rejects a wrong OTP and records the failed attempt', async () => {
    const fixture = setup();
    await fixture.service.request(user);

    await expect(fixture.service.verify(user, '999999')).rejects.toThrow(
      BadRequestException,
    );
    expect(fixture.getChallenge()?.attempts).toBe(1);
  });
});
