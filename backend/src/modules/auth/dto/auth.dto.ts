import {
  IsEmail, IsString, MinLength, IsOptional, IsEnum, IsNotEmpty,
} from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { RiskProfile } from '@prisma/client';

export class RegisterDto {
  @ApiProperty({ example: 'Priya Sharma' })
  @IsString() @IsNotEmpty()
  name: string;

  @ApiProperty({ example: 'priya@example.com' })
  @IsEmail()
  email: string;

  @ApiProperty({ example: '+919876543210' })
  @IsOptional() @IsString()
  phone?: string;

  @ApiProperty({ example: 'MySecurePass@123', minLength: 8 })
  @IsString() @MinLength(8)
  password: string;

  @ApiPropertyOptional({ example: 'ABCDE1234F' })
  @IsOptional() @IsString()
  panNumber?: string;

  @ApiPropertyOptional({ example: 'Salaried' })
  @IsOptional() @IsString()
  occupation?: string;

  @ApiPropertyOptional({ example: 1200000 })
  @IsOptional()
  annualIncome?: number;

  @ApiPropertyOptional({ enum: RiskProfile })
  @IsOptional() @IsEnum(RiskProfile)
  riskProfile?: RiskProfile;
}

export class LoginDto {
  @ApiProperty({ example: 'priya@example.com' })
  @IsEmail()
  email: string;

  @ApiProperty({ example: 'MySecurePass@123' })
  @IsString() @IsNotEmpty()
  password: string;

  @ApiPropertyOptional({ example: 'ios-device-uuid-123' })
  @IsOptional() @IsString()
  deviceId?: string;
}

export class RefreshTokenDto {
  @ApiProperty()
  @IsString() @IsNotEmpty()
  refreshToken: string;
}

export class ForgotPasswordDto {
  @ApiProperty({ example: 'priya@example.com' })
  @IsEmail()
  email: string;
}

export class ResetPasswordDto {
  @ApiProperty()
  @IsString() @IsNotEmpty()
  token: string;

  @ApiProperty({ minLength: 8 })
  @IsString() @MinLength(8)
  newPassword: string;
}

export class VerifyEmailDto {
  @ApiProperty()
  @IsString() @IsNotEmpty()
  token: string;
}

export class ChangePasswordDto {
  @ApiProperty()
  @IsString() @IsNotEmpty()
  currentPassword: string;

  @ApiProperty({ minLength: 8 })
  @IsString() @MinLength(8)
  newPassword: string;
}

// Legacy demo-mode login (mirrors original /api/auth/login)
export class LegacyLoginDto {
  @ApiPropertyOptional({ description: 'User ID (legacy)' })
  @IsOptional()
  userId?: number;

  @ApiPropertyOptional({ description: 'Username (legacy)' })
  @IsOptional() @IsString()
  username?: string;

  @ApiProperty()
  @IsString()
  password: string;

  @ApiPropertyOptional()
  @IsOptional() @IsString()
  deviceId?: string;
}
