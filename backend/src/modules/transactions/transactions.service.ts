import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../../common/prisma/prisma.service';
import { resolveUserId } from '../../common/utils/resolve-user-id';
import { TransactionType, TransactionCategory } from '@prisma/client';
import * as dayjs from 'dayjs';

@Injectable()
export class TransactionsService {
  constructor(private prisma: PrismaService) {}

  async getTransactions(rawId: string, filters?: any) {
    const userId = resolveUserId(rawId);
    const where: any = { userId };
    if (filters?.from || filters?.to) {
      where.date = {};
      if (filters.from) where.date.gte = new Date(filters.from);
      if (filters.to) where.date.lte = new Date(filters.to);
    }
    if (filters?.category) where.category = filters.category;
    if (filters?.type) where.type = filters.type;
    return this.prisma.transaction.findMany({
      where, orderBy: { date: 'desc' }, take: filters?.limit || 50,
      include: { account: { select: { name: true, type: true } } },
    });
  }

  async createTransaction(rawId: string, data: any) {
    const userId = resolveUserId(rawId);
    return this.prisma.transaction.create({
      data: {
        userId, type: data.type as TransactionType, amount: data.amount,
        category: (data.category || 'OTHER') as TransactionCategory,
        description: data.description, merchant: data.merchant,
        date: data.date ? new Date(data.date) : new Date(),
        accountId: data.accountId,
      },
    });
  }

  async deleteTransaction(rawId: string, id: string) {
    const userId = resolveUserId(rawId);
    const tx = await this.prisma.transaction.findFirst({ where: { id, userId } });
    if (!tx) throw new NotFoundException('Transaction not found');
    await this.prisma.transaction.delete({ where: { id } });
    return { message: 'Transaction deleted' };
  }

  async getSpendingInsights(rawId: string) {
    const userId = resolveUserId(rawId);
    const thirtyDaysAgo = dayjs().subtract(30, 'day').toDate();
    const transactions = await this.prisma.transaction.findMany({
      where: { userId, date: { gte: thirtyDaysAgo }, type: 'DEBIT' },
    });
    const byCategory: Record<string, number> = {};
    transactions.forEach((tx) => { byCategory[tx.category] = (byCategory[tx.category] || 0) + tx.amount; });
    const totalSpend = Object.values(byCategory).reduce((s, v) => s + v, 0);
    const categories = Object.entries(byCategory).sort(([, a], [, b]) => b - a)
      .map(([category, amount]) => ({ category, amount, percentage: totalSpend > 0 ? Math.round((amount / totalSpend) * 100) : 0 }));

    const sixMonthsAgo = dayjs().subtract(6, 'month').startOf('month').toDate();
    const allTxs = await this.prisma.transaction.findMany({ where: { userId, date: { gte: sixMonthsAgo } } });
    const monthlyTrend: Record<string, { income: number; expense: number }> = {};
    allTxs.forEach((tx) => {
      const key = dayjs(tx.date).format('YYYY-MM');
      if (!monthlyTrend[key]) monthlyTrend[key] = { income: 0, expense: 0 };
      if (tx.type === 'CREDIT') monthlyTrend[key].income += tx.amount;
      else monthlyTrend[key].expense += tx.amount;
    });
    return {
      totalSpend, categories,
      monthlyTrend: Object.entries(monthlyTrend).sort(([a], [b]) => a.localeCompare(b))
        .map(([month, data]) => ({ month, ...data, savings: data.income - data.expense })),
    };
  }

  async getCashFlow(rawId: string) {
    const txs = await this.getTransactions(rawId, { limit: 200 });
    const income = txs.filter((t) => t.type === 'CREDIT').reduce((s, t) => s + t.amount, 0);
    const expense = txs.filter((t) => t.type === 'DEBIT').reduce((s, t) => s + t.amount, 0);
    return { income, expense, netFlow: income - expense, transactions: txs.slice(0, 20) };
  }
}
