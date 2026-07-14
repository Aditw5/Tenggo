import {
  BadRequestException,
  Injectable,
  ServiceUnavailableException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { PremiumType, Prisma, SubscriptionPlan, User } from '@prisma/client';
import { google } from 'googleapis';
import { PrismaService } from '../prisma/prisma.service';
import { VerifyPurchaseDto } from './dto/verify-purchase.dto';

type AndroidSubscriptionResponse = {
  startTimeMillis?: string | null;
  expiryTimeMillis?: string | null;
  autoRenewing?: boolean | null;
  paymentState?: number | null;
  cancelReason?: number | null;
  orderId?: string | null;
};

@Injectable()
export class PurchasesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly config: ConfigService,
  ) {}

  async verify(user: User, dto: VerifyPurchaseDto) {
    const premiumType = this.resolvePremiumType(dto.productId);

    if (!dto.purchaseToken.trim()) {
      throw new BadRequestException('purchaseToken is required');
    }

    if (dto.platform === 'android') {
      return this.verifyAndroidPurchase(user, dto, premiumType);
    }

    throw new ServiceUnavailableException(
      'iOS purchase verification is not configured yet.',
    );
  }

  async status(user: User) {
    const latest = await this.prisma.purchaseHistory.findFirst({
      where: { userId: user.id },
      orderBy: { updatedAt: 'desc' },
    });

    const currentUser = await this.prisma.user.findUniqueOrThrow({
      where: { id: user.id },
    });

    return {
      subscriptionPlan: currentUser.subscriptionPlan,
      premiumType: currentUser.premiumType,
      premiumExpiredAt: currentUser.premiumExpiredAt,
      latestPurchase: latest,
    };
  }

  private async verifyAndroidPurchase(
    user: User,
    dto: VerifyPurchaseDto,
    premiumType: PremiumType,
  ) {
    if (
      this.config.get<string>('GOOGLE_PLAY_ALLOW_LOCAL_PURCHASES') === 'true' &&
      dto.purchaseToken.startsWith('local:')
    ) {
      return this.activateLocalPurchase(user, dto, premiumType);
    }

    const packageName = this.config.get<string>('GOOGLE_PLAY_PACKAGE_NAME');
    if (!packageName) {
      throw new ServiceUnavailableException(
        'GOOGLE_PLAY_PACKAGE_NAME is required before purchase verification.',
      );
    }

    const androidpublisher = google.androidpublisher({
      version: 'v3',
      auth: new google.auth.GoogleAuth({
        scopes: ['https://www.googleapis.com/auth/androidpublisher'],
      }),
    });

    const response = await androidpublisher.purchases.subscriptions.get({
      packageName,
      subscriptionId: dto.productId,
      token: dto.purchaseToken,
    });
    const subscription = response.data as AndroidSubscriptionResponse;
    const startsAt = this.dateFromMillis(subscription.startTimeMillis);
    const expiresAt = this.dateFromMillis(subscription.expiryTimeMillis);

    if (!expiresAt) {
      throw new BadRequestException(
        'Google Play did not return an expiry date.',
      );
    }

    return this.recordPurchase({
      user,
      dto,
      premiumType,
      startsAt,
      expiresAt,
      status: this.statusFromAndroid(subscription, expiresAt),
      rawPayload: this.toJsonValue(subscription),
    });
  }

  private async activateLocalPurchase(
    user: User,
    dto: VerifyPurchaseDto,
    premiumType: PremiumType,
  ) {
    const now = new Date();
    const days = premiumType === PremiumType.YEARLY ? 366 : 31;
    const expiresAt = new Date(now.getTime() + days * 24 * 60 * 60 * 1000);

    return this.recordPurchase({
      user,
      dto,
      premiumType,
      startsAt: now,
      expiresAt,
      status: 'ACTIVE_LOCAL',
      rawPayload: { local: true },
    });
  }

  private async recordPurchase(input: {
    user: User;
    dto: VerifyPurchaseDto;
    premiumType: PremiumType;
    startsAt?: Date;
    expiresAt?: Date;
    status: string;
    rawPayload: Prisma.InputJsonValue;
  }) {
    const { user, dto, premiumType, startsAt, expiresAt, status, rawPayload } =
      input;
    const active = expiresAt != null && expiresAt > new Date();

    await this.prisma.purchaseHistory.upsert({
      where: {
        platform_purchaseToken: {
          platform: dto.platform,
          purchaseToken: dto.purchaseToken,
        },
      },
      update: {
        userId: user.id,
        productId: dto.productId,
        purchaseId: dto.purchaseId,
        status,
        premiumType,
        startsAt,
        expiresAt,
        rawPayload,
      },
      create: {
        userId: user.id,
        platform: dto.platform,
        productId: dto.productId,
        purchaseToken: dto.purchaseToken,
        purchaseId: dto.purchaseId,
        status,
        premiumType,
        startsAt,
        expiresAt,
        rawPayload,
      },
    });

    return this.prisma.user.update({
      where: { id: user.id },
      data: {
        subscriptionPlan: active
          ? SubscriptionPlan.PREMIUM
          : SubscriptionPlan.FREE,
        premiumType: active ? premiumType : null,
        premiumExpiredAt: active ? expiresAt : null,
      },
    });
  }

  private resolvePremiumType(productId: string): PremiumType {
    const monthlyProductId =
      this.config.get<string>('GOOGLE_PLAY_MONTHLY_PRODUCT_ID') ??
      'tenggo_premium_monthly';
    const yearlyProductId =
      this.config.get<string>('GOOGLE_PLAY_YEARLY_PRODUCT_ID') ??
      'tenggo_premium_yearly';

    if (productId === monthlyProductId) {
      return PremiumType.MONTHLY;
    }
    if (productId === yearlyProductId) {
      return PremiumType.YEARLY;
    }

    throw new BadRequestException('Unknown subscription product ID.');
  }

  private statusFromAndroid(
    subscription: AndroidSubscriptionResponse,
    expiresAt: Date,
  ) {
    if (expiresAt <= new Date()) {
      return 'EXPIRED';
    }
    if (subscription.cancelReason != null) {
      return 'CANCELED_ACTIVE_UNTIL_EXPIRY';
    }
    if (subscription.paymentState === 0) {
      return 'GRACE_OR_PAYMENT_PENDING';
    }
    return subscription.autoRenewing === false
      ? 'ACTIVE_AUTO_RENEW_OFF'
      : 'ACTIVE';
  }

  private dateFromMillis(value?: string | null) {
    if (!value) {
      return undefined;
    }
    const millis = Number(value);
    if (Number.isNaN(millis)) {
      return undefined;
    }
    return new Date(millis);
  }

  private toJsonValue(value: unknown): Prisma.InputJsonValue {
    return JSON.parse(JSON.stringify(value)) as Prisma.InputJsonValue;
  }
}
