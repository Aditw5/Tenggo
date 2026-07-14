import {
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { ReminderStatus, SubscriptionPlan, RecordStatus } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { CreateDocumentDto } from './dto/create-document.dto';
import { UpdateDocumentDto } from './dto/update-document.dto';

type ReminderInput = {
  userId: string;
  title: string;
  body: string;
  remindAt: Date;
  dueAt: Date;
  daysBefore: number;
  documentId?: string;
  subscriptionId?: string;
  status: ReminderStatus;
  sentAt?: Date | null;
};

@Injectable()
export class DocumentsService {
  constructor(private readonly prisma: PrismaService) {}

  findAll(userId: string) {
    return this.prisma.document.findMany({
      where: { userId },
      orderBy: { expiresAt: 'asc' },
      include: { reminders: { orderBy: { remindAt: 'asc' } } },
    });
  }

  async findOne(userId: string, id: string) {
    const document = await this.prisma.document.findFirst({
      where: { id, userId },
      include: { reminders: { orderBy: { remindAt: 'asc' } } },
    });

    if (!document) {
      throw new NotFoundException('Document not found');
    }

    return document;
  }

  async create(userId: string, dto: CreateDocumentDto) {
    await this.ensureDocumentLimit(userId);

    const reminderDays = dto.reminderDays?.length ? dto.reminderDays : [7, 30];
    const expiresAt = new Date(dto.expiresAt);

    return this.prisma.document.create({
      data: {
        userId,
        name: dto.name,
        type: dto.type,
        documentNumber: dto.documentNumber,
        issuedAt: dto.issuedAt ? new Date(dto.issuedAt) : undefined,
        expiresAt,
        notes: dto.notes,
        imageUrl: dto.imageUrl,
        status: dto.status ?? RecordStatus.ACTIVE,
        reminders: {
          create:
            (dto.status ?? RecordStatus.ACTIVE) === RecordStatus.ACTIVE
              ? reminderDays.map((daysBefore) =>
                  this.createDocumentReminder(
                    userId,
                    dto.name,
                    expiresAt,
                    daysBefore,
                  ),
                )
              : [],
        },
      },
      include: { reminders: { orderBy: { remindAt: 'asc' } } },
    });
  }

  async update(userId: string, id: string, dto: UpdateDocumentDto) {
    const existing = await this.findOne(userId, id);

    const expiresAt = dto.expiresAt
      ? new Date(dto.expiresAt)
      : existing.expiresAt;
    const name = dto.name ?? existing.name;

    await this.prisma.document.update({
      where: { id },
      data: {
        name: dto.name,
        type: dto.type,
        documentNumber: dto.documentNumber,
        issuedAt: dto.issuedAt ? new Date(dto.issuedAt) : undefined,
        expiresAt: dto.expiresAt ? expiresAt : undefined,
        notes: dto.notes,
        imageUrl: dto.imageUrl,
        status: dto.status,
      },
    });

    if (dto.reminderDays) {
      await this.prisma.reminder.deleteMany({
        where: {
          documentId: id,
          status: ReminderStatus.PENDING,
        },
      });

      const status = dto.status ?? existing.status;
      if (dto.reminderDays.length > 0 && status === RecordStatus.ACTIVE) {
        await this.prisma.reminder.createMany({
          data: dto.reminderDays.map((daysBefore) => ({
            ...this.createDocumentReminder(userId, name, expiresAt, daysBefore),
            documentId: id,
          })),
        });
      }
    }

    return this.findOne(userId, id);
  }

  async remove(userId: string, id: string) {
    await this.findOne(userId, id);
    await this.prisma.document.delete({ where: { id } });
    return { deleted: true };
  }

  private async ensureDocumentLimit(userId: string) {
    const user = await this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
      select: { subscriptionPlan: true },
    });

    if (user.subscriptionPlan === SubscriptionPlan.PREMIUM) {
      return;
    }

    const activeDocuments = await this.prisma.document.count({
      where: { userId, status: RecordStatus.ACTIVE },
    });

    if (activeDocuments >= 5) {
      throw new ForbiddenException(
        'Free users can store up to 5 active documents. Upgrade to premium for unlimited documents.',
      );
    }
  }

  private createDocumentReminder(
    userId: string,
    name: string,
    expiresAt: Date,
    daysBefore: number,
  ): ReminderInput {
    const remindAt = new Date(
      expiresAt.getTime() - daysBefore * 24 * 60 * 60 * 1000,
    );
    const date = new Intl.DateTimeFormat('id-ID', {
      day: '2-digit',
      month: 'long',
      year: 'numeric',
      timeZone: 'UTC',
    }).format(expiresAt);

    return {
      userId,
      title: `Masa berlaku ${name} segera habis`,
      body: `Dokumen ${name} berakhir ${date}. Tersisa ${daysBefore} hari.`,
      remindAt,
      dueAt: expiresAt,
      daysBefore,
      documentId: undefined,
      subscriptionId: undefined,
      status: ReminderStatus.PENDING,
      sentAt: null,
    };
  }
}
