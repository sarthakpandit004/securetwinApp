import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../../common/prisma/prisma.service';
import { resolveUserId } from '../../common/utils/resolve-user-id';
import { RiskProfile } from '@prisma/client';

@Injectable()
export class UsersService {
  constructor(private prisma: PrismaService) {}

  async findById(rawId: string) {
    const id = resolveUserId(rawId);
    const user = await this.prisma.user.findUnique({
      where: { id },
      include: {
        accounts: true,
        goals: { where: { status: 'ACTIVE' } },
      },
    });
    if (!user) throw new NotFoundException('User not found');
    return user;
  }

  async getDashboard(rawId: string) {
    const id = resolveUserId(rawId);
    const user = await this.prisma.user.findUnique({
      where: { id },
      include: {
        accounts: { where: { isActive: true } },
        goals: { where: { status: 'ACTIVE' }, take: 5 },
        investments: true,
        transactions: { orderBy: { date: 'desc' }, take: 20 },
        notifications: { where: { isRead: false }, orderBy: { createdAt: 'desc' }, take: 5 },
      },
    });
    if (!user) throw new NotFoundException('User not found');

    const investmentAssets = user.investments.reduce((s, i) => s + (i.currentValue || 0), 0);
    const liquidAssets = user.accounts
      .filter((a) => !['CREDIT', 'LOAN'].includes(a.type))
      .reduce((s, a) => s + a.balance, 0);
    const totalAssets = liquidAssets + investmentAssets;
    const totalLiabilities = user.accounts
      .filter((a) => ['CREDIT', 'LOAN'].includes(a.type))
      .reduce((s, a) => s + Math.abs(a.balance), 0);

    return {
      user: {
        id: user.id,
        name: user.name,
        email: user.email,
        health_score: user.healthScore,
        riskProfile: user.riskProfile,
        role: user.role,
        netWorth: user.netWorth,
        isEmergencyHeirMode: user.isEmergencyHeirMode,
        nightLockEnabled: user.nightLockEnabled,
        nightLockStart: user.nightLockStart,
        nightLockEnd: user.nightLockEnd,
        nomineeName: user.nomineeName,
        nomineePhone: user.nomineePhone,
        nomineeRelation: user.nomineeRelation,
      },
      summary: {
        totalAssets,
        totalLiabilities,
        netWorth: totalAssets - totalLiabilities,
        investedAmount: user.investments.reduce((s, i) => s + i.investedAmount, 0),
        totalGainLoss: user.investments.reduce((s, i) => s + i.gainLoss, 0),
      },
      transactions: user.transactions,
      goals: user.goals,
      unreadNotifications: user.notifications.length,
    };
  }

  async updateProfile(rawId: string, data: any) {
    const id = resolveUserId(rawId);
    return this.prisma.user.update({
      where: { id },
      data: {
        name: data.name,
        phone: data.phone,
        occupation: data.occupation,
        annualIncome: data.annualIncome,
        riskProfile: data.riskProfile as RiskProfile,
        preferredLanguage: data.preferredLanguage,
        darkMode: data.darkMode,
        voiceEnabled: data.voiceEnabled,
      },
    });
  }

  async getAccountAggregator(rawId: string) {
    const id = resolveUserId(rawId);
    const accounts = await this.prisma.account.findMany({
      where: { userId: id, isLinked: true, isActive: true },
    });
    return {
      linked_accounts: accounts.map((a) => ({
        bank: a.institution || a.name,
        type: a.type,
        account: `****${a.accountNumber?.slice(-4) || '0000'}`,
        balance: a.balance,
      })),
    };
  }
}
