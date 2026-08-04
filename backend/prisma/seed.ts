/**
 * Database Seed Script
 * Populates the database with demo users (Arjun, Priya, Ramesh, Neha)
 * and their realistic financial data.
 */

import { PrismaClient, RiskProfile, UserRole, InvestmentType, TransactionType, TransactionCategory, GoalCategory } from '@prisma/client';
import * as bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

async function main() {
  console.log('🌱 Seeding SecureWealth Twin database...\n');

  const passwordHash = await bcrypt.hash('1234', 10);

  // ─── Demo Users ───────────────────────────────────────────────────────────
  const users = [
    {
      id: '00000000-0000-0000-0000-000000000001',
      email: 'arjun@demo.com',
      name: 'Arjun Mehta',
      riskProfile: RiskProfile.AGGRESSIVE,
      healthScore: 55,
      annualIncome: 2400000,
      occupation: 'Business Owner',
      dateOfBirth: new Date('1986-06-15'),
    },
    {
      id: '00000000-0000-0000-0000-000000000002',
      email: 'priya@demo.com',
      name: 'Priya Sharma',
      riskProfile: RiskProfile.BALANCED,
      healthScore: 62,
      annualIncome: 1200000,
      occupation: 'Salaried',
      dateOfBirth: new Date('1997-03-22'),
    },
    {
      id: '00000000-0000-0000-0000-000000000003',
      email: 'ramesh@demo.com',
      name: 'Ramesh Kumar',
      riskProfile: RiskProfile.CONSERVATIVE,
      healthScore: 78,
      annualIncome: 1800000,
      occupation: 'Salaried',
      dateOfBirth: new Date('1979-11-08'),
    },
    {
      id: '00000000-0000-0000-0000-000000000004',
      email: 'neha@demo.com',
      name: 'Neha Sharma',
      riskProfile: RiskProfile.BALANCED,
      healthScore: 68,
      annualIncome: 960000,
      occupation: 'Salaried',
      dateOfBirth: new Date('1993-07-14'),
    },
  ];

  for (const userData of users) {
    const user = await prisma.user.upsert({
      where: { id: userData.id },
      update: { lastLoginAt: new Date() },
      create: {
        ...userData,
        passwordHash,
        emailVerified: true,
        role: UserRole.USER,
        netWorth: userData.id === '00000000-0000-0000-0000-000000000001' ? 8700000 :
                  userData.id === '00000000-0000-0000-0000-000000000002' ? 980000 :
                  userData.id === '00000000-0000-0000-0000-000000000003' ? 4520000 : 750000,
      },
    });
    console.log(`✅ User: ${user.name} (${user.email})`);

    // ─── Accounts ───────────────────────────────────────────────────────────
    await seedAccounts(user.id, userData.name);

    // ─── Investments ────────────────────────────────────────────────────────
    await seedInvestments(user.id, userData.name);

    // ─── Goals ──────────────────────────────────────────────────────────────
    await seedGoals(user.id, userData.name);

    // ─── Transactions ────────────────────────────────────────────────────────
    await seedTransactions(user.id);
  }

  // ─── Feature Flags ────────────────────────────────────────────────────────
  await prisma.featureFlag.upsert({
    where: { name: 'ai_chat' },
    update: {},
    create: { name: 'ai_chat', enabled: true, rolloutPct: 100, description: 'AI financial assistant' },
  });
  await prisma.featureFlag.upsert({
    where: { name: 'streaming_responses' },
    update: {},
    create: { name: 'streaming_responses', enabled: true, rolloutPct: 100, description: 'OpenAI streaming responses' },
  });
  await prisma.featureFlag.upsert({
    where: { name: 'account_aggregator' },
    update: {},
    create: { name: 'account_aggregator', enabled: false, rolloutPct: 0, description: 'Plaid/Yodlee account linking' },
  });

  console.log('\n✅ Feature flags created');
  console.log('\n🎉 Database seeded successfully!');
  console.log('\nDemo credentials (all use password: 1234):');
  console.log('  arjun@demo.com — Arjun Mehta (Aggressive, ₹87L NW)');
  console.log('  priya@demo.com — Priya Sharma (Balanced, ₹9.8L NW)');
  console.log('  ramesh@demo.com — Ramesh Kumar (Conservative, ₹45.2L NW)');
  console.log('  neha@demo.com — Neha Sharma (Balanced, ₹7.5L NW)');
}

