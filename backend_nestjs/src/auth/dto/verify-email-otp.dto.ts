import { IsString, Matches } from 'class-validator';

export class VerifyEmailOtpDto {
  @IsString()
  @Matches(/^\d{6}$/, { message: 'OTP harus terdiri dari 6 angka' })
  code!: string;
}
