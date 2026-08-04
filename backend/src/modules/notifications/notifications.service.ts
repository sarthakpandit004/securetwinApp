import { Injectable, Logger } from '@nestjs/common';
import { OnEvent } from '@nestjs/event-emitter';
import { Cron, CronExpression } from '@nestjs/schedule';
import { ConfigService } from '@nestjs/config';
import * as nodemailer from 'nodemailer';
import { PrismaService } from '../../common/prisma/prisma.service';
import { NotificationType } from '@prisma/client';

@Injectable()
export class NotificationsService {
  private readonly logger = new Logger(NotificationsService.name);
  private transporter: nodemailer.Transporter | null = null;

  constructor(
    private prisma: PrismaService,
    private config: ConfigService,
  ) {
    const smtpUser = config.get('email.user');
    const smtpPass = config.get('email.pass');
    if (smtpUser && smtpPass) {
      this.transporter = nodemailer.createTransport({
        host: config.get('email.host'),
        port: config.get('email.port'),
        secure: config.get('email.port') === 465,
        auth: { user: smtpUser, pass: smtpPass },
      });
      this.logger.log('Email transport configured');
    }
  }

  // ─── Create notification ──────────────────────────────────────────────────
  async create(userId: string, data: {
    type: NotificationType;
    title: string;
    body: string;
    data?: any;
  }) {
    return this.prisma.notification.create({
      data: { userId, ...data },
    });
  }

  // ─── Get notifications ────────────────────────────────────────────────────
  async getUserNotifications(userId: string, unreadOnly = false) {
    return this.prisma.notification.findMany({
      where: { userId, ...(unreadOnly ? { isRead: false } : {}) },
      orderBy: { createdAt: 'desc' },
      take: 50,
    });
  }

  async markAsRead(userId: string, notificationId?: string) {
    if (notificationId) {
      return this.prisma.notification.update({
        where: { id: notificationId },
        data: { isRead: true, readAt: new Date() },
      });
    }
    // Mark all as read
    return this.prisma.notification.updateMany({
      where: { userId, isRead: false },
      data: { isRead: true, readAt: new Date() },
    });
  }

  // ─── Email notification ───────────────────────────────────────────────────
  async sendEmail(to: string, subject: string, html: string) {
    if (!this.transporter) {
      this.logger.warn('Email transport not configured — skipping email send');
      return;
    }
    try {
      await this.transporter.sendMail({
        from: this.config.get('email.from'),
        to,
        subject,
        html,
      });
      this.logger.log(`Email sent to ${to}`);
    } catch (error) {
      this.logger.error(`Email send failed: ${error.message}`);
    }
  }

  // ─── Event listeners ──────────────────────────────────────────────────────
  @OnEvent('user.registered')
  async handleUserRegistered(payload: { user: any; token?: string; method?: string }) {
    const { user, token } = payload;
    await this.create(user.id, {
      type: NotificationType.SYSTEM,
      title: 'Welcome to SecureWealth Twin! 🎉',
      body: `Hi ${user.name}, your account has been created. Start by adding your investments and goals.`,
    });

    if (token) {
      await this.sendEmail(
        user.email,
        'Welcome to SecureWealth Twin — Verify Your Email',
        `<h2>Hi ${user.name}!</h2><p>Click to verify: <a href="${this.config.get('app.frontendUrl')}/verify-email?token=${token}">Verify Email</a></p>`,
      );
    }
  }

  @OnEvent('user.passwordReset')
  async handlePasswordReset(payload: { user: any; token: string }) {
    await this.sendEmail(
      payload.user.email,
      'SecureWealth Twin — Password Reset Request',
      `<h2>Password Reset</h2><p>Click to reset: <a href="${this.config.get('app.frontendUrl')}/reset-password?token=${payload.token}">Reset Password</a></p><p>This link expires in 1 hour.</p>`,
    );
  }

  // ─── Scheduled: goal reminders ────────────────────────────────────────────
  @Cron(CronExpression.EVERY_WEEK)
  async sendGoalReminders() {
    const users = await this.prisma.user.findMany({
      include: { goals: { where: { status: 'ACTIVE', onTrack: false } } },
    });

    for (const user of users) {
      if (user.goals.length === 0) continue;
      const offTrack = user.goals[0];
      await this.create(user.id, {
        type: NotificationType.GOAL_PROGRESS,
        title: `Goal Alert: ${offTrack.title}`,
        body: `Your "${offTrack.title}" goal is at ${offTrack.progressPct}% and needs attention. Increase your monthly contribution to stay on track.`,
        data: { goalId: offTrack.id },
      });
    }
    this.logger.log('Goal reminder notifications sent');
  }

  // ─── Budget alerts ────────────────────────────────────────────────────────
  async checkBudgetAlerts(userId: string) {
    const budgets = await this.prisma.budget.findMany({ where: { userId } });
    for (const budget of budgets) {
      const ratio = budget.spent / budget.monthlyLimit;
      if (ratio >= 0.9) {
        await this.create(userId, {
          type: NotificationType.BUDGET_ALERT,
          title: `Budget Alert: ${budget.category}`,
          body: `You've used ${Math.round(ratio * 100)}% of your ₹${budget.monthlyLimit.toLocaleString('en-IN')} ${budget.category} budget.`,
        });
      }
    }
  }
}
