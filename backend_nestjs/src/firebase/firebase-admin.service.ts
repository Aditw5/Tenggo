import { Injectable, Logger, UnauthorizedException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as admin from 'firebase-admin';
import { DecodedIdToken } from 'firebase-admin/auth';

export interface VerifiedFirebaseUser {
  uid: string;
  email?: string;
  name?: string;
  picture?: string;
  emailVerified: boolean;
  signInProvider?: string;
}

function optionalString(value: unknown): string | undefined {
  return typeof value === 'string' ? value : undefined;
}

@Injectable()
export class FirebaseAdminService {
  private readonly logger = new Logger(FirebaseAdminService.name);
  private readonly app?: admin.app.App;

  constructor(private readonly config: ConfigService) {
    this.app = this.createApp();
  }

  get isConfigured() {
    return Boolean(this.app);
  }

  async verifyIdToken(idToken: string): Promise<VerifiedFirebaseUser> {
    const devUser = this.getDevUser(idToken);
    if (devUser) {
      return devUser;
    }

    if (this.app) {
      try {
        const decoded: DecodedIdToken = await admin
          .auth(this.app)
          .verifyIdToken(idToken);
        return {
          uid: decoded.uid,
          email: optionalString(decoded.email),
          name: optionalString(decoded.name),
          picture: optionalString(decoded.picture),
          emailVerified: decoded.email_verified === true,
          signInProvider: optionalString(decoded.firebase?.sign_in_provider),
        };
      } catch {
        throw new UnauthorizedException('Invalid Firebase ID token');
      }
    }

    throw new UnauthorizedException(
      'Firebase Admin is not configured. Use a real Firebase service account or a dev:<uid> token locally.',
    );
  }

  async isEmailVerified(uid: string): Promise<boolean> {
    if (uid === 'local-user') return true;
    if (!this.app) return false;
    const user = await admin.auth(this.app).getUser(uid);
    return user.emailVerified;
  }

  async markEmailVerified(uid: string): Promise<void> {
    if (!this.app) {
      throw new UnauthorizedException('Firebase Admin is not configured');
    }
    await admin.auth(this.app).updateUser(uid, { emailVerified: true });
  }

  async sendToToken(
    token: string,
    notification: { title: string; body: string },
    data: Record<string, string> = {},
  ): Promise<string> {
    if (!this.app) {
      this.logger.log(`Mock FCM notification: ${notification.title}`);
      return `mock-fcm-${Date.now()}`;
    }

    return admin.messaging(this.app).send({
      token,
      notification,
      data,
    });
  }

  private createApp(): admin.app.App | undefined {
    if (admin.apps.length > 0) {
      return admin.app();
    }

    const projectId = this.config.get<string>('FIREBASE_PROJECT_ID');
    const clientEmail = this.config.get<string>('FIREBASE_CLIENT_EMAIL');
    const privateKey = this.config
      .get<string>('FIREBASE_PRIVATE_KEY')
      ?.replace(/\\n/g, '\n');
    const applicationCredentials = this.config.get<string>(
      'GOOGLE_APPLICATION_CREDENTIALS',
    );

    try {
      if (projectId && clientEmail && privateKey) {
        return admin.initializeApp({
          credential: admin.credential.cert({
            projectId,
            clientEmail,
            privateKey,
          }),
        });
      }

      if (projectId || applicationCredentials) {
        return admin.initializeApp({
          credential: admin.credential.applicationDefault(),
          projectId,
        });
      }
    } catch (error) {
      this.logger.warn(`Firebase Admin disabled: ${(error as Error).message}`);
    }

    this.logger.warn(
      'Firebase Admin is not configured; dev tokens are enabled.',
    );
    return undefined;
  }

  private getDevUser(idToken: string): VerifiedFirebaseUser | undefined {
    if (!idToken.startsWith('dev:')) {
      return undefined;
    }

    const nodeEnv = this.config.get<string>('NODE_ENV');
    if (nodeEnv === 'production') {
      throw new UnauthorizedException('Dev tokens are disabled in production');
    }

    const uid = idToken.replace('dev:', '').trim() || 'local-user';
    return {
      uid,
      email: `${uid}@dev.local`,
      name: 'Local Dev User',
      emailVerified: true,
      signInProvider: 'custom',
    };
  }
}
