import {
  CanActivate,
  ExecutionContext,
  Injectable,
  UnauthorizedException,
  ForbiddenException,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { Request } from 'express';
import { FirebaseAdminService } from '../../firebase/firebase-admin.service';
import { PrismaService } from '../../prisma/prisma.service';
import { ALLOW_UNVERIFIED_EMAIL_KEY } from '../decorators/allow-unverified-email.decorator';

@Injectable()
export class FirebaseAuthGuard implements CanActivate {
  constructor(
    private readonly firebase: FirebaseAdminService,
    private readonly prisma: PrismaService,
    private readonly reflector: Reflector,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context
      .switchToHttp()
      .getRequest<Request & { user?: unknown }>();
    const authorization = request.headers.authorization;

    if (!authorization?.startsWith('Bearer ')) {
      throw new UnauthorizedException('Missing Firebase bearer token');
    }

    const token = authorization.replace('Bearer ', '').trim();
    const decoded = await this.firebase.verifyIdToken(token);
    const allowUnverified = this.reflector.getAllAndOverride<boolean>(
      ALLOW_UNVERIFIED_EMAIL_KEY,
      [context.getHandler(), context.getClass()],
    );
    if (
      decoded.signInProvider === 'password' &&
      !decoded.emailVerified &&
      !allowUnverified
    ) {
      throw new ForbiddenException(
        'Verifikasi OTP email diperlukan sebelum menggunakan fitur ini.',
      );
    }
    const email = decoded.email ?? `${decoded.uid}@firebase.local`;
    const name = decoded.name ?? email.split('@')[0];

    const user = await this.prisma.user.upsert({
      where: { firebaseUid: decoded.uid },
      update: {
        email,
        name,
        photoUrl: decoded.picture,
      },
      create: {
        firebaseUid: decoded.uid,
        email,
        name,
        photoUrl: decoded.picture,
      },
    });

    request.user = user;
    return true;
  }
}
