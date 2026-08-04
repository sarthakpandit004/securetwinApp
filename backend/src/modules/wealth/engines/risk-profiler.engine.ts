/**
 * Risk Profiling Engine
 * Derives portfolio risk score from holdings, concentration, and volatility metrics.
 */

export interface RiskAnalysisInput {
  investments: Array<{
    type: string;
    currentValue: number;
    gainLossPct: number;
  }>;
  totalNetWorth: number;
  age: number;
  riskProfile: string;
  debtToAssetRatio: number;
  liquidityRatio: number; // liquid assets / total assets
}

export interface RiskAnalysisResult {
  riskScore: number;         // 0-100 (higher = riskier)
  riskLabel: string;
  equityPct: number;
  debtPct: number;
  goldPct: number;
  alternativesPct: number;
  concentrationRisk: number; // 0-1
  volatilityRisk: number;    // 0-1
  liquidityRisk: number;     // 0-1
  targetAllocation: AllocationTarget;
  rebalancingNeeded: boolean;
  rebalancingActions: string[];
}

export interface AllocationTarget {
  equity: number;
  debt: number;
  gold: number;
  alternatives: number;
  cash: number;
}

const EQUITY_TYPES = ['EQUITY_MF', 'ELSS', 'INDEX_FUND', 'ETF', 'STOCKS', 'HYBRID_MF'];
const DEBT_TYPES = ['DEBT_MF', 'BONDS', 'FD', 'PPF'];
const GOLD_TYPES = ['GOLD'];
const REAL_ESTATE_TYPES = ['REAL_ESTATE'];
const CRYPTO_TYPES = ['CRYPTO'];

function getTargetAllocationByRiskProfile(riskProfile: string, age: number): AllocationTarget {
  const yearsToRetirement = Math.max(0, 60 - age);
  const equityByAge = Math.min(90, yearsToRetirement * 1.5);

  switch (riskProfile) {
    case 'CONSERVATIVE':
      return { equity: Math.min(30, equityByAge), debt: 60, gold: 5, alternatives: 0, cash: 5 };
    case 'MODERATE':
      return { equity: Math.min(50, equityByAge), debt: 40, gold: 5, alternatives: 0, cash: 5 };
    case 'BALANCED':
      return { equity: Math.min(60, equityByAge), debt: 30, gold: 5, alternatives: 5, cash: 0 };
    case 'AGGRESSIVE':
      return { equity: Math.min(75, equityByAge), debt: 15, gold: 5, alternatives: 5, cash: 0 };
    case 'VERY_AGGRESSIVE':
      return { equity: Math.min(85, equityByAge), debt: 5, gold: 5, alternatives: 5, cash: 0 };
    default:
      return { equity: 60, debt: 30, gold: 5, alternatives: 5, cash: 0 };
  }
}

export function analyzeRisk(input: RiskAnalysisInput): RiskAnalysisResult {
  const { investments, totalNetWorth, age, riskProfile, debtToAssetRatio, liquidityRatio } = input;

  const totalInvested = investments.reduce((s, i) => s + i.currentValue, 0);
  if (totalInvested === 0) {
    return {
      riskScore: 20,
      riskLabel: 'Low',
      equityPct: 0, debtPct: 0, goldPct: 0, alternativesPct: 0,
      concentrationRisk: 0, volatilityRisk: 0, liquidityRisk: 0.5,
      targetAllocation: getTargetAllocationByRiskProfile(riskProfile, age),
      rebalancingNeeded: false,
      rebalancingActions: ['Start investing to build your portfolio'],
    };
  }

  // Allocation breakdown
  const equityValue = investments.filter((i) => EQUITY_TYPES.includes(i.type))
    .reduce((s, i) => s + i.currentValue, 0);
  const debtValue = investments.filter((i) => DEBT_TYPES.includes(i.type))
    .reduce((s, i) => s + i.currentValue, 0);
  const goldValue = investments.filter((i) => GOLD_TYPES.includes(i.type))
    .reduce((s, i) => s + i.currentValue, 0);
  const altValue = investments.filter((i) =>
    [...REAL_ESTATE_TYPES, ...CRYPTO_TYPES].includes(i.type),
  ).reduce((s, i) => s + i.currentValue, 0);

  const equityPct = (equityValue / totalInvested) * 100;
  const debtPct = (debtValue / totalInvested) * 100;
  const goldPct = (goldValue / totalInvested) * 100;
  const alternativesPct = (altValue / totalInvested) * 100;

  // Concentration risk (0-1): how much of portfolio is in top holding
  const maxSingleHolding = Math.max(...investments.map((i) => i.currentValue));
  const concentrationRisk = totalInvested > 0 ? maxSingleHolding / totalInvested : 0;

  // Volatility risk: negative XIRR holdings as a proportion
  const negativeValue = investments
    .filter((i) => i.gainLossPct < -5)
    .reduce((s, i) => s + i.currentValue, 0);
  const volatilityRisk = totalInvested > 0 ? negativeValue / totalInvested : 0;

  // Liquidity risk
  const liquidityRisk = 1 - Math.min(1, liquidityRatio * 2);

  // Overall risk score
  const riskScore = Math.round(
    equityPct * 0.4 +
    concentrationRisk * 30 +
    volatilityRisk * 20 +
    liquidityRisk * 10,
  );

  const target = getTargetAllocationByRiskProfile(riskProfile, age);
  const rebalancingActions: string[] = [];

  const equityDrift = equityPct - target.equity;
  const debtDrift = debtPct - target.debt;

  if (Math.abs(equityDrift) > 8) {
    rebalancingActions.push(
      equityDrift > 0
        ? `Reduce equity by ${Math.round(equityDrift)}% (currently overweight)`
        : `Increase equity by ${Math.round(-equityDrift)}% (currently underweight)`,
    );
  }
  if (Math.abs(debtDrift) > 8) {
    rebalancingActions.push(
      debtDrift > 0
        ? `Reduce debt allocation by ${Math.round(debtDrift)}%`
        : `Increase debt allocation by ${Math.round(-debtDrift)}%`,
    );
  }
  if (goldPct < 3) rebalancingActions.push('Add 5% gold allocation as inflation hedge');
  if (concentrationRisk > 0.4) rebalancingActions.push('Reduce single-holding concentration risk');
  if (debtToAssetRatio > 0.5) rebalancingActions.push('Focus on debt reduction before aggressive investing');

  return {
    riskScore: Math.min(100, riskScore),
    riskLabel: riskScore >= 70 ? 'High' : riskScore >= 40 ? 'Medium' : 'Low',
    equityPct: Math.round(equityPct),
    debtPct: Math.round(debtPct),
    goldPct: Math.round(goldPct),
    alternativesPct: Math.round(alternativesPct),
    concentrationRisk: Math.round(concentrationRisk * 100) / 100,
    volatilityRisk: Math.round(volatilityRisk * 100) / 100,
    liquidityRisk: Math.round(liquidityRisk * 100) / 100,
    targetAllocation: target,
    rebalancingNeeded: rebalancingActions.length > 0,
    rebalancingActions: rebalancingActions.slice(0, 5),
  };
}
