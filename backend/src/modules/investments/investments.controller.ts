import { Controller, Get, Post, Put, Delete, Param, Body, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { InvestmentsService } from './investments.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';

@ApiTags('investments')
@ApiBearerAuth('access-token')
@UseGuards(JwtAuthGuard)
@Controller()
export class InvestmentsController {
  constructor(private svc: InvestmentsService) {}

  @Get('user/:userId/assets')
  @ApiOperation({ summary: 'Get investments/assets for user' })
  getInvestments(@Param('userId') userId: string) {
    return this.svc.getInvestments(userId);
  }

  @Post('user/:userId/assets')
  @ApiOperation({ summary: 'Add investment/asset' })
  createInvestment(@Param('userId') userId: string, @Body() body: any) {
    return this.svc.createInvestment(userId, body);
  }

  @Put('user/:userId/assets/:id')
  @ApiOperation({ summary: 'Update investment' })
  updateInvestment(@Param('userId') userId: string, @Param('id') id: string, @Body() body: any) {
    return this.svc.updateInvestment(userId, id, body);
  }

  @Delete('user/:userId/assets/:id')
  @ApiOperation({ summary: 'Delete investment' })
  deleteInvestment(@Param('userId') userId: string, @Param('id') id: string) {
    return this.svc.deleteInvestment(userId, id);
  }

  // Mirrors original /api/portfolio/1/history
  @Get('portfolio/:userId/history')
  @ApiOperation({ summary: 'Get portfolio history (mirrors original API)' })
  getPortfolioHistory(@Param('userId') userId: string) {
    return this.svc.getPortfolioHistory(userId);
  }

  @Get('portfolio/:userId/summary')
  @ApiOperation({ summary: 'Get portfolio summary' })
  getPortfolioSummaryById(@Param('userId') userId: string) {
    return this.svc.getPortfolioHistory(userId);
  }
}
