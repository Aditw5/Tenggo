import {
  BadRequestException,
  HttpException,
  HttpStatus,
  Injectable,
  ServiceUnavailableException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { User } from '@prisma/client';
import { createHmac, randomInt, timingSafeEqual } from 'crypto';
import { FirebaseAdminService } from '../firebase/firebase-admin.service';
import { MailService } from '../mail/mail.service';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class EmailOtpService {
  private static readonly lifetimeMs = 10 * 60 * 1000;
  private static readonly resendDelayMs = 60 * 1000;
  private static readonly maxAttempts = 5;

  constructor(
    private readonly prisma: PrismaService,
    private readonly firebase: FirebaseAdminService,
    private readonly mail: MailService,
    private readonly config: ConfigService,
  ) {}

  async request(user: User) {
    if (await this.firebase.isEmailVerified(user.firebaseUid)) {
      return { sent: false, alreadyVerified: true };
    }

    const now = new Date();
    const latest = await this.prisma.emailOtpChallenge.findFirst({
      where: { userId: user.id, consumedAt: null },
      orderBy: { createdAt: 'desc' },
    });
    if (
      latest &&
      now.getTime() - latest.lastSentAt.getTime() <
        EmailOtpService.resendDelayMs
    ) {
      const waitSeconds = Math.ceil(
        (EmailOtpService.resendDelayMs -
          (now.getTime() - latest.lastSentAt.getTime())) /
          1000,
      );
      throw new HttpException(
        `Tunggu ${waitSeconds} detik sebelum mengirim OTP baru.`,
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }

    const code = randomInt(0, 1_000_000).toString().padStart(6, '0');
    const challenge = await this.prisma.$transaction(async (tx) => {
      await tx.emailOtpChallenge.updateMany({
        where: { userId: user.id, consumedAt: null },
        data: { consumedAt: now },
      });
      return tx.emailOtpChallenge.create({
        data: {
          userId: user.id,
          codeHash: this.hash(code),
          expiresAt: new Date(now.getTime() + EmailOtpService.lifetimeMs),
          lastSentAt: now,
        },
      });
    });

    try {
      await this.mail.sendEmailOtp(user.email, code);
    } catch {
      await this.prisma.emailOtpChallenge.delete({
        where: { id: challenge.id },
      });
      throw new ServiceUnavailableException(
        'Email OTP belum dapat dikirim. Coba beberapa saat lagi.',
      );
    }

    return {
      sent: true,
      expiresInSeconds: Math.floor(EmailOtpService.lifetimeMs / 1000),
      retryAfterSeconds: Math.floor(EmailOtpService.resendDelayMs / 1000),
    };
  }

  async verify(user: User, code: string) {
    const challenge = await this.prisma.emailOtpChallenge.findFirst({
      where: { userId: user.id, consumedAt: null },
      orderBy: { createdAt: 'desc' },
    });
    if (!challenge || challenge.expiresAt.getTime() <= Date.now()) {
      throw new BadRequestException('OTP sudah kedaluwarsa. Kirim kode baru.');
    }
    if (challenge.attempts >= EmailOtpService.maxAttempts) {
      throw new BadRequestException(
        'Batas percobaan OTP tercapai. Kirim kode baru.',
      );
    }

    const expected = Buffer.from(challenge.codeHash, 'hex');
    const received = Buffer.from(this.hash(code), 'hex');
    if (
      expected.length !== received.length ||
      !timingSafeEqual(expected, received)
    ) {
      const attempts = challenge.attempts + 1;
      await this.prisma.emailOtpChallenge.update({
        where: { id: challenge.id },
        data: { attempts },
      });
      const remaining = EmailOtpService.maxAttempts - attempts;
      throw new BadRequestException(
        remaining > 0
          ? `Kode OTP salah. Tersisa ${remaining} percobaan.`
          : 'Kode OTP salah. Kirim kode baru untuk mencoba lagi.',
      );
    }

    await this.firebase.markEmailVerified(user.firebaseUid);
    await this.prisma.emailOtpChallenge.updateMany({
      where: { userId: user.id, consumedAt: null },
      data: { consumedAt: new Date() },
    });
    return { verified: true };
  }

  private hash(code: string): string {
    const pepper = this.config.get<string>('OTP_PEPPER')?.trim();
    if (!pepper) {
      throw new ServiceUnavailableException('Layanan OTP belum dikonfigurasi.');
    }
    return createHmac('sha256', pepper).update(code).digest('hex');
  }
}
