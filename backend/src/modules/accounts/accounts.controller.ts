import { Controller, Get, Post, Put, Delete, Param, Body, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { AccountsService } from './accounts.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';

@ApiTags('accounts')
@ApiBearerAuth('access-token')
@UseGuards(JwtAuthGuard)
@Controller('user/:userId')
export class AccountsController {
  constructor(private svc: AccountsService) {}

  @Get('accounts')
  getAccounts(@Param('userId') userId: string) {
    return this.svc.getAccounts(userId);
  }

  @Post('accounts')
  createAccount(@Param('userId') userId: string, @Body() body: any) {
    return this.svc.createAccount(userId, body);
  }

  @Put('accounts/:id')
  updateAccount(@Param('userId') userId: string, @Param('id') id: string, @Body() body: any) {
    return this.svc.updateAccount(userId, id, body);
  }

  @Delete('accounts/:id')
  deleteAccount(@Param('userId') userId: string, @Param('id') id: string) {
    return this.svc.deleteAccount(userId, id);
  }

  @Get('networth')
  getNetWorth(@Param('userId') userId: string) {
    return this.svc.getNetWorth(userId);
  }
}
