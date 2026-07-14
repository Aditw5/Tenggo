import { Body, Controller, Delete, Post, UseGuards } from '@nestjs/common';
import { User } from '@prisma/client';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { AllowUnverifiedEmail } from '../common/decorators/allow-unverified-email.decorator';
import { FirebaseAuthGuard } from '../common/guards/firebase-auth.guard';
import { SyncUserDto } from './dto/sync-user.dto';
import { AuthService } from './auth.service';
import { EmailOtpService } from './email-otp.service';
import { VerifyEmailOtpDto } from './dto/verify-email-otp.dto';

@Controller('auth')
export class AuthController {
  constructor(
    private readonly authService: AuthService,
    private readonly emailOtpService: EmailOtpService,
  ) {}

  @Post('sync-user')
  syncUser(@Body() dto: SyncUserDto) {
    return this.authService.syncUser(dto);
  }

  @Post('email-otp/request')
  @AllowUnverifiedEmail()
  @UseGuards(FirebaseAuthGuard)
  requestEmailOtp(@CurrentUser() user: User) {
    return this.emailOtpService.request(user);
  }

  @Post('email-otp/verify')
  @AllowUnverifiedEmail()
  @UseGuards(FirebaseAuthGuard)
  verifyEmailOtp(@CurrentUser() user: User, @Body() dto: VerifyEmailOtpDto) {
    return this.emailOtpService.verify(user, dto.code);
  }

  @UseGuards(FirebaseAuthGuard)
  @Delete('account')
  deleteAccount(@CurrentUser() user: User) {
    return this.authService.deleteAccount(user);
  }
}
