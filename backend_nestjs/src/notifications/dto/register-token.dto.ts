import { IsIn, IsOptional, IsString, MaxLength, MinLength } from 'class-validator';

export class RegisterTokenDto {
  @IsString()
  @MinLength(10)
  token!: string;

  @IsString()
  @IsIn(['android', 'ios', 'web', 'unknown'])
  platform!: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  deviceName?: string;
}
