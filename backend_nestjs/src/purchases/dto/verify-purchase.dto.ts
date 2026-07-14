import { IsIn, IsNotEmpty, IsOptional, IsString } from 'class-validator';

export class VerifyPurchaseDto {
  @IsString()
  @IsIn(['android', 'ios'])
  platform!: string;

  @IsString()
  @IsNotEmpty()
  productId!: string;

  @IsString()
  @IsNotEmpty()
  purchaseToken!: string;

  @IsString()
  @IsOptional()
  purchaseId?: string;

  @IsString()
  @IsOptional()
  transactionDate?: string;

  @IsString()
  @IsOptional()
  verificationSource?: string;
}
