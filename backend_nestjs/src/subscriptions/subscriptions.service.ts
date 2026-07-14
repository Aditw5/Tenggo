import {
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  RecordStatus,
  ReminderStatus,
  SubscriptionPlan,
} from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { CreateSubscriptionDto } from './dto/create-subscription.dto';
import { UpdateSubscriptionDto } from './dto/update-subscription.dto';

@Injectable()
export class SubscriptionsService {
  constructor(private readonly prisma: PrismaService) {}

  findAll(userId: string) {
    return this.prisma.subscription.findMany({
      where: { userId },
      orderBy: { nextBillingAt: 'asc' },
      include: { reminders: { orderBy: { remindAt: 'asc' } } },
    });
  }

  async create(userId: string, dto: CreateSubscriptionDto) {
    await this.ensureSubscriptionLimit(userId);

    const nextBillingAt = new Date(dto.nextBillingAt);
    const reminderDays = dto.reminderDays?.length ? dto.reminderDays : [3];
    return this.prisma.subscription.create({
      data: {
        userId,
        serviceName: dto.serviceName,
        monthlyCost: dto.monthlyCost,
        nextBillingAt,
        category: dto.category,
        status: dto.status ?? RecordStatus.ACTIVE,
        reminders: {
          create:
            (dto.status ?? RecordStatus.ACTIVE) === RecordStatus.ACTIVE
              ? reminderDays.map((daysBefore) =>
                  this.createSubscriptionReminder(
                    userId,
                    dto.serviceName,
                    dto.monthlyCost,
                    nextBillingAt,
                    daysBefore,
                  ),
                )
              : [],
        },
      },
      include: { reminders: { orderBy: { remindAt: 'asc' } } },
    });
  }

  async update(userId: string, id: string, dto: UpdateSubscriptionDto) {
    const existing = await this.findOne(userId, id);
    const serviceName = dto.serviceName ?? existing.serviceName;
    const monthlyCost = dto.monthlyCost ?? Number(existing.monthlyCost);
    const nextBillingAt = dto.nextBillingAt
      ? new Date(dto.nextBillingAt)
      : existing.nextBillingAt;
    const status = dto.status ?? existing.status;
    const reminderDays = dto.reminderDays?.length
      ? dto.reminderDays
      : existing.reminders.map((reminder) => reminder.daysBefore).length > 0
        ? existing.reminders.map((reminder) => reminder.daysBefore)
        : [3];

    await this.prisma.subscription.update({
      where: { id },
      data: {
        serviceName: dto.serviceName,
        monthlyCost: dto.monthlyCost,
        nextBillingAt: dto.nextBillingAt ? nextBillingAt : undefined,
        category: dto.category,
        status: dto.status,
      },
    });

    await this.prisma.reminder.deleteMany({
      where: { subscriptionId: id, status: ReminderStatus.PENDING },
    });
    if (status === RecordStatus.ACTIVE && reminderDays.length > 0) {
      await this.prisma.reminder.createMany({
        data: reminderDays.map((daysBefore) => ({
          ...this.createSubscriptionReminder(
            userId,
            serviceName,
            monthlyCost,
            nextBillingAt,
            daysBefore,
          ),
          subscriptionId: id,
        })),
      });
    }
    return this.findOne(userId, id);
  }

  async remove(userId: string, id: string) {
    await this.findOne(userId, id);
    await this.prisma.subscription.delete({ where: { id } });
    return { deleted: true };
  }

  private async findOne(userId: string, id: string) {
    const subscription = await this.prisma.subscription.findFirst({
      where: { id, userId },
      include: { reminders: { orderBy: { remindAt: 'asc' } } },
    });

    if (!subscription) {
      throw new NotFoundException('Subscription not found');
    }

    return subscription;
  }

  private createSubscriptionReminder(
    userId: string,
    serviceName: string,
    monthlyCost: number,
    nextBillingAt: Date,
    daysBefore: number,
  ) {
    const remindAt = new Date(
      nextBillingAt.getTime() - daysBefore * 24 * 60 * 60 * 1000,
    );
    const date = new Intl.DateTimeFormat('id-ID', {
      day: '2-digit',
      month: 'long',
      year: 'numeric',
      timeZone: 'UTC',
    }).format(nextBillingAt);
    const cost = new Intl.NumberFormat('id-ID').format(monthlyCost);
    return {
      userId,
      title: `Tagihan ${serviceName} segera jatuh tempo`,
      body: `Tagihan Rp ${cost} jatuh tempo ${date}. Tersisa ${daysBefore} hari.`,
      remindAt,
      dueAt: nextBillingAt,
      daysBefore,
      status: ReminderStatus.PENDING,
      sentAt: null,
    };
  }

  private async ensureSubscriptionLimit(userId: string) {
    const user = await this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
      select: { subscriptionPlan: true },
    });

    if (user.subscriptionPlan === SubscriptionPlan.PREMIUM) {
      return;
    }

    const activeSubscriptions = await this.prisma.subscription.count({
      where: { userId, status: RecordStatus.ACTIVE },
    });

    if (activeSubscriptions >= 3) {
      throw new ForbiddenException(
        'Free users can track up to 3 active subscriptions. Upgrade to premium for unlimited subscription trackers.',
      );
    }
  }
}
