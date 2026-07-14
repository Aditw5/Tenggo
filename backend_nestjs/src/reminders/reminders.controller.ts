import {
  Controller,
  Get,
  Param,
  Patch,
  Query,
  UseGuards,
} from '@nestjs/common';
import { User } from '@prisma/client';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { FirebaseAuthGuard } from '../common/guards/firebase-auth.guard';
import { RemindersService } from './reminders.service';

@UseGuards(FirebaseAuthGuard)
@Controller('reminders')
export class RemindersController {
  constructor(private readonly remindersService: RemindersService) {}

  @Get('upcoming')
  upcoming(@CurrentUser() user: User, @Query('days') days?: string) {
    return this.remindersService.upcoming(user.id, days ? Number(days) : 30);
  }

  @Patch(':id/done')
  markDone(@CurrentUser() user: User, @Param('id') id: string) {
    return this.remindersService.markDone(user.id, id);
  }
}
