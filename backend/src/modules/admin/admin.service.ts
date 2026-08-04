import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../common/prisma/prisma.service';
import * as dayjs from 'dayjs';

@Injectable()
export class AdminService {
  constructor(private prisma: PrismaService) {}

  async getSystemStats() {
    const [
      totalUsers, activeUsers, totalSessions, totalTransactions,
      totalInvestments, fraudEvents, pendingKyc,
    ] = await Promise.all([
      this.prisma.user.count(),
      this.prisma.user.count({ where: { lastLoginAt: { gte: dayjs().subtract(30, 'day').toDate() } } }),
      this.prisma.chatSession.count(),
      this.prisma.transaction.count(),
      this.prisma.investment.count(),
      this.prisma.fraudEvent.count({ where: { decision: { in: ['BLOCK', 'HONEYPOT_TRIGGERED'] } } }),
      this.prisma.user.count({ where: { kycStatus: 'PENDING' } }),
    ]);

    return { totalUsers, activeUsers, totalSessions, totalTransactions, totalInvestments, fraudEvents, pendingKyc };
  }

  async getUsers(page = 1, limit = 20, search?: string) {
    const skip = (page - 1) * limit;
    const where = search
      ? { OR: [{ name: { contains: search, mode: 'insensitive' as any } }, { email: { contains: search, mode: 'insensitive' as any } }] }
      : {};
    const [users, total] = await Promise.all([
      this.prisma.user.findMany({
        where,
        skip,
        take: limit,
        select: { id: true, name: true, email: true, role: true, kycStatus: true, healthScore: true, lastLoginAt: true, createdAt: true },
        orderBy: { createdAt: 'desc' },
      }),
      this.prisma.user.count({ where }),
    ]);
    return { users, total, page, limit, pages: Math.ceil(total / limit) };
  }

  async getAuditLogs(page = 1, limit = 50) {
    const skip = (page - 1) * limit;
    const [logs, total] = await Promise.all([
      this.prisma.auditLog.findMany({
        skip, take: limit,
        orderBy: { createdAt: 'desc' },
        include: { user: { select: { name: true, email: true } } },
      }),
      this.prisma.auditLog.count(),
    ]);
    return { logs, total };
  }

  async getAiMetrics() {
    const [totalMessages, totalSessions, avgTokens] = await Promise.all([
      this.prisma.chatMessage.count(),
      this.prisma.chatSession.count(),
      this.prisma.chatSession.aggregate({ _avg: { totalTokens: true } }),
    ]);
    const byModel = await this.prisma.chatMessage.groupBy({ by: ['model'], _count: { _all: true } });
    return { totalMessages, totalSessions, avgTokensPerSession: avgTokens._avg.totalTokens, byModel };
  }

  async getFeatureFlags() {
    return this.prisma.featureFlag.findMany({ orderBy: { name: 'asc' } });
  }

  async upsertFeatureFlag(name: string, enabled: boolean, rolloutPct = 0, description?: string) {
    return this.prisma.featureFlag.upsert({
      where: { name },
      create: { name, enabled, rolloutPct, description },
      update: { enabled, rolloutPct },
    });
  }

  async getFraudSummary() {
    const [total, blocked, warned, honeypots] = await Promise.all([
      this.prisma.fraudEvent.count(),
      this.prisma.fraudEvent.count({ where: { decision: 'BLOCK' } }),
      this.prisma.fraudEvent.count({ where: { decision: 'WARN' } }),
      this.prisma.fraudEvent.count({ where: { decision: 'HONEYPOT_TRIGGERED' } }),
    ]);
    const recent = await this.prisma.fraudEvent.findMany({ orderBy: { timestamp: 'desc' }, take: 20 });
    return { total, blocked, warned, honeypots, allowed: total - blocked - warned - honeypots, recent };
  }
}
