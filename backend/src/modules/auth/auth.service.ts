import {
  Injectable, BadRequestException, UnauthorizedException,
  ConflictException, NotFoundException, Logger,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';
import { EventEmitter2 } from '@nestjs/event-emitter';
import * as bcrypt from 'bcryptjs';
import { v4 as uuidv4 } from 'uuid';
import * as dayjs from 'dayjs';
import { PrismaService } from '../../common/prisma/prisma.service';
import {
  RegisterDto, LoginDto, LegacyLoginDto, ForgotPasswordDto,
  ResetPasswordDto, ChangePasswordDto,
} from './dto/auth.dto';
import { RiskProfile, UserRole } from '@prisma/client';

// ─── Demo users for offline mode (mirrors original Login.js DEMO_USERS) ────
const DEMO_USERS = [
  { id: '00000000-0000-0000-0000-000000000001', email: 'arjun@demo.com', name: 'Arjun Mehta', password: '1234', username: 'arjun', legacyId: 1, riskProfile: RiskProfile.AGGRESSIVE },
  { id: '00000000-0000-0000-0000-000000000002', email: 'priya@demo.com', name: 'Priya Sharma', password: '1234', username: 'priya', legacyId: 2, riskProfile: RiskProfile.BALANCED },
  { id: '00000000-0000-0000-0000-000000000003', email: 'ramesh@demo.com', name: 'Ramesh Kumar', password: '1234', username: 'ramesh', legacyId: 3, riskProfile: RiskProfile.CONSERVATIVE },
  { id: '00000000-0000-0000-0000-000000000004', email: 'neha@demo.com', name: 'Neha Sharma', password: '1234', username: 'neha', legacyId: 4, riskProfile: RiskProfile.BALANCED },
];

@Injectable()
export class AuthService {
  private readonly logger = new Logger(AuthService.name);

  constructor(
    private prisma: PrismaService,
    private jwtService: JwtService,
    private config: ConfigService,
    private eventEmitter: EventEmitter2,
  ) {}

  // ─── Register ────────────────────────────────────────────────────────────
  async register(dto: RegisterDto) {
    const existing = await this.prisma.user.findUnique({ where: { email: dto.email } });
    if (existing) throw new ConflictException('Email already registered');

    const passwordHash = await bcrypt.hash(dto.password, this.config.get('app.bcryptRounds', 12));
    const emailVerifyToken = uuidv4();

    const user = await this.prisma.user.create({
      data: {
        email: dto.email,
        name: dto.name,
        phone: dto.phone,
        passwordHash,
        panNumber: dto.panNumber,
        occupation: dto.occupation,
        annualIncome: dto.annualIncome,
        riskProfile: dto.riskProfile || RiskProfile.BALANCED,
        emailVerifyToken,
        emailVerified: false,
      },
    });

    this.eventEmitter.emit('user.registered', { user, token: emailVerifyToken });
    this.logger.log(`User registered: ${user.email}`);

    // Seed default account + welcome goal so dashboard shows real (empty) data
    await this.seedNewUserDefaults(user.id, dto.name);

    const tokens = await this.generateTokens(user);
    await this.updateRefreshToken(user.id, tokens.refreshToken);
    await this.auditLog(user.id, 'USER_REGISTERED', 'user', user.id);

    return { user: this.sanitizeUser(user), ...tokens };
  }

  // ─── Login (standard) ────────────────────────────────────────────────────
  async login(dto: LoginDto, ip?: string) {
    const user = await this.prisma.user.findUnique({ where: { email: dto.email } });
    if (!user || !user.passwordHash) {
      throw new UnauthorizedException('Invalid credentials');
    }

    const passwordMatch = await bcrypt.compare(dto.password, user.passwordHash);
    if (!passwordMatch) throw new UnauthorizedException('Invalid credentials');

    await this.prisma.user.update({
      where: { id: user.id },
      data: { lastLoginAt: new Date() },
    });

    const tokens = await this.generateTokens(user);
    await this.updateRefreshToken(user.id, tokens.refreshToken);
    await this.auditLog(user.id, 'USER_LOGIN', 'user', user.id, null, { ip, deviceId: dto.deviceId });

    this.logger.log(`User logged in: ${user.email}`);
    return { user: this.sanitizeUser(user), ...tokens };
  }

  // ─── Legacy login (mirrors original /api/auth/login with userId field) ───
  async legacyLogin(dto: LegacyLoginDto, ip?: string) {
    // First try real DB users
    let user = null;

    if (dto.userId) {
      user = await this.prisma.user.findFirst({ where: { OR: [{ id: String(dto.userId) }] } });
      if (!user) {
        // Try demo user by legacyId
        const demo = DEMO_USERS.find((d) => d.legacyId === Number(dto.userId));
        if (demo && dto.password === demo.password) {
          return this.legacyDemoLogin(demo, ip, dto.deviceId);
        }
      }
    }

    if (dto.username) {
      const demo = DEMO_USERS.find(
        (d) => d.username === dto.username.toLowerCase() || d.email === dto.username.toLowerCase(),
      );
      if (demo && dto.password === demo.password) {
        user = await this.prisma.user.findUnique({ where: { id: demo.id } });
        if (!user) return this.legacyDemoLogin(demo, ip, dto.deviceId);
      }
    }

    if (!user) throw new UnauthorizedException('Invalid credentials');

    if (user.passwordHash) {
      const match = await bcrypt.compare(dto.password, user.passwordHash);
      if (!match) throw new UnauthorizedException('Invalid credentials');
    }

    await this.prisma.user.update({ where: { id: user.id }, data: { lastLoginAt: new Date() } });
    const tokens = await this.generateTokens(user);
    await this.updateRefreshToken(user.id, tokens.refreshToken);

    return {
      token: tokens.accessToken,
      refreshToken: tokens.refreshToken,
      user: { userId: user.id, name: user.name, email: user.email, role: user.role },
    };
  }

  private async legacyDemoLogin(demo: typeof DEMO_USERS[0], ip?: string, deviceId?: string) {
    // Upsert demo user
    const user = await this.prisma.user.upsert({
      where: { id: demo.id },
      update: { lastLoginAt: new Date() },
      create: {
        id: demo.id,
        email: demo.email,
        name: demo.name,
        passwordHash: await bcrypt.hash(demo.password, 10),
        emailVerified: true,
        riskProfile: demo.riskProfile,
        role: UserRole.USER,
      },
    });

    const tokens = await this.generateTokens(user);
    await this.updateRefreshToken(user.id, tokens.refreshToken);

    return {
      token: tokens.accessToken,
      refreshToken: tokens.refreshToken,
      user: { userId: demo.legacyId, name: demo.name, email: demo.email, role: user.role },
    };
  }

  // ─── Refresh Token ────────────────────────────────────────────────────────
  async refreshTokens(userId: string, refreshToken: string) {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user?.refreshTokenHash) throw new UnauthorizedException('Access denied');

    const isValid = await bcrypt.compare(refreshToken, user.refreshTokenHash);
    if (!isValid) throw new UnauthorizedException('Invalid refresh token');

    const tokens = await this.generateTokens(user);
    await this.updateRefreshToken(user.id, tokens.refreshToken);
    return tokens;
  }

  // ─── Logout ───────────────────────────────────────────────────────────────
  async logout(userId: string) {
    await this.prisma.user.update({
      where: { id: userId },
      data: { refreshTokenHash: null },
    });
    await this.auditLog(userId, 'USER_LOGOUT', 'user', userId);
    return { message: 'Logged out successfully' };
  }

  // ─── Email Verification ───────────────────────────────────────────────────
  async verifyEmail(token: string) {
    const user = await this.prisma.user.findFirst({ where: { emailVerifyToken: token } });
    if (!user) throw new BadRequestException('Invalid or expired verification token');

    await this.prisma.user.update({
      where: { id: user.id },
      data: { emailVerified: true, emailVerifyToken: null },
    });

    this.eventEmitter.emit('user.emailVerified', { user });
    return { message: 'Email verified successfully' };
  }

  // ─── Forgot Password ──────────────────────────────────────────────────────
  async forgotPassword(dto: ForgotPasswordDto) {
    const user = await this.prisma.user.findUnique({ where: { email: dto.email } });
    // Always return success to prevent email enumeration
    if (!user) return { message: 'If that email exists, a reset link was sent.' };

    const token = uuidv4();
    const expiry = dayjs().add(1, 'hour').toDate();

    await this.prisma.user.update({
      where: { id: user.id },
      data: { passwordResetToken: token, passwordResetExpiry: expiry },
    });

    this.eventEmitter.emit('user.passwordReset', { user, token });
    return { message: 'If that email exists, a reset link was sent.' };
  }

  // ─── Reset Password ───────────────────────────────────────────────────────
  async resetPassword(dto: ResetPasswordDto) {
    const user = await this.prisma.user.findFirst({
      where: {
        passwordResetToken: dto.token,
        passwordResetExpiry: { gt: new Date() },
      },
    });
    if (!user) throw new BadRequestException('Invalid or expired reset token');

    const passwordHash = await bcrypt.hash(dto.newPassword, this.config.get('app.bcryptRounds', 12));
    await this.prisma.user.update({
      where: { id: user.id },
      data: { passwordHash, passwordResetToken: null, passwordResetExpiry: null, refreshTokenHash: null },
    });

    await this.auditLog(user.id, 'PASSWORD_RESET', 'user', user.id);
    return { message: 'Password reset successfully. Please log in again.' };
  }

  // ─── Change Password ──────────────────────────────────────────────────────
  async changePassword(userId: string, dto: ChangePasswordDto) {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user?.passwordHash) throw new BadRequestException('No password set for this account');

    const isValid = await bcrypt.compare(dto.currentPassword, user.passwordHash);
    if (!isValid) throw new BadRequestException('Current password is incorrect');

    const passwordHash = await bcrypt.hash(dto.newPassword, this.config.get('app.bcryptRounds', 12));
    await this.prisma.user.update({
      where: { id: userId },
      data: { passwordHash, refreshTokenHash: null },
    });

    await this.auditLog(userId, 'PASSWORD_CHANGED', 'user', userId);
    return { message: 'Password changed successfully. Please log in again.' };
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────
  private async generateTokens(user: any) {
    const payload = { sub: user.id, email: user.email, role: user.role };

    const [accessToken, refreshToken] = await Promise.all([
      this.jwtService.signAsync(payload, {
        secret: this.config.get('jwt.accessSecret'),
        expiresIn: this.config.get('jwt.accessExpiresIn', '15m'),
      }),
      this.jwtService.signAsync(payload, {
        secret: this.config.get('jwt.refreshSecret'),
        expiresIn: this.config.get('jwt.refreshExpiresIn', '7d'),
      }),
    ]);

    return { accessToken, refreshToken };
  }

  private async updateRefreshToken(userId: string, refreshToken: string) {
    const hash = await bcrypt.hash(refreshToken, 10);
    await this.prisma.user.update({
      where: { id: userId },
      data: { refreshTokenHash: hash },
    });
  }

  private sanitizeUser(user: any) {
    const { passwordHash, refreshTokenHash, emailVerifyToken, passwordResetToken, ...safe } = user;
    return safe;
  }

  private async auditLog(
    userId: string, action: string, resource: string, resourceId: string,
    oldValue?: any, newValue?: any,
  ) {
    await this.prisma.auditLog.create({
      data: { userId, action, resource, resourceId, oldValue, newValue },
    }).catch(() => {}); // Non-fatal
  }

  // ─── Seed new user defaults ───────────────────────────────────────────────
  private async seedNewUserDefaults(userId: string, name: string) {
    try {
      // Default savings account
      await this.prisma.account.create({
        data: {
          userId,
          name: 'Primary Savings',
          type: 'SAVINGS',
          institution: 'My Bank',
          balance: 0,
          currency: 'INR',
          isActive: true,
        },
      });

      // Welcome goal
      await this.prisma.goal.create({
        data: {
          userId,
          title: 'Emergency Fund',
          category: 'EMERGENCY_FUND',
          targetAmount: 100000,
          currentAmount: 0,
          monthlyContrib: 5000,
          expectedReturn: 7,
          status: 'ACTIVE',
          priority: 1,
          progressPct: 0,
          onTrack: true,
          description: 'Build a 6-month emergency buffer',
        },
      });

      this.logger.log(`Seeded defaults for new user: ${name} (${userId})`);
    } catch (e) {
      this.logger.warn(`Could not seed defaults for ${userId}: ${e.message}`);
    }
  }

  // ─── Google OAuth ─────────────────────────────────────────────────────────
  async googleLogin(profile: any) {
    const { id: googleId, emails, displayName, photos } = profile;
    const email = emails[0].value;

    let user = await this.prisma.user.findFirst({
      where: { OR: [{ googleId }, { email }] },
    });

    if (!user) {
      user = await this.prisma.user.create({
        data: {
          email,
          name: displayName,
          googleId,
          avatarUrl: photos?.[0]?.value,
          emailVerified: true,
          riskProfile: RiskProfile.BALANCED,
        },
      });
      this.eventEmitter.emit('user.registered', { user, method: 'google' });
    } else if (!user.googleId) {
      user = await this.prisma.user.update({
        where: { id: user.id },
        data: { googleId, emailVerified: true },
      });
    }

    const tokens = await this.generateTokens(user);
    await this.updateRefreshToken(user.id, tokens.refreshToken);
    return { user: this.sanitizeUser(user), ...tokens };
  }

  // ─── Profile (mirrors /api/auth/profile) ─────────────────────────────────
  async getProfile(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true, email: true, name: true, phone: true, avatarUrl: true,
        role: true, kycStatus: true, riskProfile: true, preferredLanguage: true,
        darkMode: true, voiceEnabled: true, emailVerified: true,
        nightLockEnabled: true, nightLockStart: true, nightLockEnd: true,
        nomineeName: true, nomineePhone: true, nomineeRelation: true,
        isEmergencyHeirMode: true, healthScore: true, netWorth: true,
        annualIncome: true, occupation: true, createdAt: true, lastLoginAt: true,
      },
    });
    if (!user) throw new NotFoundException('User not found');
    return { user };
  }

  // ─── Settings ─────────────────────────────────────────────────────────────
  async updateNightLock(userId: string, enabled: boolean, start: string, end: string) {
    const user = await this.prisma.user.update({
      where: { id: userId },
      data: { nightLockEnabled: enabled, nightLockStart: start, nightLockEnd: end },
    });
    return { user: this.sanitizeUser(user) };
  }

  async updateNominee(userId: string, nominee: {
    name: string; phone: string; relation: string; isEmergencyHeir: boolean;
  }) {
    const user = await this.prisma.user.update({
      where: { id: userId },
      data: {
        nomineeName: nominee.name,
        nomineePhone: nominee.phone,
        nomineeRelation: nominee.relation,
        isEmergencyHeirMode: nominee.isEmergencyHeir,
      },
    });
    await this.auditLog(userId, 'NOMINEE_UPDATED', 'user', userId, null, nominee);
    return { message: 'Nominee settings updated', user: this.sanitizeUser(user) };
  }
}
