import { IsOptional, IsString, MaxLength, MinLength } from 'class-validator';

export class TestNotificationDto {
  @IsOptional()
  @IsString()
  @MinLength(2)
  @MaxLength(80)
  title?: string;

  @IsOptional()
  @IsString()
  @MinLength(2)
  @MaxLength(240)
  body?: string;
}
