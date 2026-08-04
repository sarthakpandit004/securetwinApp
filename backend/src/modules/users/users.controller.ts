import { Controller, Get, Post, Patch, Param, Body, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { UsersService } from './users.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';

@ApiTags('users')
@ApiBearerAuth('access-token')
@UseGuards(JwtAuthGuard)
@Controller('user')
export class UsersController {
  constructor(private users: UsersService) {}

  @Get(':userId/profile')
  @ApiOperation({ summary: 'Get user profile' })
  getProfile(@Param('userId') userId: string) {
    return this.users.findById(userId);
  }

  @Get(':userId/dashboard')
  @ApiOperation({ summary: 'Get dashboard data (mirrors original API)' })
  getDashboard(@Param('userId') userId: string) {
    return this.users.getDashboard(userId);
  }

  @Post(':userId/update')
  @ApiOperation({ summary: 'Update user profile' })
  updateProfile(@Param('userId') userId: string, @Body() body: any) {
    return this.users.updateProfile(userId, body);
  }

  @Get(':userId/aggregator')
  @ApiOperation({ summary: 'Get linked bank accounts (Account Aggregator)' })
  getAggregator(@Param('userId') userId: string) {
    return this.users.getAccountAggregator(userId);
  }
}
