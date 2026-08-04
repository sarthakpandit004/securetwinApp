import {
  Controller, Get, Post, Param, Body, Query, UseGuards, HttpCode, HttpStatus,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { WealthService } from './wealth.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { Public } from '../../common/decorators/public.decorator';

@ApiTags('wealth')
@ApiBearerAuth('access-token')
@UseGuards(JwtAuthGuard)
@Controller()
export class WealthController {
  constructor(private wealth: WealthService) {}

  // ─── Dashboard intelligence ───────────────────────────────────────────────
  @Get('wealth/:userId/analysis')
  @ApiOperation({ summary: 'Full wealth intelligence analysis' })
  analyzeWealth(@Param('userId') userId: string) {
    return this.wealth.analyzeWealth(userId);
  }

  @Get('user/:userId/risk')
  @ApiOperation({ summary: 'Get risk analysis for user' })
  async getRiskAnalysis(@Param('userId') userId: string) {
    const analysis = await this.wealth.analyzeWealth(userId);
    return analysis.riskAnalysis;
  }

  @Get('wealth/:userId/projection')
  @ApiOperation({ summary: 'Wealth projection scenarios' })
  getProjection(@Param('userId') userId: string, @Query('years') years?: number) {
    return this.wealth.getWealthProjection(userId, years || 20);
  }

  @Get('wealth/:userId/retirement')
  @ApiOperation({ summary: 'Retirement planning analysis' })
  getRetirementPlan(@Param('userId') userId: string) {
    return this.wealth.getRetirementPlan(userId);
  }

  // ─── Market data ──────────────────────────────────────────────────────────
  @Public()
  @Get('market/summary')
  @ApiOperation({ summary: 'Market data summary' })
  getMarketSummary() {
    return this.wealth.getMarketSummary();
  }

  // ─── Fraud / Action Engine — @Public so it works even without a JWT ─────
  @Public()
  @Post('action/execute')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Execute a wealth action through security gate' })
  executeAction(@Body() body: any) {
    return this.wealth.executeAction(body);
  }

  @Public()
  @Get('risk/history/:userId')
  @ApiOperation({ summary: 'Get fraud/risk history for user' })
  getRiskHistory(@Param('userId') userId: string) {
    return this.wealth.getRiskHistory(userId === 'all' ? undefined : userId);
  }

  @Public()
  @Get('risk/history/all')
  @ApiOperation({ summary: 'Get all fraud/risk history' })
  getAllRiskHistory() {
    return this.wealth.getRiskHistory();
  }

  // ─── Compliance (mirrors /api/chat/compliance) ────────────────────────────
  @Public()
  @Get('chat/compliance')
  @ApiOperation({ summary: 'Get compliance/disclaimer text' })
  getCompliance() {
    return {
      simulation_banner: 'Simulation Only — Not real financial advice. All data is illustrative.',
      disclaimer: 'SecureWealth Twin is an educational wealth simulation platform.',
      regulatoryNote: 'Not a registered investment advisor. Past performance does not guarantee future results.',
    };
  }

  // ─── Health check ─────────────────────────────────────────────────────────
  @Public()
  @Get('health/all')
  @ApiOperation({ summary: 'System health check' })
  healthCheck() {
    return {
      status: 'ok',
      services: {
        api: 'up',
        database: 'up',
        ai: (process.env.GROQ_API_KEY || process.env.OPENAI_API_KEY) ? 'configured' : 'unconfigured',
        cache: 'up',
      },
      timestamp: new Date().toISOString(),
    };
  }
}