async function seedAccounts(userId: string, name: string) {
  const isArjun = userId === '00000000-0000-0000-0000-000000000001';
  const isPriya = userId === '00000000-0000-0000-0000-000000000002';
  const isRamesh = userId === '00000000-0000-0000-0000-000000000003';

  const accounts = isArjun ? [
    { name: 'HDFC Current Account', type: 'CHECKING' as any, institution: 'HDFC Bank', balance: 700000 },
    { name: 'ICICI Savings', type: 'SAVINGS' as any, institution: 'ICICI Bank', balance: 350000 },
  ] : isPriya ? [
    { name: 'SBI Savings', type: 'SAVINGS' as any, institution: 'SBI', balance: 120000 },
    { name: 'HDFC Savings', type: 'SAVINGS' as any, institution: 'HDFC Bank', balance: 85000 },
  ] : isRamesh ? [
    { name: 'SBI Savings', type: 'SAVINGS' as any, institution: 'SBI', balance: 450000 },
    { name: 'HDFC Home Loan', type: 'LOAN' as any, institution: 'HDFC', balance: -1330000 },
  ] : [
    { name: 'Kotak Savings', type: 'SAVINGS' as any, institution: 'Kotak Mahindra', balance: 95000 },
  ];

  for (const acc of accounts) {
    await prisma.account.create({ data: { userId, ...acc, currency: 'INR', isActive: true } });
  }
}

async function seedInvestments(userId: string, name: string) {
  const isArjun = userId === '00000000-0000-0000-0000-000000000001';
  const isPriya = userId === '00000000-0000-0000-0000-000000000002';
  const isRamesh = userId === '00000000-0000-0000-0000-000000000003';

  const investments = isArjun ? [
    { name: 'Mirae Asset Large Cap', type: InvestmentType.EQUITY_MF, investedAmount: 1960000, currentValue: 1800000, gainLossPct: -8.2, sipAmount: 30000, sipActive: true },
    { name: 'Axis Small Cap Fund', type: InvestmentType.EQUITY_MF, investedAmount: 1370000, currentValue: 1200000, gainLossPct: -12.4, sipAmount: 20000, sipActive: true },
    { name: 'US Tech ETF', type: InvestmentType.ETF, investedAmount: 730000, currentValue: 900000, gainLossPct: 22.1, sipAmount: 15000, sipActive: true },
    { name: 'ICICI Value Discovery', type: InvestmentType.EQUITY_MF, investedAmount: 1247000, currentValue: 1300000, gainLossPct: 4.2, sipAmount: 15000, sipActive: true },
  ] : isPriya ? [
    { name: 'HDFC Mid Cap Fund', type: InvestmentType.EQUITY_MF, investedAmount: 105000, currentValue: 124000, gainLossPct: 18.4, sipAmount: 3000, sipActive: true },
    { name: 'Axis ELSS Tax Saver', type: InvestmentType.ELSS, investedAmount: 69000, currentValue: 78000, gainLossPct: 12.1 },
    { name: 'SBI Liquid Fund', type: InvestmentType.DEBT_MF, investedAmount: 46800, currentValue: 50000, gainLossPct: 6.8 },
    { name: 'NPS Tier I', type: InvestmentType.NPS, investedAmount: 182000, currentValue: 200000, gainLossPct: 9.3, sipAmount: 2000, sipActive: true },
    { name: 'Digital Gold', type: InvestmentType.GOLD, investedAmount: 41400, currentValue: 46000, gainLossPct: 11.2 },
  ] : isRamesh ? [
    { name: 'HDFC Balanced Advantage', type: InvestmentType.HYBRID_MF, investedAmount: 584000, currentValue: 650000, gainLossPct: 11.2, sipAmount: 20000, sipActive: true },
    { name: 'SBI Fixed Deposit', type: InvestmentType.FD, investedAmount: 500000, currentValue: 500000, gainLossPct: 7.2 },
    { name: 'PPF Account', type: InvestmentType.PPF, investedAmount: 450000, currentValue: 480000, gainLossPct: 7.1, sipAmount: 10000, sipActive: true },
    { name: 'NPS Tier I', type: InvestmentType.NPS, investedAmount: 200000, currentValue: 220000, gainLossPct: 9.8, sipAmount: 20000, sipActive: true },
  ] : [
    { name: 'SBI Blue Chip Fund', type: InvestmentType.EQUITY_MF, investedAmount: 120000, currentValue: 135000, gainLossPct: 12.5, sipAmount: 5000, sipActive: true },
    { name: 'ELSS Tax Saver', type: InvestmentType.ELSS, investedAmount: 90000, currentValue: 102000, gainLossPct: 13.3 },
  ];

  for (const inv of investments) {
    const gainLoss = inv.currentValue - inv.investedAmount;
    await prisma.investment.create({
      data: {
        userId,
        name: inv.name,
        type: inv.type,
        investedAmount: inv.investedAmount,
        currentValue: inv.currentValue,
        gainLoss,
        gainLossPct: inv.gainLossPct,
        sipAmount: (inv as any).sipAmount,
        sipActive: (inv as any).sipActive || false,
        sipFrequency: (inv as any).sipActive ? 'MONTHLY' : null,
        startDate: new Date('2021-01-01'),
      },
    });
  }
}

