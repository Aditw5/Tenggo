import { Injectable, Logger, NotFoundException } from '@nestjs/common';
import { Cron } from '@nestjs/schedule';
import { ReminderStatus } from '@prisma/client';
import { NotificationsService } from '../notifications/notifications.service';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class RemindersService {
  private readonly logger = new Logger(RemindersService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly notifications: NotificationsService,
  ) {}

  upcoming(userId: string, days = 30) {
    const safeDays = Number.isFinite(days) ? Math.min(Math.max(days, 1), 365) : 30;
    const now = new Date();
    const until = new Date(now.getTime() + safeDays * 24 * 60 * 60 * 1000);

    return this.prisma.reminder.findMany({
      where: {
        userId,
        status: ReminderStatus.PENDING,
        dueAt: { gte: now },
        remindAt: { lte: until },
      },
      orderBy: { remindAt: 'asc' },
      include: {
        document: true,
        subscription: true,
      },
    });
  }

  async markDone(userId: string, id: string) {
    const reminder = await this.prisma.reminder.findFirst({
      where: { id, userId },
    });

    if (!reminder) {
      throw new NotFoundException('Reminder not found');
    }

    return this.prisma.reminder.update({
      where: { id },
      data: {
        status: ReminderStatus.DONE,
        sentAt: reminder.sentAt ?? new Date(),
      },
    });
  }

  @Cron('0 */15 * * * *')
  async processDailyReminders() {
    const now = new Date();
    const dueReminders = await this.prisma.reminder.findMany({
      where: {
        status: ReminderStatus.PENDING,
        sentAt: null,
        remindAt: { lte: now },
        dueAt: { gte: now },
      },
      include: { user: true },
      take: 100,
      orderBy: { remindAt: 'asc' },
    });

    this.logger.log(`Processing ${dueReminders.length} due reminders`);

    for (const reminder of dueReminders) {
      await this.notifications.sendReminderNotification(reminder);
    }
  }
}
