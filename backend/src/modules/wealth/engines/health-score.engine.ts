/**
 * Financial Health Score Engine
 * Produces a 0-100 score from multiple weighted dimensions.
 * Mirrors the scoring philosophy in the original app.
 */

export interface HealthScoreInput {
  totalAssets: number;
  totalLiabilities: number;
  monthlyIncome: number;
  monthlyExpenses: number;
  emergencyFundMonths: number;
  investedAmount: number;
  goalProgress: number[];
  hasTermInsurance: boolean;
  diversificationScore: number;
  sipConsistency: number;
  debtToIncomeRatio: number;
  age: number;
  annualReturn: number;
}

// Simplified input (derived from DB data)
export interface HealthScoreData {
  netWorth: number;
  monthlyIncome: number;
  monthlyExpenses: number;
  savingsRate: number;        // (income - expenses) / income
  debtToAssetRatio: number;
  hasEmergencyFund: boolean;
  emergencyFundMonths: number;
  investmentGrowthRate: number; // XIRR %
  goalCompletionRate: number;   // 0-1
  diversificationIndex: number; // 0-1 (number of asset classes / 7)
  hasSIP: boolean;
  sipConsistency: number;      // 0-1
  hasInsurance: boolean;
  creditScore?: number;        // optional
  age: number;
}

export interface HealthScoreResult {
  score: number;              // 0-100
  grade: string;              // A+ to F
  label: string;              // "Excellent", "Good", etc.
  breakdown: {
    savings: number;          // 0-20
    debt: number;             // 0-20
    investment: number;       // 0-20
    protection: number;       // 0-15
    goals: number;            // 0-15
    diversification: number;  // 0-10
  };
  recommendations: string[];
  trend: 'improving' | 'stable' | 'declining';
}

export function calculateHealthScore(data: HealthScoreData): HealthScoreResult {
  const recommendations: string[] = [];
  let savingsScore = 0;
  let debtScore = 0;
  let investmentScore = 0;
  let protectionScore = 0;
  let goalsScore = 0;
  let diversificationScore = 0;

  // ─── 1. Savings Rate (max 20 points) ─────────────────────────────────────
  const sr = data.savingsRate;
  if (sr >= 0.30)      { savingsScore = 20; }
  else if (sr >= 0.20) { savingsScore = 16; }
  else if (sr >= 0.10) { savingsScore = 11; }
  else if (sr >= 0.05) { savingsScore = 6; }
  else                 { savingsScore = 2; recommendations.push('Increase savings rate to at least 20% of income.'); }

  // Emergency fund bonus
  if (data.hasEmergencyFund) {
    if (data.emergencyFundMonths >= 6) savingsScore = Math.min(20, savingsScore + 3);
    else recommendations.push('Build emergency fund to cover 6 months of expenses.');
  } else {
    recommendations.push('Start an emergency fund covering 3-6 months of expenses.');
  }

  // ─── 2. Debt Management (max 20 points) ───────────────────────────────────
  const dtr = data.debtToAssetRatio;
  if (dtr <= 0)        { debtScore = 20; }
  else if (dtr <= 0.2) { debtScore = 18; }
  else if (dtr <= 0.4) { debtScore = 13; }
  else if (dtr <= 0.6) { debtScore = 7; recommendations.push('Reduce debt-to-asset ratio below 40%.'); }
  else                 { debtScore = 2; recommendations.push('High debt load detected. Prioritize debt repayment.'); }

  // ─── 3. Investment Quality (max 20 points) ────────────────────────────────
  if (data.hasSIP) investmentScore += 5;
  else recommendations.push('Start a SIP to build wealth through systematic investing.');

  if (data.sipConsistency >= 0.9)     investmentScore += 5;
  else if (data.sipConsistency >= 0.7) investmentScore += 3;

  const growthRate = data.investmentGrowthRate;
  if (growthRate >= 12)      investmentScore += 10;
  else if (growthRate >= 8)  investmentScore += 7;
  else if (growthRate >= 5)  investmentScore += 4;
  else if (growthRate < 0)   recommendations.push('Portfolio return is negative — review your fund selection.');

  investmentScore = Math.min(20, investmentScore);

  // ─── 4. Protection Coverage (max 15 points) ───────────────────────────────
  if (data.hasInsurance) {
    protectionScore = 15;
  } else {
    protectionScore = 0;
    recommendations.push('Get term insurance cover of at least 10× annual income.');
  }

  // ─── 5. Goal Progress (max 15 points) ────────────────────────────────────
  const gRate = data.goalCompletionRate;
  if (gRate >= 0.8)      goalsScore = 15;
  else if (gRate >= 0.5) goalsScore = 10;
  else if (gRate >= 0.2) goalsScore = 6;
  else                   goalsScore = 2;

  if (gRate < 0.5) recommendations.push('Your goals need more focus. Increase monthly contributions.');

  // ─── 6. Diversification (max 10 points) ──────────────────────────────────
  diversificationScore = Math.round(data.diversificationIndex * 10);
  if (data.diversificationIndex < 0.4) {
    recommendations.push('Diversify across asset classes: equity, debt, gold, and real estate.');
  }

  const total = savingsScore + debtScore + investmentScore + protectionScore + goalsScore + diversificationScore;
  const score = Math.min(100, Math.max(0, total));

  const { grade, label } = scoreToGrade(score);

  return {
    score,
    grade,
    label,
    breakdown: {
      savings: savingsScore,
      debt: debtScore,
      investment: investmentScore,
      protection: protectionScore,
      goals: goalsScore,
      diversification: diversificationScore,
    },
    recommendations: recommendations.slice(0, 5),
    trend: score >= 65 ? 'improving' : score >= 40 ? 'stable' : 'declining',
  };
}

function scoreToGrade(score: number): { grade: string; label: string } {
  if (score >= 90) return { grade: 'A+', label: 'Exceptional' };
  if (score >= 80) return { grade: 'A', label: 'Excellent' };
  if (score >= 70) return { grade: 'B+', label: 'Very Good' };
  if (score >= 60) return { grade: 'B', label: 'Good' };
  if (score >= 50) return { grade: 'C+', label: 'Growing' };
  if (score >= 40) return { grade: 'C', label: 'Fair' };
  if (score >= 30) return { grade: 'D', label: 'At Risk' };
  return { grade: 'F', label: 'Critical' };
}
