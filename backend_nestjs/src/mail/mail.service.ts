import { Injectable, ServiceUnavailableException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import nodemailer, { Transporter } from 'nodemailer';

@Injectable()
export class MailService {
  private transporter?: Transporter;

  constructor(private readonly config: ConfigService) {}

  async sendEmailOtp(email: string, code: string): Promise<void> {
    const fromAddress = this.required('MAIL_FROM_ADDRESS');
    await this.getTransporter().sendMail({
      from: `"Tenggo" <${fromAddress}>`,
      to: email,
      subject: `${code} adalah kode verifikasi Tenggo`,
      text: [
        'Verifikasi akun Tenggo',
        '',
        `Kode OTP kamu: ${code}`,
        '',
        'Kode ini berlaku selama 10 menit dan hanya dapat digunakan satu kali.',
        'Jangan berikan kode ini kepada siapa pun.',
      ].join('\n'),
      html: `
        <div style="background:#f4f6fb;padding:32px 16px;font-family:Arial,sans-serif;color:#111827">
          <div style="max-width:520px;margin:auto;background:#ffffff;border:1px solid #e5e7eb;border-radius:12px;padding:32px">
            <div style="font-size:24px;font-weight:800;color:#315cff">Tenggo</div>
            <h1 style="font-size:22px;margin:28px 0 8px">Verifikasi akun kamu</h1>
            <p style="color:#4b5563;line-height:1.6">Masukkan kode berikut di aplikasi Tenggo:</p>
            <div style="margin:24px 0;padding:18px;background:#eef2ff;border-radius:8px;text-align:center;font-size:34px;font-weight:800;letter-spacing:10px;color:#2449db">${code}</div>
            <p style="color:#4b5563;line-height:1.6">Kode berlaku 10 menit dan hanya dapat dipakai satu kali.</p>
            <p style="margin-top:26px;color:#9ca3af;font-size:13px">Abaikan email ini jika kamu tidak mendaftar Tenggo.</p>
          </div>
        </div>`,
    });
  }

  async verifyConnection(): Promise<void> {
    await this.getTransporter().verify();
  }

  private getTransporter(): Transporter {
    if (this.transporter) return this.transporter;

    const port = Number(this.config.get<string>('MAIL_PORT') ?? '587');
    const encryption = this.config.get<string>('MAIL_ENCRYPTION') ?? 'tls';
    this.transporter = nodemailer.createTransport({
      pool: true,
      maxConnections: 3,
      host: this.required('MAIL_HOST'),
      port,
      secure: port === 465,
      requireTLS: encryption.toLowerCase() === 'tls' && port !== 465,
      auth: {
        user: this.required('MAIL_USERNAME'),
        pass: this.required('MAIL_PASSWORD'),
      },
      connectionTimeout: 15_000,
      greetingTimeout: 15_000,
      socketTimeout: 30_000,
      disableFileAccess: true,
      disableUrlAccess: true,
    });
    return this.transporter;
  }

  private required(key: string): string {
    const value = this.config.get<string>(key)?.trim();
    if (!value) {
      throw new ServiceUnavailableException(
        'Layanan email OTP belum dikonfigurasi.',
      );
    }
    return value;
  }
}
