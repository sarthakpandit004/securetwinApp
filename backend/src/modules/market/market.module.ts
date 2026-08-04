import { Module } from '@nestjs/common';

// Market module is served by WealthController (/market/summary)
// and the integrations module handles the actual provider.
// This stub satisfies the AppModule import.
@Module({})
export class MarketModule {}
