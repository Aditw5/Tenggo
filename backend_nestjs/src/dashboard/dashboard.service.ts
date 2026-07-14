import { Injectable } from '@nestjs/common';
import { RecordStatus, ReminderStatus } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class DashboardService {
  constructor(private readonly prisma: PrismaService) {}

  async getSummary(userId: string) {
    const now = new Date();
    const in30Days = new Date(now.getTime() + 30 * 24 * 60 * 60 * 1000);

    const [
      totalDocuments,
      expiringDocuments,
      activeSubscriptions,
      subscriptions,
      nearestReminder,
    ] = await Promise.all([
      this.prisma.document.count({
        where: { userId, status: RecordStatus.ACTIVE },
      }),
      this.prisma.document.count({
        where: {
          userId,
          status: RecordStatus.ACTIVE,
          expiresAt: { gte: now, lte: in30Days },
        },
      }),
      this.prisma.subscription.count({
        where: { userId, status: RecordStatus.ACTIVE },
      }),
      this.prisma.subscription.findMany({
        where: { userId, status: RecordStatus.ACTIVE },
        select: { monthlyCost: true },
      }),
      this.prisma.reminder.findFirst({
        where: {
          userId,
          status: ReminderStatus.PENDING,
          dueAt: { gte: now },
        },
        orderBy: { remindAt: 'asc' },
      }),
    ]);

    const totalMonthlyCost = subscriptions.reduce(
      (total, item) => total + Number(item.monthlyCost),
      0,
    );

    return {
      totalDocuments,
      expiringDocuments,
      activeSubscriptions,
      totalMonthlyCost,
      nearestReminder,
    };
  }
}
