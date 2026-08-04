import {
  Controller, Get, Post, Delete, Param, Body, Query, UseGuards,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { TransactionsService } from './transactions.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';

@ApiTags('transactions')
@ApiBearerAuth('access-token')
@UseGuards(JwtAuthGuard)
@Controller('user')
export class TransactionsController {
  constructor(private svc: TransactionsService) {}

  @Get(':userId/transactions')
  @ApiOperation({ summary: 'Get transactions (mirrors original API)' })
  getTransactions(
    @Param('userId') userId: string,
    @Query('from') from?: string,
    @Query('to') to?: string,
    @Query('category') category?: string,
    @Query('limit') limit?: number,
  ) {
    return this.svc.getTransactions(userId, { from, to, category, limit });
  }

  @Post(':userId/transactions')
  @ApiOperation({ summary: 'Add a transaction' })
  addTransaction(@Param('userId') userId: string, @Body() body: any) {
    return this.svc.createTransaction(userId, body);
  }

  @Delete(':userId/transactions/:txId')
  @ApiOperation({ summary: 'Delete a transaction' })
  deleteTransaction(@Param('userId') userId: string, @Param('txId') txId: string) {
    return this.svc.deleteTransaction(userId, txId);
  }

  @Get(':userId/insights')
  @ApiOperation({ summary: 'Get spending insights' })
  getInsights(@Param('userId') userId: string) {
    return this.svc.getSpendingInsights(userId);
  }
}

// Separate controller for general /api/transactions
@ApiTags('transactions')
@ApiBearerAuth('access-token')
@UseGuards(JwtAuthGuard)
@Controller('transactions')
export class TransactionsPublicController {
  constructor(private svc: TransactionsService) {}

  @Get('cash-flow/:userId')
  @ApiOperation({ summary: 'Get cash flow analysis' })
  getCashFlow(@Param('userId') userId: string) {
    return this.svc.getCashFlow(userId);
  }
}
