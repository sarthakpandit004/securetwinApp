import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../../common/prisma/prisma.service';
import { resolveUserId } from '../../common/utils/resolve-user-id';
import { InvestmentType } from '@prisma/client';

@Injectable()
export class InvestmentsService {
  constructor(private prisma: PrismaService) {}

  async getInvestments(rawId: string) {
    const userId = resolveUserId(rawId);
    return this.prisma.investment.findMany({ where: { userId }, orderBy: { currentValue: 'desc' } });
  }

  async createInvestment(rawId: string, data: any) {
    const userId = resolveUserId(rawId);
    const gainLoss = (data.currentValue || 0) - (data.investedAmount || 0);
    const gainLossPct = data.investedAmount ? (gainLoss / data.investedAmount) * 100 : 0;
    return this.prisma.investment.create({
      data: {
        userId,
        name: data.name,
        type: (data.type || 'OTHER') as InvestmentType,
        ticker: data.ticker,
        isin: data.isin,
        units: data.units,
        purchasePrice: data.purchasePrice,
        currentPrice: data.currentPrice,
        investedAmount: data.investedAmount || 0,
        currentValue: data.currentValue || 0,
        gainLoss,
        gainLossPct,
        sipAmount: data.sipAmount,
        sipFrequency: data.sipFrequency,
        sipDate: data.sipDate,
        sipActive: data.sipActive || false,
        startDate: data.startDate ? new Date(data.startDate) : null,
        maturityDate: data.maturityDate ? new Date(data.maturityDate) : null,
      },
    });
  }

  async updateInvestment(rawId: string, id: string, data: any) {
    const userId = resolveUserId(rawId);
    const inv = await this.prisma.investment.findFirst({ where: { id, userId } });
    if (!inv) throw new NotFoundException('Investment not found');
    const investedAmount = data.investedAmount ?? inv.investedAmount;
    const currentValue = data.currentValue ?? inv.currentValue;
    const gainLoss = currentValue - investedAmount;
    const gainLossPct = investedAmount ? (gainLoss / investedAmount) * 100 : 0;
    return this.prisma.investment.update({ where: { id }, data: { ...data, gainLoss, gainLossPct } });
  }

  async deleteInvestment(rawId: string, id: string) {
    const userId = resolveUserId(rawId);
    const inv = await this.prisma.investment.findFirst({ where: { id, userId } });
    if (!inv) throw new NotFoundException('Investment not found');
    await this.prisma.investment.delete({ where: { id } });
    return { message: 'Investment deleted' };
  }

  async getPortfolioHistory(rawId: string) {
    const userId = resolveUserId(rawId);
    const investments = await this.prisma.investment.findMany({ where: { userId }, orderBy: { currentValue: 'desc' } });

    const totalInvested = investments.reduce((s, i) => s + i.investedAmount, 0);
    const totalCurrent = investments.reduce((s, i) => s + i.currentValue, 0);

    const holdings = investments.map((inv) => ({
      id: inv.name.slice(0, 2).toUpperCase(),
      name: inv.name,
      code: inv.isin || inv.ticker || '',
      type: inv.type,
      value: `₹${inv.currentValue.toLocaleString('en-IN')}`,
      return: `${inv.gainLossPct >= 0 ? '+' : ''}${inv.gainLossPct.toFixed(1)}%`,
      status: inv.gainLossPct > 5 ? 'OPTIMIZED' : inv.gainLossPct < 0 ? 'UNDERWEIGHT' : 'STABLE',
      statusClass: inv.gainLossPct > 5 ? 'blue' : inv.gainLossPct < 0 ? 'orange' : 'gray',
    }));

    // Build a 7-month relative chart from current value
    const months = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL'];
    const growthRates = [0.78, 0.82, 0.87, 0.90, 0.93, 0.96, 1.0];
    const chartData = months.map((month, i) => ({
      month,
      height: `${Math.round(growthRates[i] * 85)}%`,
    }));

    return {
      chartData,
      holdings,
      totalAssets: `₹${totalCurrent.toLocaleString('en-IN')}`,
      totalInvested,
      totalCurrent,
    };
  }
}
