import { Body, Controller, Get, Post, UseGuards } from '@nestjs/common';
import { User } from '@prisma/client';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { FirebaseAuthGuard } from '../common/guards/firebase-auth.guard';
import { RegisterTokenDto } from './dto/register-token.dto';
import { TestNotificationDto } from './dto/test-notification.dto';
import { NotificationsService } from './notifications.service';

@UseGuards(FirebaseAuthGuard)
@Controller('notifications')
export class NotificationsController {
  constructor(private readonly notificationsService: NotificationsService) {}

  @Post('register-token')
  registerToken(@CurrentUser() user: User, @Body() dto: RegisterTokenDto) {
    return this.notificationsService.registerToken(user.id, dto);
  }

  @Post('test')
  testNotification(
    @CurrentUser() user: User,
    @Body() dto: TestNotificationDto,
  ) {
    return this.notificationsService.sendTestNotification(user.id, dto);
  }

  @Get('logs')
  logs(@CurrentUser() user: User) {
    return this.notificationsService.logs(user.id);
  }

  @Get('devices')
  devices(@CurrentUser() user: User) {
    return this.notificationsService.devices(user.id);
  }
}