async function seedGoals(userId: string, name: string) {
  const isPriya = userId === '00000000-0000-0000-0000-000000000002';
  const isRamesh = userId === '00000000-0000-0000-0000-000000000003';
  const isArjun = userId === '00000000-0000-0000-0000-000000000001';

  const goals = isPriya ? [
    { title: 'Dream Home', category: GoalCategory.HOUSE, targetAmount: 1500000, currentAmount: 570000, monthlyContrib: 8000, deadline: new Date('2027-12-31'), progressPct: 38, onTrack: false },
    { title: 'Education Fund', category: GoalCategory.EDUCATION, targetAmount: 800000, currentAmount: 496000, monthlyContrib: 5000, deadline: new Date('2030-06-30'), progressPct: 62, onTrack: true },
    { title: 'Retirement', category: GoalCategory.RETIREMENT, targetAmount: 25000000, currentAmount: 200000, monthlyContrib: 3000, deadline: new Date('2058-01-01'), progressPct: 1, onTrack: true },
  ] : isRamesh ? [
    { title: 'Retirement Corpus', category: GoalCategory.RETIREMENT, targetAmount: 30000000, currentAmount: 4200000, monthlyContrib: 50000, deadline: new Date('2034-01-01'), progressPct: 14, onTrack: true },
    { title: "Son's Education", category: GoalCategory.EDUCATION, targetAmount: 2000000, currentAmount: 1200000, monthlyContrib: 15000, deadline: new Date('2028-06-30'), progressPct: 60, onTrack: true },
    { title: 'Vacation Home', category: GoalCategory.HOUSE, targetAmount: 5000000, currentAmount: 800000, monthlyContrib: 20000, deadline: new Date('2030-12-31'), progressPct: 16, onTrack: false },
  ] : isArjun ? [
    { title: 'Wealth Target ₹2Cr', category: GoalCategory.OTHER, targetAmount: 20000000, currentAmount: 8700000, monthlyContrib: 80000, deadline: new Date('2030-01-01'), progressPct: 44, onTrack: false },
    { title: 'Early Retirement', category: GoalCategory.RETIREMENT, targetAmount: 50000000, currentAmount: 8700000, monthlyContrib: 80000, deadline: new Date('2040-01-01'), progressPct: 17, onTrack: true },
  ] : [
    { title: 'Emergency Fund', category: GoalCategory.EMERGENCY_FUND, targetAmount: 300000, currentAmount: 95000, monthlyContrib: 10000, deadline: new Date('2025-12-31'), progressPct: 32, onTrack: true },
    { title: 'Wedding Fund', category: GoalCategory.WEDDING, targetAmount: 800000, currentAmount: 120000, monthlyContrib: 20000, deadline: new Date('2026-06-30'), progressPct: 15, onTrack: false },
  ];

  for (const goal of goals) {
    await prisma.goal.create({ data: { userId, status: 'ACTIVE', priority: 1, expectedReturn: 8, ...goal } });
  }
}

async function seedTransactions(userId: string) {
  const categories = [
    TransactionCategory.SALARY, TransactionCategory.FOOD, TransactionCategory.SHOPPING,
    TransactionCategory.UTILITIES, TransactionCategory.INVESTMENT, TransactionCategory.DINING,
    TransactionCategory.MEDICAL, TransactionCategory.TRANSPORT,
  ];

  const txns: any[] = [];
  const now = new Date();

  // 6 months of transactions
  for (let monthsBack = 0; monthsBack < 6; monthsBack++) {
    const date = new Date(now.getFullYear(), now.getMonth() - monthsBack, 1);

    // Salary credit
    txns.push({
      userId,
      type: TransactionType.CREDIT,
      amount: 80000 + Math.random() * 20000,
      category: TransactionCategory.SALARY,
      description: 'Salary Credit',
      date: new Date(date.getFullYear(), date.getMonth(), 1),
    });

    // SIP debit
    txns.push({
      userId,
      type: TransactionType.DEBIT,
      amount: 5000 + Math.random() * 10000,
      category: TransactionCategory.INVESTMENT,
      description: 'SIP Auto-debit',
      date: new Date(date.getFullYear(), date.getMonth(), 5),
      isSIP: true,
    });

    // Random expenses
    for (let i = 0; i < 8; i++) {
      const cat = categories[Math.floor(Math.random() * categories.length)];
      txns.push({
        userId,
        type: TransactionType.DEBIT,
        amount: 500 + Math.random() * 5000,
        category: cat,
        description: `${cat} expense`,
        date: new Date(date.getFullYear(), date.getMonth(), Math.ceil(Math.random() * 28)),
      });
    }
  }

  await prisma.transaction.createMany({ data: txns, skipDuplicates: true });
}

main()
  .catch((e) => { console.error('Seed error:', e); process.exit(1); })
  .finally(() => prisma.$disconnect());
