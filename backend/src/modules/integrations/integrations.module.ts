import { Module, Global } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  MarketDataProvider, MockMarketDataProvider, AlphaVantageProvider,
  AccountAggregatorProvider, MockAggregatorProvider,
} from './providers/market-data.provider';

@Global()
@Module({
  providers: [
    {
      provide: MarketDataProvider,
      inject: [ConfigService],
      useFactory: (config: ConfigService) => {
        const key = config.get<string>('market.alphaVantage');
        return key ? new AlphaVantageProvider(key) : new MockMarketDataProvider();
      },
    },
    {
      provide: AccountAggregatorProvider,
      inject: [ConfigService],
      useFactory: (config: ConfigService) => {
        // Future: return PlaidProvider when PLAID_CLIENT_ID is configured
        return new MockAggregatorProvider();
      },
    },
  ],
  exports: [MarketDataProvider, AccountAggregatorProvider],
})
export class IntegrationsModule {}
