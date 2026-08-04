import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../../common/prisma/prisma.service';
import { resolveUserId } from '../../common/utils/resolve-user-id';
import { GoalStatus, GoalCategory } from '@prisma/client';

@Injectable()
export class GoalsService {
  constructor(private prisma: PrismaService) {}

  async getGoals(rawId: string) {
    const userId = resolveUserId(rawId);
    return this.prisma.goal.findMany({
      where: { userId },
      orderBy: [{ status: 'asc' }, { priority: 'asc' }, { createdAt: 'desc' }],
    });
  }

  async createGoal(rawId: string, data: any) {
    const userId = resolveUserId(rawId);
    return this.prisma.goal.create({
      data: {
        userId,
        title: data.title,
        targetAmount: data.targetAmount || 100000,
        deadline: data.deadline ? new Date(data.deadline) : null,
        category: (data.category || 'OTHER') as GoalCategory,
        monthlyContrib: data.monthlyContrib || 0,
        description: data.description,
      },
    });
  }

  async updateGoal(rawId: string, goalId: string, data: any) {
    const userId = resolveUserId(rawId);
    const goal = await this.prisma.goal.findFirst({ where: { id: goalId, userId } });
    if (!goal) throw new NotFoundException('Goal not found');

    const progressPct = data.currentAmount != null
      ? Math.min(100, Math.round((data.currentAmount / (data.targetAmount || goal.targetAmount)) * 100))
      : goal.progressPct;

    return this.prisma.goal.update({
      where: { id: goalId },
      data: {
        title: data.title,
        targetAmount: data.targetAmount,
        currentAmount: data.currentAmount,
        monthlyContrib: data.monthlyContrib,
        deadline: data.deadline ? new Date(data.deadline) : undefined,
        status: data.status as GoalStatus,
        progressPct,
        onTrack: data.onTrack,
      },
    });
  }

  async deleteGoal(rawId: string, goalId: string) {
    const userId = resolveUserId(rawId);
    const goal = await this.prisma.goal.findFirst({ where: { id: goalId, userId } });
    if (!goal) throw new NotFoundException('Goal not found');
    await this.prisma.goal.delete({ where: { id: goalId } });
    return { message: 'Goal deleted' };
  }

  async projectGoal(data: any) {
    const { current_savings = 0, monthly_contribution = 0, goal_amount = 0, expected_return_pct = 8, months_remaining = 120 } = data;
    const monthlyReturn = expected_return_pct / 100 / 12;
    let balance = current_savings;
    let months = 0;
    while (balance < goal_amount && months < months_remaining) {
      balance = balance * (1 + monthlyReturn) + monthly_contribution;
      months++;
    }
    return {
      projected_months: balance >= goal_amount ? months : null,
      projected_balance: Math.round(balance),
      shortfall: Math.max(0, Math.round(goal_amount - balance)),
      on_track: balance >= goal_amount,
    };
  }
}
