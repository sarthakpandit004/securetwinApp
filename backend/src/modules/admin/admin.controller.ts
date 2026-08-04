import { Controller, Get, Post, Body, Query, Param, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { AdminService } from './admin.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { Roles } from '../../common/guards/roles.guard';
import { UserRole } from '@prisma/client';

@ApiTags('admin')
@ApiBearerAuth('access-token')
@UseGuards(JwtAuthGuard)
@Roles(UserRole.ADMIN)
@Controller('admin')
export class AdminController {
  constructor(private admin: AdminService) {}

  @Get('stats')
  @ApiOperation({ summary: 'System-wide statistics' })
  getStats() { return this.admin.getSystemStats(); }

  @Get('users')
  @ApiOperation({ summary: 'List all users with pagination' })
  getUsers(@Query('page') page = 1, @Query('limit') limit = 20, @Query('search') search?: string) {
    return this.admin.getUsers(+page, +limit, search);
  }

  @Get('audit-logs')
  @ApiOperation({ summary: 'Get audit log trail' })
  getAuditLogs(@Query('page') page = 1, @Query('limit') limit = 50) {
    return this.admin.getAuditLogs(+page, +limit);
  }

  @Get('ai/metrics')
  @ApiOperation({ summary: 'AI usage metrics' })
  getAiMetrics() { return this.admin.getAiMetrics(); }

  @Get('feature-flags')
  @ApiOperation({ summary: 'Get all feature flags' })
  getFlags() { return this.admin.getFeatureFlags(); }

  @Post('feature-flags')
  @ApiOperation({ summary: 'Create or update a feature flag' })
  upsertFlag(@Body() body: { name: string; enabled: boolean; rolloutPct?: number; description?: string }) {
    return this.admin.upsertFeatureFlag(body.name, body.enabled, body.rolloutPct, body.description);
  }

  @Get('fraud/summary')
  @ApiOperation({ summary: 'Fraud detection summary' })
  getFraudSummary() { return this.admin.getFraudSummary(); }
}
