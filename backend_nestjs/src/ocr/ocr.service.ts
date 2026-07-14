import {
  BadRequestException,
  Injectable,
  Logger,
  ServiceUnavailableException,
} from '@nestjs/common';
import { ImageAnnotatorClient } from '@google-cloud/vision';

@Injectable()
export class OcrService {
  private readonly logger = new Logger(OcrService.name);
  private readonly client = new ImageAnnotatorClient();

  async extract(file?: Express.Multer.File) {
    if (!file) {
      throw new BadRequestException('Image file is required');
    }
    if (!['image/jpeg', 'image/png', 'image/webp'].includes(file.mimetype)) {
      throw new BadRequestException(
        'Only JPEG, PNG, or WebP images are allowed',
      );
    }
    if (file.size > 10 * 1024 * 1024) {
      throw new BadRequestException('Image size must not exceed 10 MB');
    }

    try {
      const [result] = await this.client.documentTextDetection({
        image: { content: file.buffer },
      });
      const extractedText = result.fullTextAnnotation?.text?.trim();
      if (!extractedText) {
        throw new BadRequestException(
          'No text was detected. Use a sharper, well-lit image.',
        );
      }

      return {
        provider: 'google-cloud-vision',
        fileName: file.originalname,
        mimeType: file.mimetype,
        extractedText,
        parsed: this.parse(extractedText),
      };
    } catch (error) {
      if (error instanceof BadRequestException) {
        throw error;
      }
      const message = error instanceof Error ? error.message : String(error);
      this.logger.error(`Cloud Vision OCR failed: ${message}`);
      throw new ServiceUnavailableException(
        'Server OCR is unavailable. Enable the Cloud Vision API and verify Google application credentials.',
      );
    }
  }

  private parse(text: string) {
    const normalized = text.toUpperCase();
    const documentType = this.parseDocumentType(normalized);
    const dates = this.parseDates(normalized);
    const expiresAt = normalized.includes('SEUMUR HIDUP')
      ? null
      : (dates.at(-1)?.toISOString().slice(0, 10) ?? null);
    const issuedAt =
      dates.length > 1 ? dates.at(-2)?.toISOString().slice(0, 10) : null;

    return {
      documentType,
      documentNumber: this.parseDocumentNumber(normalized, documentType),
      ownerName: this.parseOwnerName(text),
      issuedAt,
      expiresAt,
    };
  }

  private parseDocumentType(text: string) {
    if (/\bSTNK\b|SURAT TANDA NOMOR KENDARAAN/.test(text)) return 'STNK';
    if (/\bSIM\b|SURAT IZIN MENGEMUDI|DRIVING LICEN[CS]E/.test(text)) {
      return 'SIM';
    }
    if (/\bPASPOR\b|\bPASSPORT\b/.test(text)) return 'PASSPORT';
    if (/KARTU TANDA PENDUDUK|\bNIK\b|PROVINSI/.test(text)) return 'KTP';
    if (/VALID THRU|DEBIT|CREDIT CARD/.test(text)) return 'ATM';
    return null;
  }

  private parseDocumentNumber(text: string, type: string | null) {
    if (type === 'KTP') return text.match(/\b\d{16}\b/)?.[0] ?? null;
    if (type === 'PASSPORT') {
      return text.match(/\b[A-Z][0-9]{7,8}\b/)?.[0] ?? null;
    }
    if (type === 'SIM') {
      return (
        text.match(
          /(?:NO\.?\s*SIM|NOMOR\s*SIM|NO\.?)\s*[:.-]?\s*([0-9]{8,16})/,
        )?.[1] ?? null
      );
    }
    return text.match(/\b[0-9]{8,18}\b/)?.[0] ?? null;
  }

  private parseOwnerName(text: string) {
    const lines = text
      .split(/[\r\n]+/)
      .map((line) => line.trim())
      .filter(Boolean);
    for (let index = 0; index < lines.length; index += 1) {
      const match = lines[index].match(/^(?:NAMA|NAME)(?:\s*[:.-]\s*(.*))?$/i);
      if (!match) continue;
      const candidate = (match[1] || lines[index + 1] || '').trim();
      if (candidate.length >= 3 && !/\d{4,}/.test(candidate)) {
        return candidate;
      }
    }
    return null;
  }

  private parseDates(text: string) {
    const values = new Map<number, Date>();
    const add = (year: number, month: number, day: number) => {
      const date = new Date(Date.UTC(year, month - 1, day));
      if (
        date.getUTCFullYear() === year &&
        date.getUTCMonth() === month - 1 &&
        date.getUTCDate() === day
      ) {
        values.set(date.getTime(), date);
      }
    };

    for (const match of text.matchAll(
      /\b((?:19|20)\d{2})\s*[-/.]\s*(\d{1,2})\s*[-/.]\s*(\d{1,2})\b/g,
    )) {
      add(Number(match[1]), Number(match[2]), Number(match[3]));
    }
    for (const match of text.matchAll(
      /\b(\d{1,2})\s*[-/.]\s*(\d{1,2})\s*[-/.]\s*((?:19|20)\d{2})\b/g,
    )) {
      add(Number(match[3]), Number(match[2]), Number(match[1]));
    }

    return [...values.values()].sort((a, b) => a.getTime() - b.getTime());
  }
}
