import { Injectable, Logger } from '@nestjs/common';
import { Cron, CronExpression } from '@nestjs/schedule';
import { InjectQueue } from '@nestjs/bull';
import { Queue } from 'bull';
import { PrismaService } from '../../common/prisma/prisma.service';
import { calculateHealthScore, HealthScoreData } from './engines/health-score.engine';
import { analyzeRisk, RiskAnalysisInput } from './engines/risk-profiler.engine';
import { generateRecommendations, RecommendationInput } from './engines/recommendation.engine';
import { projectWealth, projectRetirement } from './engines/projection.engine';
import * as dayjs from 'dayjs';

@Injectable()
export class WealthService {
  private readonly logger = new Logger(WealthService.name);

  constructor(
    private prisma: PrismaService,
    @InjectQueue('wealth') private wealthQueue: Queue,
  ) {}

  // ─── Full Wealth Analysis (the Intelligence Engine core) ─────────────────
  async analyzeWealth(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      include: {
        accounts: { where: { isActive: true } },
        investments: true,
        goals: { where: { status: 'ACTIVE' } },
        transactions: {
          where: { date: { gte: dayjs().subtract(6, 'month').toDate() } },
          orderBy: { date: 'desc' },
        },
      },
    });

    if (!user) throw new Error('User not found');

    // ─── Build metrics ────────────────────────────────────────────────────
    const totalAssets = user.accounts
      .filter((a) => !['CREDIT', 'LOAN'].includes(a.type))
      .reduce((s, a) => s + a.balance, 0) +
      user.investments.reduce((s, i) => s + i.currentValue, 0);

    const totalLiabilities = user.accounts
      .filter((a) => ['CREDIT', 'LOAN'].includes(a.type))
      .reduce((s, a) => s + Math.abs(a.balance), 0);

    const netWorth = totalAssets - totalLiabilities;

    const monthlyIncome = this.estimateMonthlyIncome(user.transactions);
    const monthlyExpenses = this.estimateMonthlyExpenses(user.transactions);
    const savingsRate = monthlyIncome > 0 ? (monthlyIncome - monthlyExpenses) / monthlyIncome : 0;

    // Emergency fund detection
    const liquidAccounts = user.accounts.filter((a) => ['SAVINGS', 'CHECKING'].includes(a.type));
    const liquidBalance = liquidAccounts.reduce((s, a) => s + a.balance, 0);
    const emergencyFundMonths = monthlyExpenses > 0 ? liquidBalance / monthlyExpenses : 0;

    // Investment growth rate (simple avg XIRR proxy)
    const investmentGrowthRate = user.investments.length > 0
      ? user.investments.reduce((s, i) => s + i.gainLossPct, 0) / user.investments.length
      : 0;

    // Asset type diversity (0-1)
    const assetTypes = new Set(user.investments.map((i) => i.type));
    const diversificationIndex = Math.min(1, assetTypes.size / 7);

    // SIP consistency
    const hasSIP = user.investments.some((i) => i.sipActive);
    const sipConsistency = hasSIP ? 0.85 : 0;

    // Goal metrics
    const goalProgress = user.goals.map((g) => ({
      title: g.title,
      progressPct: g.progressPct,
      onTrack: g.onTrack,
    }));
    const goalCompletionRate = user.goals.length > 0
      ? user.goals.filter((g) => g.onTrack).length / user.goals.length
      : 0;

    // Insurance detection (simplified - look for insurance type accounts/investments)
    const hasInsurance = user.accounts.some((a) => a.name.toLowerCase().includes('insurance') || a.name.toLowerCase().includes('lic'));

    // Debt to income
    const debtToIncomeRatio = monthlyIncome > 0 ? (totalLiabilities / (monthlyIncome * 12)) : 0;
    const debtToAssetRatio = totalAssets > 0 ? totalLiabilities / totalAssets : 0;

    const liquidityRatio = totalAssets > 0 ? liquidBalance / totalAssets : 0;

    // Top expenses
    const expenseMap: Record<string, number> = {};
    user.transactions.filter((t) => t.type === 'DEBIT').forEach((t) => {
      expenseMap[t.category] = (expenseMap[t.category] || 0) + t.amount;
    });
    const topExpenseCategories = Object.entries(expenseMap)
      .sort(([, a], [, b]) => b - a)
      .slice(0, 3)
      .map(([category, amount]) => ({ category, amount }));

    // Estimate 80C headroom (simplified: 150000 - ELSS invested this FY)
    const currentFY = dayjs().month() >= 3 ? dayjs().year() : dayjs().year() - 1;
    const fyStart = dayjs(`${currentFY}-04-01`);
    const elssThisFY = user.transactions
      .filter((t) => t.type === 'DEBIT' && t.category === 'INVESTMENT' && dayjs(t.date).isAfter(fyStart))
      .reduce((s, t) => s + t.amount, 0);
    const has80CHeadroom = Math.max(0, 150000 - elssThisFY);

    // ─── Health Score ─────────────────────────────────────────────────────
    const scoreData: HealthScoreData = {
      netWorth,
      monthlyIncome,
      monthlyExpenses,
      savingsRate,
      debtToAssetRatio,
      hasEmergencyFund: emergencyFundMonths >= 1,
      emergencyFundMonths,
      investmentGrowthRate,
      goalCompletionRate,
      diversificationIndex,
      hasSIP,
      sipConsistency,
      hasInsurance,
      age: user.dateOfBirth
        ? dayjs().diff(dayjs(user.dateOfBirth), 'year')
        : 30,
    };
    const healthScore = calculateHealthScore(scoreData);

    // ─── Risk Analysis ────────────────────────────────────────────────────
    const riskInput: RiskAnalysisInput = {
      investments: user.investments.map((i) => ({
        type: i.type,
        currentValue: i.currentValue,
        gainLossPct: i.gainLossPct,
      })),
      totalNetWorth: netWorth,
      age: scoreData.age,
      riskProfile: user.riskProfile,
      debtToAssetRatio,
      liquidityRatio,
    };
    const riskAnalysis = analyzeRisk(riskInput);

    // ─── Recommendations ──────────────────────────────────────────────────
    const recInput: RecommendationInput = {
      userId: user.id,
      age: scoreData.age,
      annualIncome: (user.annualIncome || monthlyIncome * 12),
      netWorth,
      savingsRate,
      riskProfile: user.riskProfile,
      investedAmount: user.investments.reduce((s, i) => s + i.investedAmount, 0),
      investmentGrowthRate,
      hasEmergencyFund: scoreData.hasEmergencyFund,
      emergencyFundMonths,
      hasInsurance,
      goalProgress,
      topExpenseCategories,
      has80CHeadroom,
      debtToIncomeRatio,
      investments: user.investments.map((i) => ({
        type: i.type,
        name: i.name,
        gainLossPct: i.gainLossPct,
        currentValue: i.currentValue,
      })),
    };
    const recommendations = generateRecommendations(recInput);

    // ─── Update user's health score in DB ────────────────────────────────
    await this.prisma.user.update({
      where: { id: userId },
      data: { healthScore: healthScore.score, netWorth },
    }).catch(() => {});

    return {
      overview: {
        healthScore: healthScore.score,
        healthGrade: healthScore.grade,
        healthLabel: healthScore.label,
        netWorth,
        totalAssets,
        totalLiabilities,
        monthlyIncome,
        monthlyExpenses,
        savingsRate: Math.round(savingsRate * 100),
        emergencyFundMonths: Math.round(emergencyFundMonths * 10) / 10,
      },
      healthScoreBreakdown: healthScore.breakdown,
      healthScoreRecommendations: healthScore.recommendations,
      riskAnalysis,
      recommendations,
      spending: {
        topCategories: topExpenseCategories,
        monthlyAverage: monthlyExpenses,
        savingsRate: Math.round(savingsRate * 100),
      },
    };
  }

  // ─── Wealth Projection ────────────────────────────────────────────────────
  async getWealthProjection(userId: string, years: number = 20) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      include: { investments: true },
    });

    const currentValue = user?.investments.reduce((s, i) => s + i.currentValue, 0) || 0;
    const monthlySIP = user?.investments
      .filter((i) => i.sipActive)
      .reduce((s, i) => s + (i.sipAmount || 0), 0) || 5000;

    return projectWealth(
      currentValue,
      [
        { name: 'Conservative (8%)', annualReturn: 8, monthlyContribution: monthlySIP, color: '#14b8a6' },
        { name: 'Balanced (12%)', annualReturn: 12, monthlyContribution: monthlySIP, color: '#005f52' },
        { name: 'Optimistic (15%)', annualReturn: 15, monthlyContribution: monthlySIP * 1.5, color: '#f59e0b' },
      ],
      years,
    );
  }

  // ─── Retirement Planning ──────────────────────────────────────────────────
  async getRetirementPlan(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      include: { investments: true, transactions: { take: 30, orderBy: { date: 'desc' } } },
    });

    const age = user?.dateOfBirth ? dayjs().diff(dayjs(user.dateOfBirth), 'year') : 30;
    const currentSavings = user?.investments.reduce((s, i) => s + i.currentValue, 0) || 0;
    const monthlyExpenses = this.estimateMonthlyExpenses(user?.transactions || []);
    const monthlyIncome = this.estimateMonthlyIncome(user?.transactions || []);
    const monthlySavings = Math.max(0, monthlyIncome - monthlyExpenses);

    return projectRetirement(age, 60, currentSavings, monthlySavings, 12, 6, monthlyExpenses);
  }

  // ─── Market Summary ───────────────────────────────────────────────────────
  async getMarketSummary(userId?: string) {
    // Pull latest market snapshots from DB or return mock data
    const snapshots = await this.prisma.marketDataSnapshot.findMany({
      take: 10,
      orderBy: { capturedAt: 'desc' },
      distinct: ['symbol'],
    });

    if (snapshots.length > 0) {
      return { items: snapshots };
    }

    // Mock market data (mirrors original MARKET constant)
    return {
      items: [
        { symbol: 'NIFTY50', name: 'Nifty 50', price: 24180, change: 0.8, changePct: 0.8 },
        { symbol: 'GOLDBEES', name: 'Gold BeES ETF', price: 76450, change: 450, changePct: 0.9 },
        { symbol: 'HDFCBANK', name: 'HDFC Bank', price: 1620, change: 22, changePct: 1.4 },
        { symbol: 'RELIANCE', name: 'Reliance Industries', price: 2850, change: 88, changePct: 3.2 },
        { symbol: 'TCS', name: 'Tata Consultancy', price: 4120, change: 12, changePct: 0.3 },
        { symbol: 'INFY', name: 'Infosys', price: 1890, change: -11, changePct: -0.6 },
      ],
      gold: { price: 76450, unit: '10g', currency: 'INR' },
      fd: { bestRate: 7.2, institution: 'SBI' },
      inflation: { current: 5.8 },
    };
  }

  // ─── Scheduled Jobs ───────────────────────────────────────────────────────
  @Cron(CronExpression.EVERY_DAY_AT_2AM)
  async recalculateAllHealthScores() {
    this.logger.log('Starting scheduled health score recalculation');
    const users = await this.prisma.user.findMany({ select: { id: true } });
    for (const user of users) {
      await this.wealthQueue.add('recalculate-health-score', { userId: user.id }, {
        attempts: 3, backoff: { type: 'exponential', delay: 5000 },
      });
    }
    this.logger.log(`Queued ${users.length} health score recalculations`);
  }

  // ─── Fraud Engine (mirrors /api/action/execute) ───────────────────────────
  async executeAction(payload: {
    user_id?: string;
    userId?: string;
    action_type?: string;
    actionType?: string;
    amount?: number;
    device_id?: string;
    login_timestamp?: string;
    action_timestamp?: string;
    otp_attempts?: number;
    retry_count?: number;
    emotional_context?: string;
  }) {
    const userId = payload.user_id || payload.userId || 'unknown';
    const actionType = payload.action_type || payload.actionType || 'TRANSACTION';
    const amount = payload.amount || 0;

    // ─── Risk Signal Detection ────────────────────────────────────────────
    const signals: Array<{ label: string; triggered: boolean; reason?: string; pts: number }> = [];
    let totalRisk = 0;

    // Signal 1: New device
    const isKnownDevice = payload.device_id?.includes('known') || payload.device_id?.includes('ios-device');
    signals.push({
      label: 'New/untrusted device',
      triggered: !isKnownDevice,
      reason: !isKnownDevice ? 'Transaction from an unrecognized device' : undefined,
      pts: 20,
    });
    if (!isKnownDevice) totalRisk += 20;

    // Signal 2: Amount vs avg (simplified)
    const avgAmount = 25000;
    const isHighAmount = amount > avgAmount * 2.5;
    signals.push({
      label: 'Amount > 2.5× 90-day average',
      triggered: isHighAmount,
      reason: isHighAmount ? `Amount ₹${amount.toLocaleString('en-IN')} is ${(amount / avgAmount).toFixed(1)}× average` : undefined,
      pts: 25,
    });
    if (isHighAmount) totalRisk += 25;

    // Signal 3: OTP retry
    const otpAttempts = payload.otp_attempts || 0;
    const isHighOTP = otpAttempts > 2;
    signals.push({
      label: 'OTP retry > 2 attempts',
      triggered: isHighOTP,
      reason: isHighOTP ? `${otpAttempts} OTP attempts detected` : undefined,
      pts: 20,
    });
    if (isHighOTP) totalRisk += 20;

    // Signal 4: Night action (22:00-07:00 IST)
    const hour = new Date().getHours();
    const isNightAction = hour >= 22 || hour < 7;
    signals.push({
      label: 'Night transfer',
      triggered: isNightAction && amount > 50000,
      reason: isNightAction && amount > 50000 ? `Transaction at ${hour}:00 IST outside normal hours` : undefined,
      pts: 10,
    });
    if (isNightAction && amount > 50000) totalRisk += 10;

    // Signal 5: Emotional context (post-loss view)
    const isPostLoss = payload.emotional_context === 'post_loss_view';
    signals.push({
      label: 'Post-loss emotional context',
      triggered: isPostLoss,
      reason: isPostLoss ? 'Transaction initiated shortly after viewing portfolio losses' : undefined,
      pts: 15,
    });
    if (isPostLoss) totalRisk += 15;

    // Signal 6: Rapid action after login
    const loginTime = payload.login_timestamp ? new Date(payload.login_timestamp) : null;
    const actionTime = payload.action_timestamp ? new Date(payload.action_timestamp) : null;
    const secondsSinceLogin = loginTime && actionTime
      ? (actionTime.getTime() - loginTime.getTime()) / 1000
      : 30;
    const isRapidAction = secondsSinceLogin < 10;
    signals.push({
      label: 'Action < 10s after login',
      triggered: isRapidAction,
      reason: isRapidAction ? `Action performed ${secondsSinceLogin.toFixed(0)}s after login` : undefined,
      pts: 15,
    });
    if (isRapidAction) totalRisk += 15;

    // ─── Decision ─────────────────────────────────────────────────────────
    const riskScore = Math.min(100, totalRisk);
    let decision: string;
    if (riskScore >= 60) decision = 'BLOCK';
    else if (riskScore >= 25) decision = 'WARN';
    else decision = 'ALLOW';

    // Log to DB
    await this.prisma.fraudEvent.create({
      data: {
        userId: userId === 'unknown' ? null : userId,
        actionType,
        amount,
        deviceId: payload.device_id,
        riskScore,
        decision,
        signals,
      },
    }).catch(() => {});

    return {
      decision,
      risk_score: riskScore,
      triggered_signals: signals,
      message: signals.filter((s) => s.triggered).map((s) => s.reason).join('; ') || null,
    };
  }

  // ─── Fraud History ────────────────────────────────────────────────────────
  async getRiskHistory(userId?: string) {
    const where = userId && userId !== 'all' ? { userId } : {};
    const entries = await this.prisma.fraudEvent.findMany({
      where,
      orderBy: { timestamp: 'desc' },
      take: 50,
    });
    return { entries };
  }

  // ─── Private helpers ──────────────────────────────────────────────────────
  private estimateMonthlyIncome(transactions: any[]): number {
    if (!transactions.length) return 0;
    const credits = transactions.filter((t) => t.type === 'CREDIT');
    if (!credits.length) return 0;
    const total = credits.reduce((s, t) => s + t.amount, 0);
    return Math.round(total / Math.max(1, this.monthsSpan(transactions)));
  }

  private estimateMonthlyExpenses(transactions: any[]): number {
    if (!transactions.length) return 0;
    const debits = transactions.filter((t) => t.type === 'DEBIT');
    if (!debits.length) return 0;
    const total = debits.reduce((s, t) => s + t.amount, 0);
    return Math.round(total / Math.max(1, this.monthsSpan(transactions)));
  }

  private monthsSpan(transactions: any[]): number {
    if (!transactions.length) return 1;
    const dates = transactions.map((t) => new Date(t.date).getTime());
    const span = Math.max(...dates) - Math.min(...dates);
    return Math.max(1, Math.round(span / (1000 * 60 * 60 * 24 * 30)));
  }
}
