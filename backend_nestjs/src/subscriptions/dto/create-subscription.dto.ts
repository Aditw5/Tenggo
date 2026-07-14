import { Transform } from 'class-transformer';
import {
  ArrayMaxSize,
  IsArray,
  IsDateString,
  IsEnum,
  IsInt,
  IsNumber,
  IsOptional,
  IsString,
  Max,
  Min,
} from 'class-validator';
import { RecordStatus } from '@prisma/client';

export class CreateSubscriptionDto {
  @IsString()
  serviceName!: string;

  @Transform(({ value }) => Number(value))
  @IsNumber()
  @Min(0)
  monthlyCost!: number;

  @IsDateString()
  nextBillingAt!: string;

  @IsOptional()
  @IsString()
  category?: string;

  @IsOptional()
  @IsEnum(RecordStatus)
  status?: RecordStatus;

  @IsOptional()
  @IsArray()
  @ArrayMaxSize(5)
  @IsInt({ each: true })
  @Min(1, { each: true })
  @Max(90, { each: true })
  reminderDays?: number[];
}
