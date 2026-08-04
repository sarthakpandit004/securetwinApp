/**
 * Personalized Recommendation Engine
 * Generates actionable, context-aware financial recommendations.
 */

export interface RecommendationInput {
  userId: string;
  age: number;
  annualIncome: number;
  netWorth: number;
  savingsRate: number;
  riskProfile: string;
  investedAmount: number;
  investmentGrowthRate: number;
  hasEmergencyFund: boolean;
  emergencyFundMonths: number;
  hasInsurance: boolean;
  goalProgress: Array<{ title: string; progressPct: number; onTrack: boolean }>;
  topExpenseCategories: Array<{ category: string; amount: number }>;
  has80CHeadroom: number; // unused 80C limit in rupees
  debtToIncomeRatio: number;
  investments: Array<{ type: string; name: string; gainLossPct: number; currentValue: number }>;
}

export interface Recommendation {
  id: string;
  type: 'optimization' | 'investment' | 'tax' | 'protection' | 'goal' | 'budget' | 'rebalance';
  priority: 'high' | 'medium' | 'low';
  title: string;
  description: string;
  actionLabel: string;
  potentialSaving?: number;   // annual INR savings/gains
  impact: string;
  tag: string;
}

export function generateRecommendations(input: RecommendationInput): Recommendation[] {
  const recs: Recommendation[] = [];

  // ─── Emergency Fund ──────────────────────────────────────────────────────
  if (!input.hasEmergencyFund) {
    recs.push({
      id: 'emergency_fund',
      type: 'optimization',
      priority: 'high',
      title: 'Build Emergency Fund',
      description: `You have no emergency fund. Set aside ${Math.round(input.annualIncome / 12 * 6).toLocaleString('en-IN')} — covering 6 months of expenses in a liquid account.`,
      actionLabel: 'Set Up Liquid Fund',
      potentialSaving: input.annualIncome * 0.1,
      impact: 'Critical safety net for unexpected events',
      tag: 'High Priority',
    });
  } else if (input.emergencyFundMonths < 3) {
    recs.push({
      id: 'emergency_fund_low',
      type: 'optimization',
      priority: 'high',
      title: 'Top Up Emergency Fund',
      description: `Your emergency fund covers only ${input.emergencyFundMonths} months. Increase to 6 months for complete coverage.`,
      actionLabel: 'Add to Liquid Fund',
      impact: 'Financial resilience improvement',
      tag: 'High Priority',
    });
  }

  // ─── 80C Tax Optimization ────────────────────────────────────────────────
  if (input.has80CHeadroom > 10000 && input.annualIncome > 600000) {
    const taxSaving = Math.min(input.has80CHeadroom * 0.30, 45000);
    recs.push({
      id: 'tax_80c',
      type: 'tax',
      priority: 'high',
      title: '80C Tax Optimization',
      description: `You have ₹${input.has80CHeadroom.toLocaleString('en-IN')} unused 80C space. Invest in ELSS or increase PPF/NPS to save ₹${Math.round(taxSaving).toLocaleString('en-IN')} in taxes.`,
      actionLabel: 'Start ELSS SIP',
      potentialSaving: taxSaving,
      impact: `Save ₹${Math.round(taxSaving / 1000)}K in annual taxes`,
      tag: 'Tax Saving',
    });
  }

  // ─── Insurance ───────────────────────────────────────────────────────────
  if (!input.hasInsurance) {
    const coverNeeded = input.annualIncome * 10;
    recs.push({
      id: 'term_insurance',
      type: 'protection',
      priority: 'high',
      title: 'Get Term Life Insurance',
      description: `No life insurance detected. Get a ₹${(coverNeeded / 100000).toFixed(0)}L term plan — annual premium ~₹${Math.round(coverNeeded * 0.001 / 1000)}K.`,
      actionLabel: 'Compare Plans',
      potentialSaving: coverNeeded,
      impact: 'Protect family from financial loss',
      tag: 'Protection',
    });
  }

  // ─── Low Savings Rate ────────────────────────────────────────────────────
  if (input.savingsRate < 0.15) {
    recs.push({
      id: 'savings_rate',
      type: 'budget',
      priority: 'high',
      title: 'Increase Savings Rate',
      description: `Your savings rate is ${Math.round(input.savingsRate * 100)}%. Target at least 20%. Consider automating savings before spending.`,
      actionLabel: 'Review Budget',
      impact: 'Build wealth 40% faster',
      tag: 'Budget',
    });
  }

  // ─── High Expense Categories ─────────────────────────────────────────────
  if (input.topExpenseCategories.length > 0) {
    const top = input.topExpenseCategories[0];
    const monthly = input.annualIncome / 12;
    if (top.amount > monthly * 0.35) {
      recs.push({
        id: 'expense_reduce',
        type: 'budget',
        priority: 'medium',
        title: `Reduce ${top.category} Spend`,
        description: `You spent ₹${top.amount.toLocaleString('en-IN')} on ${top.category} — ${Math.round((top.amount / monthly) * 100)}% of monthly income. Reducing by 20% frees ₹${Math.round(top.amount * 0.2).toLocaleString('en-IN')}/month.`,
        actionLabel: 'Set Budget Limit',
        potentialSaving: top.amount * 0.2 * 12,
        impact: 'Redirect to SIP for compounding growth',
        tag: 'Budget',
      });
    }
  }

  // ─── SIP Step-Up ────────────────────────────────────────────────────────
  if (input.investedAmount > 0) {
    recs.push({
      id: 'sip_stepup',
      type: 'investment',
      priority: 'medium',
      title: 'Annual SIP Step-Up',
      description: 'Increase your SIP by 10% annually to beat inflation and accelerate wealth creation. Even ₹500/month more compounds to lakhs over 10 years.',
      actionLabel: 'Modify SIP',
      potentialSaving: input.investedAmount * 0.15,
      impact: 'Accelerate goal achievement by 2-3 years',
      tag: 'Investment',
    });
  }

  // ─── Negative returns ────────────────────────────────────────────────────
  const badFunds = input.investments.filter((i) => i.gainLossPct < -10);
  if (badFunds.length > 0) {
    const bf = badFunds[0];
    recs.push({
      id: 'loss_review',
      type: 'rebalance',
      priority: 'medium',
      title: `Review ${bf.name}`,
      description: `${bf.name} is down ${Math.abs(bf.gainLossPct).toFixed(1)}% (₹${bf.currentValue.toLocaleString('en-IN')}). Consider switching to a consistent performer in the same category.`,
      actionLabel: 'Review Fund',
      impact: 'Recover opportunity cost',
      tag: 'Portfolio Alert',
    });
  }

  // ─── Goal Off-Track ──────────────────────────────────────────────────────
  const offTrackGoals = input.goalProgress.filter((g) => !g.onTrack);
  if (offTrackGoals.length > 0) {
    const g = offTrackGoals[0];
    recs.push({
      id: 'goal_boost',
      type: 'goal',
      priority: 'medium',
      title: `Boost "${g.title}" Goal`,
      description: `${g.title} is at ${g.progressPct}% and off track. Increasing monthly contribution by 15% can get you back on schedule.`,
      actionLabel: 'Increase Contribution',
      impact: 'Achieve goal on time',
      tag: 'Goal',
    });
  }

  // ─── Diversification ─────────────────────────────────────────────────────
  const types = new Set(input.investments.map((i) => i.type));
  if (types.size < 3 && input.investedAmount > 100000) {
    recs.push({
      id: 'diversify',
      type: 'investment',
      priority: 'low',
      title: 'Diversify Asset Classes',
      description: 'Your portfolio is concentrated in few asset types. Adding gold ETF and international equity reduces risk through non-correlation.',
      actionLabel: 'Explore Options',
      impact: 'Reduce portfolio volatility by 15-20%',
      tag: 'Diversification',
    });
  }

  return recs
    .sort((a, b) => {
      const order = { high: 0, medium: 1, low: 2 };
      return order[a.priority] - order[b.priority];
    })
    .slice(0, 8);
}
