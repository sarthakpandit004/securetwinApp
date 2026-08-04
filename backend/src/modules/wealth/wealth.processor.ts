import { Processor, Process } from '@nestjs/bull';
import { Job } from 'bull';
import { Logger } from '@nestjs/common';
import { WealthService } from './wealth.service';

@Processor('wealth')
export class WealthProcessor {
  private readonly logger = new Logger(WealthProcessor.name);

  constructor(private wealthService: WealthService) {}

  @Process('recalculate-health-score')
  async handleRecalculate(job: Job<{ userId: string }>) {
    const { userId } = job.data;
    try {
      await this.wealthService.analyzeWealth(userId);
      this.logger.debug(`Health score recalculated for user ${userId}`);
    } catch (error) {
      this.logger.error(`Failed to recalculate health score for ${userId}: ${error.message}`);
      throw error;
    }
  }
}
