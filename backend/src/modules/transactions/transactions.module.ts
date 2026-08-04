import { Module } from '@nestjs/common';
import { TransactionsController, TransactionsPublicController } from './transactions.controller';
import { TransactionsService } from './transactions.service';

@Module({
  controllers: [TransactionsController, TransactionsPublicController],
  providers: [TransactionsService],
  exports: [TransactionsService],
})
export class TransactionsModule {}
