import { BadRequestException, Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { PremiumType, SubscriptionPlan, User } from '@prisma/client';
import { FirebaseAdminService } from '../firebase/firebase-admin.service';
import { PrismaService } from '../prisma/prisma.service';
import { SyncUserDto } from './dto/sync-user.dto';

@Injectable()
export class AuthService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly firebase: FirebaseAdminService,
    private readonly config: ConfigService,
  ) {}

  async syncUser(dto: SyncUserDto) {
    if (!dto.idToken) {
      throw new BadRequestException('A verified Firebase ID token is required');
    }

    const firebaseUser = await this.firebase.verifyIdToken(dto.idToken);

    const email = firebaseUser.email ?? `${firebaseUser.uid}@firebase.local`;
    const name = firebaseUser.name ?? dto.name ?? email.split('@')[0];
    const isDevAccount =
      this.config.get<string>('NODE_ENV') !== 'production' &&
      dto.idToken.startsWith('dev:');
    const devPremium = isDevAccount
      ? {
          subscriptionPlan: SubscriptionPlan.PREMIUM,
          premiumType: PremiumType.YEARLY,
          premiumExpiredAt: new Date('2099-12-31T23:59:59.999Z'),
        }
      : {};

    return this.prisma.user.upsert({
      where: { firebaseUid: firebaseUser.uid },
      update: {
        name,
        email,
        photoUrl: firebaseUser.picture ?? dto.photoUrl,
        ...devPremium,
      },
      create: {
        firebaseUid: firebaseUser.uid,
        name,
        email,
        photoUrl: firebaseUser.picture ?? dto.photoUrl,
        ...devPremium,
      },
    });
  }

  async deleteAccount(user: User) {
    await this.prisma.user.delete({ where: { id: user.id } });
    return { deleted: true };
  }
}
