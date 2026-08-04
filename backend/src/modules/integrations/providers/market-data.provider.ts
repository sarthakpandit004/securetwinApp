/**
 * Abstract Market Data Provider Interface.
 * Implementations swap between Alpha Vantage, Yahoo Finance, etc.
 * following the Open/Closed Principle.
 */

export interface MarketQuote {
  symbol: string;
  name: string;
  price: number;
  change: number;
  changePct: number;
  volume?: number;
  marketCap?: number;
  timestamp: Date;
}

export abstract class MarketDataProvider {
  abstract getQuote(symbol: string): Promise<MarketQuote>;
  abstract getBatchQuotes(symbols: string[]): Promise<MarketQuote[]>;
  abstract getHistoricalData(symbol: string, from: Date, to: Date): Promise<Array<{ date: Date; close: number }>>;
  abstract searchSymbol(query: string): Promise<Array<{ symbol: string; name: string; type: string }>>;
}

// ─── Mock Provider (used when no real API key is set) ─────────────────────

export class MockMarketDataProvider extends MarketDataProvider {
  private readonly mockData: Record<string, Partial<MarketQuote>> = {
    'NIFTY50': { name: 'Nifty 50 Index', price: 24180, change: 180, changePct: 0.75 },
    'HDFCBANK': { name: 'HDFC Bank', price: 1620, change: 22, changePct: 1.37 },
    'RELIANCE': { name: 'Reliance Industries', price: 2850, change: 88, changePct: 3.19 },
    'TCS': { name: 'Tata Consultancy Services', price: 4120, change: 12, changePct: 0.29 },
    'INFY': { name: 'Infosys', price: 1890, change: -11, changePct: -0.58 },
    'GOLDBEES': { name: 'Gold BeES ETF', price: 76, change: 0.7, changePct: 0.93 },
    'SUNPHARMA': { name: 'Sun Pharmaceutical', price: 1540, change: 16, changePct: 1.05 },
  };

  async getQuote(symbol: string): Promise<MarketQuote> {
    const mock = this.mockData[symbol] || { name: symbol, price: 100, change: 1, changePct: 1 };
    return { symbol, timestamp: new Date(), ...mock } as MarketQuote;
  }

  async getBatchQuotes(symbols: string[]): Promise<MarketQuote[]> {
    return Promise.all(symbols.map((s) => this.getQuote(s)));
  }

  async getHistoricalData(symbol: string, from: Date, to: Date): Promise<Array<{ date: Date; close: number }>> {
    const days = Math.ceil((to.getTime() - from.getTime()) / (1000 * 60 * 60 * 24));
    const basePrice = this.mockData[symbol]?.price || 100;
    const data: Array<{ date: Date; close: number }> = [];
    for (let i = 0; i < days; i++) {
      const date = new Date(from.getTime() + i * 24 * 60 * 60 * 1000);
      const noise = (Math.random() - 0.5) * basePrice * 0.02;
      data.push({ date, close: Math.round((basePrice + noise) * 100) / 100 });
    }
    return data;
  }

  async searchSymbol(query: string) {
    return Object.entries(this.mockData)
      .filter(([sym, d]) => sym.includes(query.toUpperCase()) || d.name?.toLowerCase().includes(query.toLowerCase()))
      .map(([symbol, d]) => ({ symbol, name: d.name || symbol, type: 'Equity' }));
  }
}

// ─── Alpha Vantage Provider ────────────────────────────────────────────────

export class AlphaVantageProvider extends MarketDataProvider {
  constructor(private apiKey: string) { super(); }

  async getQuote(symbol: string): Promise<MarketQuote> {
    // Would call: https://www.alphavantage.co/query?function=GLOBAL_QUOTE&symbol=...
    throw new Error('Alpha Vantage provider not yet implemented — configure ALPHA_VANTAGE_API_KEY');
  }

  async getBatchQuotes(symbols: string[]): Promise<MarketQuote[]> {
    return Promise.all(symbols.map((s) => this.getQuote(s)));
  }

  async getHistoricalData(symbol: string, from: Date, to: Date): Promise<Array<{ date: Date; close: number }>> {
    throw new Error('Alpha Vantage historical data not yet implemented');
  }

  async searchSymbol(query: string): Promise<Array<{ symbol: string; name: string; type: string }>> {
    throw new Error('Alpha Vantage symbol search not yet implemented');
  }
}

// ─── Plaid Provider Interface ──────────────────────────────────────────────

export abstract class AccountAggregatorProvider {
  abstract linkAccount(userId: string, institutionId: string): Promise<{ linkToken: string }>;
  abstract getAccounts(userId: string, accessToken: string): Promise<any[]>;
  abstract getTransactions(userId: string, accessToken: string, from: Date, to: Date): Promise<any[]>;
}

export class MockAggregatorProvider extends AccountAggregatorProvider {
  async linkAccount(userId: string, institutionId: string) {
    return { linkToken: `mock-link-token-${userId}` };
  }
  async getAccounts(userId: string, accessToken: string) {
    return [
      { bank: 'HDFC Bank', type: 'SAVINGS', account: '****1234', balance: 125000 },
      { bank: 'ICICI Bank', type: 'SAVINGS', account: '****5678', balance: 45000 },
    ];
  }
  async getTransactions(userId: string, accessToken: string, from: Date, to: Date) {
    return [];
  }
}
