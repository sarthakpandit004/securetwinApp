import { Module } from '@nestjs/common';
import { BullModule } from '@nestjs/bull';
import { WealthController } from './wealth.controller';
import { WealthService } from './wealth.service';
import { WealthProcessor } from './wealth.processor';

@Module({
  imports: [
    BullModule.registerQueue({ name: 'wealth' }),
  ],
  controllers: [WealthController],
  providers: [WealthService, WealthProcessor],
  exports: [WealthService],
})
export class WealthModule {}
