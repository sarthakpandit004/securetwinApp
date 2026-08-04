import {
  Controller, Post, Get, Body, Param, Query, Res, UseGuards, HttpCode, HttpStatus,
} from '@nestjs/common';
import { Response } from 'express';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { AiService } from './ai.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { Public } from '../../common/decorators/public.decorator';

@ApiTags('ai')
@ApiBearerAuth('access-token')
@UseGuards(JwtAuthGuard)
@Controller()
export class AiController {
  constructor(private ai: AiService) {}

  // ─── Chat (mirrors original /api/chat/message) — @Public for demo ────────
  @Public()
  @Post('chat/message')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Send a message to the AI financial assistant' })
  async chatMessage(@Body() body: any, @CurrentUser() user: any) {
    return this.ai.chat({
      userId: body.userId || user?.id || 'demo-user',
      message: body.message,
      history: body.history,
      language: body.language || user?.preferredLanguage || 'en',
      profile: body.profile || body.user_profile,
      sessionId: body.sessionId,
    });
  }

  // ─── Streaming Chat ───────────────────────────────────────────────────────
  @Post('chat/stream')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Stream AI response (Server-Sent Events)' })
  async chatStream(@Body() body: any, @Res() res: Response, @CurrentUser() user: any) {
    return this.ai.chatStream({
      userId: body.userId || user.id,
      message: body.message,
      history: body.history,
      sessionId: body.sessionId,
    }, res);
  }

  // ─── Chat History ─────────────────────────────────────────────────────────
  @Get('chat/sessions')
  @ApiOperation({ summary: 'Get all chat sessions for current user' })
  getSessions(@CurrentUser('id') userId: string) {
    return this.ai.getSessions(userId);
  }

  @Get('chat/history/:sessionId')
  @ApiOperation({ summary: 'Get messages for a specific chat session' })
  getChatHistory(@Param('sessionId') sessionId: string) {
    return this.ai.getChatHistory('', sessionId);
  }

  // ─── AI Insights ──────────────────────────────────────────────────────────
  @Get('ai/insights')
  @ApiOperation({ summary: 'Get AI-generated financial insights for current user' })
  getInsights(@CurrentUser('id') userId: string) {
    return this.ai.getInsights(userId);
  }

  @Post('ai/summary/:period')
  @ApiOperation({ summary: 'Generate weekly or monthly financial summary' })
  generateSummary(
    @Param('period') period: 'weekly' | 'monthly',
    @CurrentUser('id') userId: string,
  ) {
    return this.ai.generateSummary(userId, period);
  }

  // ─── News (mirrors /api/news) ─────────────────────────────────────────────
  @Public()
  @Get('news')
  @ApiOperation({ summary: 'Get financial news feed' })
  getNews() {
    return this.ai.getNews();
  }
}
