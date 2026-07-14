import { Module } from '@nestjs/common';
import { MailService } from '../mail/mail.service';
import { AuthController } from './auth.controller';
import { AuthService } from './auth.service';
import { EmailOtpService } from './email-otp.service';

@Module({
  controllers: [AuthController],
  providers: [AuthService, EmailOtpService, MailService],
})
export class AuthModule {}
