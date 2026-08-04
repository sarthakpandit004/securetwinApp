/**
 * Predictive Projection Engine
 * Runs compound-growth simulations for savings, investments, and net worth.
 */

export interface ProjectionScenario {
  name: string;
  annualReturn: number;
  monthlyContribution: number;
  color: string;
}

export interface ProjectionPoint {
  year: number;
  value: number;
  label?: string;
}

export interface SavingsProjection {
  scenarios: Array<{
    name: string;
    color: string;
    data: ProjectionPoint[];
    finalValue: number;
  }>;
  goalAmount?: number;
  goalReachedAt?: Record<string, number>; // scenario name → year
}

export function projectWealth(
  initialValue: number,
  scenarios: ProjectionScenario[],
  years: number = 20,
  goalAmount?: number,
): SavingsProjection {
  const result: SavingsProjection = { scenarios: [], goalAmount };
  const goalReachedAt: Record<string, number> = {};

  for (const scenario of scenarios) {
    const data: ProjectionPoint[] = [];
    let value = initialValue;
    const monthlyReturn = scenario.annualReturn / 100 / 12;

    for (let year = 0; year <= years; year++) {
      data.push({ year, value: Math.round(value) });

      if (goalAmount && value >= goalAmount && !goalReachedAt[scenario.name]) {
        goalReachedAt[scenario.name] = year;
      }

      // Compound for next year (12 months)
      for (let m = 0; m < 12; m++) {
        value = value * (1 + monthlyReturn) + scenario.monthlyContribution;
      }
    }

    result.scenarios.push({
      name: scenario.name,
      color: scenario.color,
      data,
      finalValue: Math.round(value),
    });
  }

  result.goalReachedAt = goalReachedAt;
  return result;
}

export function projectRetirement(
  currentAge: number,
  retirementAge: number,
  currentSavings: number,
  monthlyContribution: number,
  expectedReturn: number,
  expectedInflation: number,
  monthlyExpenses: number,
): {
  corpusAtRetirement: number;
  inflationAdjustedExpenses: number;
  yearsOfCoverage: number;
  shortfall: number;
  requiredMonthlyContrib: number;
  milestones: Array<{ year: number; age: number; corpus: number }>;
} {
  const yearsToRetirement = retirementAge - currentAge;
  const monthlyReturn = expectedReturn / 100 / 12;
  const milestones: Array<{ year: number; age: number; corpus: number }> = [];

  let corpus = currentSavings;
  for (let y = 1; y <= yearsToRetirement; y++) {
    for (let m = 0; m < 12; m++) {
      corpus = corpus * (1 + monthlyReturn) + monthlyContribution;
    }
    if (y % 5 === 0 || y === yearsToRetirement) {
      milestones.push({ year: y, age: currentAge + y, corpus: Math.round(corpus) });
    }
  }

  // Inflation-adjusted monthly expense at retirement
  const inflationAdjustedExpenses = monthlyExpenses * Math.pow(1 + expectedInflation / 100, yearsToRetirement);

  // Years corpus can sustain retirement (withdrawal rate)
  const monthlyWithdrawal = inflationAdjustedExpenses;
  const postRetirementReturn = (expectedReturn - expectedInflation) / 100 / 12;
  let withdrawalCorpus = corpus;
  let months = 0;
  while (withdrawalCorpus > 0 && months < 600) {
    withdrawalCorpus = withdrawalCorpus * (1 + postRetirementReturn) - monthlyWithdrawal;
    months++;
  }

  // Required corpus = monthly expense * 12 / safe withdrawal rate (4%)
  const requiredCorpus = inflationAdjustedExpenses * 12 / 0.04;
  const shortfall = Math.max(0, requiredCorpus - corpus);

  // Back-calculate required monthly contribution to close shortfall
  const requiredMonthlyContrib = shortfall > 0
    ? shortfall / (((Math.pow(1 + monthlyReturn, yearsToRetirement * 12) - 1) / monthlyReturn))
    : 0;

  return {
    corpusAtRetirement: Math.round(corpus),
    inflationAdjustedExpenses: Math.round(inflationAdjustedExpenses),
    yearsOfCoverage: Math.round(months / 12),
    shortfall: Math.round(shortfall),
    requiredMonthlyContrib: Math.round(requiredMonthlyContrib),
    milestones,
  };
}
