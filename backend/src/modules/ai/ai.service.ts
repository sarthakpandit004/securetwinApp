import { Injectable, Logger, BadRequestException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { Response } from 'express';
import OpenAI from 'openai';
import { PrismaService } from '../../common/prisma/prisma.service';
import { resolveUserId } from '../../common/utils/resolve-user-id';
import { WEALTH_TOOLS, SYSTEM_PROMPT } from './tools/wealth-tools';
import * as dayjs from 'dayjs';

const FALLBACK_TIPS = [
  'Maintain an emergency fund covering 6 months of expenses before investing aggressively.',
  'Maximize your 80C deductions (up to ₹1.5L) through ELSS, PPF, or NPS before March 31.',
  'Review your SIP amount annually — a 10% annual step-up significantly accelerates goal achievement.',
  'Rebalance your portfolio once a year: trim winners and top up laggards to stay within target allocation.',
  'Gold allocation of 5-10% acts as an inflation hedge and portfolio stabilizer during market corrections.',
];

@Injectable()
export class AiService {
  private readonly logger = new Logger(AiService.name);
  private openai: OpenAI | null = null;

  constructor(
    private config: ConfigService,
    private prisma: PrismaService,
    private eventEmitter: EventEmitter2,
  ) {
    // Prefer Groq (free) → fall back to OpenAI
    const groqKey = config.get<string>('groq.apiKey') || process.env.GROQ_API_KEY;
    const openaiKey = config.get<string>('openai.apiKey') || process.env.OPENAI_API_KEY;

    if (groqKey && groqKey.length > 10) {
      this.openai = new OpenAI({
        apiKey: groqKey,
        baseURL: 'https://api.groq.com/openai/v1',
      });
      this.modelName = process.env.GROQ_MODEL || 'llama-3.3-70b-versatile';
      this.logger.log(`AI: Groq (${this.modelName}) initialized`);
    } else if (openaiKey && openaiKey.length > 10) {
      this.openai = new OpenAI({ apiKey: openaiKey });
      this.modelName = config.get<string>('openai.model') || 'gpt-4o';
      this.logger.log(`AI: OpenAI (${this.modelName}) initialized`);
    } else {
      this.logger.warn('No AI API key configured — using fallback responses. Get a free key at https://console.groq.com');
    }
  }

  private modelName: string = 'llama-3.3-70b-versatile';

  // ─── Chat (non-streaming, mirrors /api/chat/message) ─────────────────────
  async chat(dto: {
    userId: string;
    message: string;
    history?: Array<{ role: string; content: string }>;
    language?: string;
    profile?: any;
    sessionId?: string;
  }) {
    // Resolve legacy int userId ("2") → UUID
    const resolvedUserId = resolveUserId(dto.userId || 'demo-user');
    const sessionId = dto.sessionId || await this.getOrCreateSession(resolvedUserId);

    // Save user message
    // Save user message — non-fatal if sessionId is transient (no DB row)
    await this.prisma.chatMessage.create({
      data: { sessionId, role: 'user', content: dto.message },
    }).catch(() => {});

    if (!this.openai) {
      return this.fallbackResponse(sessionId, dto.message);
    }

    const context = await this.buildUserContext(resolvedUserId, dto.profile);
    const systemMessage = `${SYSTEM_PROMPT}\n\n${context}`;

    // Build conversation history
    const history = (dto.history || []).slice(-20).map((m) => ({
      role: m.role as 'user' | 'assistant',
      content: m.content,
    }));

    const messages: OpenAI.ChatCompletionMessageParam[] = [
      { role: 'system', content: systemMessage },
      ...history,
      { role: 'user', content: dto.message },
    ];

    try {
      let fullReply = '';
      let toolCallsMade: any[] = [];
      let inputTokens = 0;
      let outputTokens = 0;

      // First call — with tool definitions
      const response = await this.openai.chat.completions.create({
        model: this.modelName,
        messages,
        tools: WEALTH_TOOLS,
        tool_choice: 'auto',
        max_tokens: 2048,
        temperature: 0.7,
      });

      inputTokens = response.usage?.prompt_tokens || 0;
      outputTokens = response.usage?.completion_tokens || 0;

      const choice = response.choices[0];

      // Handle tool calls
      if (choice.finish_reason === 'tool_calls' && choice.message.tool_calls) {
        toolCallsMade = choice.message.tool_calls;
        const toolResults = await this.executeToolCalls(resolvedUserId, toolCallsMade);

        // Second call — with tool results
        const finalResponse = await this.openai.chat.completions.create({
          model: this.modelName,
          messages: [
            ...messages,
            choice.message,
            ...toolResults,
          ],
          max_tokens: 2048,
          temperature: 0.7,
        });
        fullReply = finalResponse.choices[0].message.content || '';
        outputTokens += finalResponse.usage?.completion_tokens || 0;
      } else {
        fullReply = choice.message.content || '';
      }

      // Save assistant reply
      await this.prisma.chatMessage.create({
        data: {
          sessionId,
          role: 'assistant',
          content: fullReply,
          toolCalls: toolCallsMade.length > 0 ? toolCallsMade : undefined,
          inputTokens,
          outputTokens,
          model: this.modelName,
        },
      }).catch(() => {});

      // Update session token count
      await this.prisma.chatSession.update({
        where: { id: sessionId },
        data: { totalTokens: { increment: inputTokens + outputTokens } },
      }).catch(() => {});

      return { reply: fullReply, sessionId };
    } catch (error) {
      this.logger.error(`OpenAI API error: ${error.message}`);
      return this.fallbackResponse(sessionId, dto.message);
    }
  }

  // ─── Streaming Chat (SSE) ─────────────────────────────────────────────────
  async chatStream(
    dto: { userId: string; message: string; history?: any[]; sessionId?: string },
    res: Response,
  ) {
    res.setHeader('Content-Type', 'text/event-stream');
    res.setHeader('Cache-Control', 'no-cache');
    res.setHeader('Connection', 'keep-alive');
    res.flushHeaders();

    if (!this.openai) {
      const tip = FALLBACK_TIPS[Math.floor(Math.random() * FALLBACK_TIPS.length)];
      const fallback = `Our live AI advisor is offline. Here's a general tip:\n\n${tip}`;
      res.write(`data: ${JSON.stringify({ content: fallback, done: false })}\n\n`);
      res.write(`data: ${JSON.stringify({ done: true })}\n\n`);
      res.end();
      return;
    }

    const sessionId = dto.sessionId || await this.getOrCreateSession(dto.userId);
    const context = await this.buildUserContext(dto.userId);
    const messages: OpenAI.ChatCompletionMessageParam[] = [
      { role: 'system', content: `${SYSTEM_PROMPT}\n\n${context}` },
      ...(dto.history || []).slice(-20).map((m: any) => ({
        role: m.role as 'user' | 'assistant',
        content: m.content,
      })),
      { role: 'user', content: dto.message },
    ];

    try {
      const stream = await this.openai.chat.completions.create({
        model: this.modelName,
        messages,
        stream: true,
        temperature: 0.7,
        max_tokens: 2048,
      });

      let fullContent = '';
      for await (const chunk of stream) {
        const delta = chunk.choices[0]?.delta?.content;
        if (delta) {
          fullContent += delta;
          res.write(`data: ${JSON.stringify({ content: delta, done: false })}\n\n`);
        }
      }

      res.write(`data: ${JSON.stringify({ done: true })}\n\n`);
      res.end();

      // Persist
      await this.prisma.chatMessage.create({
        data: { sessionId, role: 'user', content: dto.message },
      }).catch(() => {});
      await this.prisma.chatMessage.create({
        data: { sessionId, role: 'assistant', content: fullContent, model: this.modelName },
      }).catch(() => {});
    } catch (error) {
      this.logger.error(`Streaming error: ${error.message}`);
      res.write(`data: ${JSON.stringify({ error: 'AI service error', done: true })}\n\n`);
      res.end();
    }
  }

  // ─── Generate Weekly/Monthly Financial Summary ────────────────────────────
  async generateSummary(userId: string, period: 'weekly' | 'monthly') {
    if (!this.openai) {
      return { summary: 'AI summary unavailable. Please configure OpenAI API key.' };
    }

    const context = await this.buildUserContext(userId);
    const days = period === 'weekly' ? 7 : 30;

    const prompt = `Generate a concise ${period} financial summary for this user in 3-4 bullet points. Focus on:
1. Key changes in portfolio/net worth
2. Spending highlights vs budget
3. Goal progress
4. One actionable recommendation

${context}

Format: Start each bullet with an emoji. Be specific with numbers. Tone: Encouraging but honest.`;

    const response = await this.openai.chat.completions.create({
      model: 'gpt-4o-mini',
      messages: [{ role: 'user', content: prompt }],
      max_tokens: 400,
      temperature: 0.8,
    });

    const summary = response.choices[0].message.content || '';

    // Save as insight
    await this.prisma.aiInsight.create({
      data: {
        userId,
        type: period === 'weekly' ? 'weekly_report' : 'monthly_report',
        title: `${period === 'weekly' ? 'Weekly' : 'Monthly'} Financial Summary`,
        content: summary,
        expiresAt: dayjs().add(period === 'weekly' ? 7 : 30, 'day').toDate(),
      },
    }).catch(() => {});

    return { summary, period };
  }

  // ─── Get chat history ─────────────────────────────────────────────────────
  async getChatHistory(userId: string, sessionId?: string) {
    if (sessionId) {
      return this.prisma.chatMessage.findMany({
        where: { sessionId },
        orderBy: { createdAt: 'asc' },
      });
    }

    // Return latest session
    const session = await this.prisma.chatSession.findFirst({
      where: { userId, isActive: true },
      orderBy: { updatedAt: 'desc' },
      include: { messages: { orderBy: { createdAt: 'asc' } } },
    });
    return session?.messages || [];
  }

  async getSessions(userId: string) {
    return this.prisma.chatSession.findMany({
      where: { userId },
      orderBy: { updatedAt: 'desc' },
      take: 20,
      include: { _count: { select: { messages: true } } },
    });
  }

  // ─── Insights ─────────────────────────────────────────────────────────────
  async getInsights(userId: string) {
    return this.prisma.aiInsight.findMany({
      where: { userId, expiresAt: { gt: new Date() } },
      orderBy: [{ priority: 'asc' }, { createdAt: 'desc' }],
      take: 10,
    });
  }

  // ─── News (mirrors /api/news) ─────────────────────────────────────────────
  async getNews() {
    // In production: call Alpha Vantage or NewsAPI
    // Mock data for now
    return {
      articles: [
        { category: 'MARKET', headline: 'Nifty 50 hits all-time high as FII inflows surge ₹12,400 Cr this week', time: '2h ago', impact: 'positive', tag: 'Bullish', source: 'ET Markets' },
        { category: 'RBI', headline: 'RBI keeps repo rate at 6.5% for 7th consecutive meeting — EMIs unchanged', time: '5h ago', impact: 'neutral', tag: 'Neutral', source: 'RBI Press' },
        { category: 'GOLD', headline: 'Gold surges to ₹76,450/10g on global uncertainty — analysts target ₹82,000', time: '8h ago', impact: 'positive', tag: 'Watch', source: 'MCX' },
        { category: 'TAX', headline: 'SEBI tightens F&O rules: new margin requirements from Nov 1 — review your positions', time: '1d ago', impact: 'negative', tag: 'Action needed', source: 'SEBI' },
        { category: 'SIP', headline: 'Mutual fund SIP inflows cross ₹21,000 Cr milestone for third straight month', time: '1d ago', impact: 'positive', tag: 'Bullish', source: 'AMFI' },
        { category: 'BUDGET', headline: 'Finance Ministry hints at higher 80C limit in upcoming Union Budget 2026', time: '2d ago', impact: 'positive', tag: 'Opportunity', source: 'Mint' },
      ],
    };
  }

  // ─── Private helpers ──────────────────────────────────────────────────────
  private async getOrCreateSession(userId: string): Promise<string> {
    try {
      let session = await this.prisma.chatSession.findFirst({
        where: { userId, isActive: true },
        orderBy: { updatedAt: 'desc' },
      });
      if (!session) {
        session = await this.prisma.chatSession.create({
          data: { userId, title: `Session ${dayjs().format('DD MMM YYYY')}` },
        });
      }
      return session.id;
    } catch {
      // If userId doesn't exist in DB (e.g. demo-user), use a transient session ID
      return `transient-${userId}-${Date.now()}`;
    }
  }

  private async buildUserContext(userId: string, profile?: any): Promise<string> {
    try {
      const user = await this.prisma.user.findUnique({
        where: { id: userId },
        include: {
          accounts: { where: { isActive: true } },
          investments: true,
          goals: { where: { status: 'ACTIVE' } },
          transactions: { orderBy: { date: 'desc' }, take: 20 },
        },
      });
      if (!user) return '';

      const totalInvested = user.investments.reduce((s, i) => s + i.investedAmount, 0);
      const totalCurrent = user.investments.reduce((s, i) => s + i.currentValue, 0);
      const totalGainLoss = totalCurrent - totalInvested;
      const netWorth = user.accounts.reduce((s, a) => s + a.balance, 0) + totalCurrent;

      return `## User Financial Context
Name: ${user.name}
Risk Profile: ${user.riskProfile}
Health Score: ${user.healthScore}/100

**Portfolio**:
- Invested: ₹${totalInvested.toLocaleString('en-IN')}
- Current Value: ₹${totalCurrent.toLocaleString('en-IN')}
- P&L: ₹${totalGainLoss.toLocaleString('en-IN')} (${totalInvested > 0 ? ((totalGainLoss / totalInvested) * 100).toFixed(1) : 0}%)
- Net Worth: ₹${netWorth.toLocaleString('en-IN')}

**Active Goals**: ${user.goals.map((g) => `${g.title} (${g.progressPct}% complete)`).join(', ') || 'None'}

**Top Investments**: ${user.investments.slice(0, 3).map((i) => `${i.name} (${i.gainLossPct.toFixed(1)}%)`).join(', ') || 'None'}

**Recent Transactions**: ${user.transactions.slice(0, 5).map((t) => `${t.type === 'CREDIT' ? '+' : '-'}₹${t.amount.toLocaleString('en-IN')} (${t.category})`).join(', ') || 'None'}`;
    } catch {
      return '';
    }
  }

  private async executeToolCalls(userId: string, toolCalls: OpenAI.ChatCompletionMessageToolCall[]) {
    const results: OpenAI.ChatCompletionToolMessageParam[] = [];

    for (const call of toolCalls) {
      let result: any;
      const args = JSON.parse(call.function.arguments || '{}');

      switch (call.function.name) {
        case 'get_portfolio_summary':
          result = await this.getPortfolioForTool(userId);
          break;
        case 'get_net_worth':
          result = await this.getNetWorthForTool(userId);
          break;
        case 'get_spending_analysis':
          result = await this.getSpendingForTool(userId, args.days);
          break;
        case 'get_goals_progress':
          result = await this.getGoalsForTool(userId);
          break;
        case 'get_health_score':
          result = { health_score: (await this.prisma.user.findUnique({ where: { id: userId }, select: { healthScore: true } }))?.healthScore || 0 };
          break;
        case 'simulate_goal':
          result = this.simulateGoalForTool(args);
          break;
        case 'get_market_data':
          result = { nifty: 24180, gold: 76450, fd_rate: 7.2, inflation: 5.8 };
          break;
        case 'get_tax_saving_suggestions':
          result = await this.getTaxSuggestionsForTool(userId);
          break;
        default:
          result = { error: 'Unknown tool' };
      }

      results.push({
        role: 'tool',
        content: JSON.stringify(result),
        tool_call_id: call.id,
      });
    }

    return results;
  }

  private async getPortfolioForTool(userId: string) {
    const invs = await this.prisma.investment.findMany({ where: { userId } });
    return {
      total_invested: invs.reduce((s, i) => s + i.investedAmount, 0),
      total_current: invs.reduce((s, i) => s + i.currentValue, 0),
      holdings: invs.map((i) => ({ name: i.name, type: i.type, value: i.currentValue, return_pct: i.gainLossPct })),
    };
  }

  private async getNetWorthForTool(userId: string) {
    const accounts = await this.prisma.account.findMany({ where: { userId, isActive: true } });
    const invs = await this.prisma.investment.findMany({ where: { userId } });
    const assets = accounts.filter((a) => !['CREDIT', 'LOAN'].includes(a.type)).reduce((s, a) => s + a.balance, 0) + invs.reduce((s, i) => s + i.currentValue, 0);
    const liabilities = accounts.filter((a) => ['CREDIT', 'LOAN'].includes(a.type)).reduce((s, a) => s + Math.abs(a.balance), 0);
    return { assets, liabilities, net_worth: assets - liabilities };
  }

  private async getSpendingForTool(userId: string, days = 30) {
    const since = dayjs().subtract(days, 'day').toDate();
    const txs = await this.prisma.transaction.findMany({ where: { userId, type: 'DEBIT', date: { gte: since } } });
    const byCategory: Record<string, number> = {};
    txs.forEach((t) => { byCategory[t.category] = (byCategory[t.category] || 0) + t.amount; });
    return { total: txs.reduce((s, t) => s + t.amount, 0), by_category: byCategory, days };
  }

  private async getGoalsForTool(userId: string) {
    const goals = await this.prisma.goal.findMany({ where: { userId, status: 'ACTIVE' } });
    return goals.map((g) => ({
      title: g.title,
      target: g.targetAmount,
      current: g.currentAmount,
      progress_pct: g.progressPct,
      on_track: g.onTrack,
      deadline: g.deadline,
    }));
  }

  private simulateGoalForTool(args: any) {
    const { goal_amount = 0, current_savings = 0, monthly_contribution = 0, annual_return_pct = 8 } = args;
    const mr = annual_return_pct / 100 / 12;
    let balance = current_savings;
    let months = 0;
    while (balance < goal_amount && months < 360) {
      balance = balance * (1 + mr) + monthly_contribution;
      months++;
    }
    return { months_to_goal: months, projected_balance: Math.round(balance), reached: balance >= goal_amount };
  }

  private async getTaxSuggestionsForTool(userId: string) {
    const user = await this.prisma.user.findUnique({ where: { id: userId }, select: { annualIncome: true } });
    return {
      section_80C: { limit: 150000, suggestions: ['ELSS Mutual Funds', 'PPF', 'NPS', 'ULIP', 'Sukanya Samriddhi'] },
      section_80D: { limit: 25000, suggestions: ['Health Insurance Premium'] },
      nps_80CCD: { additional_limit: 50000, description: 'Additional NPS deduction over 80C limit' },
    };
  }

  private async fallbackResponse(sessionId: string, message: string) {
    const tip = FALLBACK_TIPS[Math.floor(Math.random() * FALLBACK_TIPS.length)];
    const reply = `I can't reach the live AI service right now. Here's a general tip:\n\n${tip}`;

    await this.prisma.chatMessage.create({
      data: { sessionId, role: 'assistant', content: reply },
    }).catch(() => {});

    return { reply, sessionId };
  }
}
