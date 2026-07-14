import { BadRequestException, Injectable } from '@nestjs/common';
import { DeviceToken, NotificationStatus, Reminder, User } from '@prisma/client';
import { FirebaseAdminService } from '../firebase/firebase-admin.service';
import { PrismaService } from '../prisma/prisma.service';
import { RegisterTokenDto } from './dto/register-token.dto';
import { TestNotificationDto } from './dto/test-notification.dto';

type ReminderWithUser = Reminder & { user: User };

@Injectable()
export class NotificationsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly firebase: FirebaseAdminService,
  ) {}

  async registerToken(userId: string, dto: RegisterTokenDto) {
    await this.prisma.$transaction([
      this.prisma.deviceToken.upsert({
        where: { token: dto.token },
        create: {
          userId,
          token: dto.token,
          platform: dto.platform,
          deviceName: dto.deviceName,
        },
        update: {
          userId,
          platform: dto.platform,
          deviceName: dto.deviceName,
          lastSeenAt: new Date(),
        },
      }),
      this.prisma.user.update({
        where: { id: userId },
        data: { fcmToken: dto.token },
      }),
    ]);

    const devices = await this.prisma.deviceToken.count({ where: { userId } });
    return { registered: true, devices };
  }

  async sendTestNotification(userId: string, dto: TestNotificationDto) {
    const user = await this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
      include: { deviceTokens: true },
    });

    const title = dto.title?.trim() || 'Pengingat Tenggo aktif';
    const body =
      dto.body?.trim() ||
      'Notifikasi berhasil terhubung. Tenggo siap mengingatkan dokumen dan tagihanmu.';
    const targets = this.targetsFor(user, user.deviceTokens);
    if (targets.length === 0) {
      throw new BadRequestException(
        'Belum ada perangkat terdaftar. Aktifkan izin notifikasi terlebih dahulu.',
      );
    }

    const result = await this.deliver(targets, { title, body }, async (target, status, error) => {
      await this.prisma.notificationLog.create({
        data: { userId, title, body, token: target.token, status, error },
      });
    });

    return {
      success: result.sent > 0,
      message: result.sent > 0
        ? `Pengingat tes dikirim ke ${result.sent} perangkat.`
        : 'Pengingat tes gagal dikirim.',
      ...result,
    };
  }

  logs(userId: string) {
    return this.prisma.notificationLog.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
      take: 50,
    });
  }

  async devices(userId: string) {
    const devices = await this.prisma.deviceToken.count({ where: { userId } });
    return { registered: devices > 0, devices };
  }

  async sendReminderNotification(reminder: ReminderWithUser) {
    const deviceTokens = await this.prisma.deviceToken.findMany({
      where: { userId: reminder.userId },
    });
    const targets = this.targetsFor(reminder.user, deviceTokens);
    if (targets.length === 0) {
      await this.createLog(
        reminder,
        NotificationStatus.SKIPPED,
        'Tidak ada perangkat yang terdaftar',
      );
      return { sent: 0, failed: 0 };
    }

    const result = await this.deliver(
      targets,
      { title: reminder.title, body: reminder.body },
      (target, status, error) =>
        this.createLog(reminder, status, error, target.token),
    );

    if (result.sent > 0) {
      await this.prisma.reminder.update({
        where: { id: reminder.id },
        data: { sentAt: new Date() },
      });
    }
    return result;
  }

  private targetsFor(user: User, devices: DeviceToken[]) {
    if (devices.length > 0) return devices.map((device) => ({ token: device.token }));
    return user.fcmToken ? [{ token: user.fcmToken }] : [];
  }

  private async deliver(
    targets: Array<{ token: string }>,
    notification: { title: string; body: string },
    log: (
      target: { token: string },
      status: NotificationStatus,
      error?: string,
    ) => Promise<unknown>,
  ) {
    let sent = 0;
    let failed = 0;
    for (const target of targets) {
      try {
        await this.firebase.sendToToken(target.token, notification, {
          type: 'reminder',
        });
        sent += 1;
        await log(target, NotificationStatus.SENT);
      } catch (error) {
        failed += 1;
        const message = (error as Error).message;
        await log(target, NotificationStatus.FAILED, message);
        if (this.isInvalidToken(error)) {
          await this.prisma.deviceToken.deleteMany({
            where: { token: target.token },
          });
        }
      }
    }
    return { sent, failed, devices: targets.length };
  }

  private isInvalidToken(error: unknown) {
    const code = (error as { code?: string })?.code ?? '';
    return [
      'messaging/registration-token-not-registered',
      'messaging/invalid-registration-token',
    ].includes(code);
  }

  private createLog(
    reminder: ReminderWithUser,
    status: NotificationStatus,
    error?: string,
    token?: string,
  ) {
    return this.prisma.notificationLog.create({
      data: {
        userId: reminder.userId,
        reminderId: reminder.id,
        title: reminder.title,
        body: reminder.body,
        token: token ?? reminder.user.fcmToken,
        status,
        error,
      },
    });
  }
}
