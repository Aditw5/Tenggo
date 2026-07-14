import { Body, Controller, Get, Post, UseGuards } from '@nestjs/common';
import { User } from '@prisma/client';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { FirebaseAuthGuard } from '../common/guards/firebase-auth.guard';
import { VerifyPurchaseDto } from './dto/verify-purchase.dto';
import { PurchasesService } from './purchases.service';

@UseGuards(FirebaseAuthGuard)
@Controller('purchases')
export class PurchasesController {
  constructor(private readonly purchasesService: PurchasesService) {}

  @Post('verify')
  verify(@CurrentUser() user: User, @Body() dto: VerifyPurchaseDto) {
    return this.purchasesService.verify(user, dto);
  }

  @Get('status')
  status(@CurrentUser() user: User) {
    return this.purchasesService.status(user);
  }
}
