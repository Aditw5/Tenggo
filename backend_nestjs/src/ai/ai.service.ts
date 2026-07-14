import { Injectable } from '@nestjs/common';
import { ChatRole } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class AiService {
  constructor(private readonly prisma: PrismaService) {}

  async chat(userId: string, message: string) {
    const userMessage = await this.prisma.aiChatMessage.create({
      data: {
        userId,
        role: ChatRole.USER,
        content: message,
      },
    });

    const reply = this.mockReply(message);

    const assistantMessage = await this.prisma.aiChatMessage.create({
      data: {
        userId,
        role: ChatRole.ASSISTANT,
        content: reply,
      },
    });

    return {
      provider: 'mock',
      reply,
      messages: [userMessage, assistantMessage],
    };
  }

  private mockReply(message: string) {
    const normalized = message.toLowerCase();

    if (normalized.includes('stnk') || normalized.includes('sim')) {
      return 'Baik, saya bisa bantu catat dokumen itu. Kirim tanggal jatuh tempo pastinya agar reminder bisa dibuat.';
    }

    if (normalized.includes('netflix') || normalized.includes('spotify')) {
      return 'Saya bisa bantu masukkan langganan digital itu ke tracker. Lengkapi biaya bulanan dan tanggal tagihan berikutnya.';
    }

    return 'Siap. Saya bisa bantu susun pengingat dokumen atau langganan. Ceritakan nama item, tanggal jatuh tempo, dan catatan pentingnya.';
  }
}
