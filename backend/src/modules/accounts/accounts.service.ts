import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../../common/prisma/prisma.service';
import { resolveUserId } from '../../common/utils/resolve-user-id';
import { AccountType } from '@prisma/client';

@Injectable()
export class AccountsService {
  constructor(private prisma: PrismaService) {}

  async getAccounts(rawId: string) {
    const userId = resolveUserId(rawId);
    return this.prisma.account.findMany({ where: { userId, isActive: true } });
  }

  async createAccount(rawId: string, data: any) {
    const userId = resolveUserId(rawId);
    return this.prisma.account.create({
      data: {
        userId, name: data.name, type: (data.type || 'SAVINGS') as AccountType,
        institution: data.institution, accountNumber: data.accountNumber,
        balance: data.balance || 0, currency: data.currency || 'INR',
        isLinked: data.isLinked || false, providerId: data.providerId, providerName: data.providerName,
      },
    });
  }

  async updateAccount(rawId: string, id: string, data: any) {
    const userId = resolveUserId(rawId);
    const account = await this.prisma.account.findFirst({ where: { id, userId } });
    if (!account) throw new NotFoundException('Account not found');
    return this.prisma.account.update({ where: { id }, data });
  }

  async deleteAccount(rawId: string, id: string) {
    const userId = resolveUserId(rawId);
    const account = await this.prisma.account.findFirst({ where: { id, userId } });
    if (!account) throw new NotFoundException('Account not found');
    await this.prisma.account.update({ where: { id }, data: { isActive: false } });
    return { message: 'Account deactivated' };
  }

  async getNetWorth(rawId: string) {
    const userId = resolveUserId(rawId);
    const accounts = await this.getAccounts(rawId);
    const invs = await this.prisma.investment.findMany({ where: { userId } });
    const assets = accounts.filter((a) => !['CREDIT', 'LOAN'].includes(a.type)).reduce((s, a) => s + a.balance, 0)
      + invs.reduce((s, i) => s + i.currentValue, 0);
    const liabilities = accounts.filter((a) => ['CREDIT', 'LOAN'].includes(a.type)).reduce((s, a) => s + Math.abs(a.balance), 0);
    return { assets, liabilities, netWorth: assets - liabilities, accounts: accounts.map((a) => ({ ...a, accountNumber: a.accountNumber ? `****${a.accountNumber.slice(-4)}` : null })) };
  }
}
