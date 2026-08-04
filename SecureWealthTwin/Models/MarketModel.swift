import Foundation

// MARK: - Market Data (mirrors MARKET, MOCK_NEWS, MOCK_TICKER, MOCK_TRENDING from Dashboard.js)

struct MarketTickerItem: Identifiable {
    let id: String
    let label: String
    let val: String
    let up: Bool
}

enum MockMarketData {
    static var market = MarketData()

    static let ticker: [MarketTickerItem] = [
        MarketTickerItem(id: "1", label: "HDFCBANK", val: "+1.4%", up: true),
        MarketTickerItem(id: "2", label: "NIFTY 50", val: "22,456", up: true),
        MarketTickerItem(id: "3", label: "GOLDBEES", val: "+0.9%", up: true),
        MarketTickerItem(id: "4", label: "RELIANCE", val: "+3.2%", up: true),
        MarketTickerItem(id: "5", label: "RBI Repo", val: "6.5%", up: false),
        MarketTickerItem(id: "6", label: "INFY", val: "-0.6%", up: false),
        MarketTickerItem(id: "7", label: "CPI Inflation", val: "5.8%", up: false),
        MarketTickerItem(id: "8", label: "TCS", val: "+0.3%", up: true),
        MarketTickerItem(id: "9", label: "SUNPHARMA", val: "+1.1%", up: true),
        MarketTickerItem(id: "10", label: "Gold ₹/10g", val: "₹76,450", up: true),
    ]

    static let news: [NewsArticle] = [
        NewsArticle(category: "MARKET", headline: "Nifty 50 hits all-time high as FII inflows surge ₹12,400 Cr this week", time: "2h ago", impact: "positive", tag: "Bullish", source: nil),
        NewsArticle(category: "RBI", headline: "RBI keeps repo rate at 6.5% for 7th consecutive meeting — EMIs unchanged", time: "5h ago", impact: "neutral", tag: "Neutral", source: nil),
        NewsArticle(category: "GOLD", headline: "Gold surges to ₹76,450/10g on global uncertainty — analysts target ₹82,000", time: "8h ago", impact: "positive", tag: "Watch", source: nil),
        NewsArticle(category: "TAX", headline: "SEBI tightens F&O rules: new margin requirements from Nov 1 — review your positions", time: "1d ago", impact: "negative", tag: "Action needed", source: nil),
        NewsArticle(category: "SIP", headline: "Mutual fund SIP inflows cross ₹21,000 Cr milestone for third straight month", time: "1d ago", impact: "positive", tag: "Bullish", source: nil),
        NewsArticle(category: "BUDGET", headline: "Finance Ministry hints at higher 80C limit in upcoming Union Budget 2026", time: "2d ago", impact: "positive", tag: "Opportunity", source: nil),
    ]
}

struct TrendingStock: Identifiable {
    let id: String
    let symbol: String
    let name: String
    let changePct: Double
    let sector: String
    let inPortfolio: Bool
}

enum MockTrendingStocks {
    static let all: [TrendingStock] = [
        TrendingStock(id: "1", symbol: "RELIANCE", name: "Reliance Industries", changePct: 3.2, sector: "Energy", inPortfolio: true),
        TrendingStock(id: "2", symbol: "GOLDBEES", name: "Gold BeES ETF", changePct: 0.9, sector: "Gold", inPortfolio: true),
        TrendingStock(id: "3", symbol: "HDFCBANK", name: "HDFC Bank", changePct: 1.4, sector: "Banking", inPortfolio: false),
        TrendingStock(id: "4", symbol: "TCS", name: "Tata Consultancy", changePct: 0.3, sector: "Tech", inPortfolio: false),
        TrendingStock(id: "5", symbol: "INFY", name: "Infosys", changePct: -0.6, sector: "Tech", inPortfolio: false),
    ]
}

// MARK: - Dashboard chart data (mirrors velocityData and outflowData)

struct VelocityBar: Identifiable {
    let id: String
    let name: String
    var amt: Double
    var isCurrent: Bool = false
}

enum MockVelocityData {
    static let all: [VelocityBar] = [
        VelocityBar(id: "jan", name: "Jan", amt: 55000),
        VelocityBar(id: "feb", name: "Feb", amt: 65000),
        VelocityBar(id: "mar", name: "Mar", amt: 90000),
        VelocityBar(id: "apr", name: "Apr", amt: 70000),
        VelocityBar(id: "may", name: "May", amt: 85000),
        VelocityBar(id: "jun", name: "Jun", amt: 110000),
        VelocityBar(id: "jul", name: "Jul", amt: 120000),
        VelocityBar(id: "aug", name: "Aug", amt: 135000, isCurrent: true),
    ]
}

struct OutflowSlice: Identifiable {
    let id: String
    let name: String
    let value: Double
    let colorHex: String
}

enum MockOutflowData {
    static let all: [OutflowSlice] = [
        OutflowSlice(id: "he", name: "Housing & Equity", value: 40, colorHex: "#005f52"),
        OutflowSlice(id: "lt", name: "Lifestyle & Tech", value: 25, colorHex: "#14b8a6"),
        OutflowSlice(id: "rm", name: "Risk Management", value: 15, colorHex: "#f59e0b"),
        OutflowSlice(id: "ot", name: "Other", value: 20, colorHex: "#e5e7eb"),
    ]
}

// MARK: - AI Nudges (mirrors NUDGES in personas.js)

struct NudgeItem: Identifiable {
    let id = UUID()
    let msg: String
    let tag: String
}

enum MockNudges {
    static func nudges(for personaKey: String) -> [NudgeItem] {
        switch personaKey {
        case "priya": return [
            NudgeItem(msg: "Gold up 13% — consider booking ₹20,000 profit this week.", tag: "High impact"),
            NudgeItem(msg: "You have ₹48,000 unused 80C space before March 31.", tag: "Tax saving"),
            NudgeItem(msg: "You overspent ₹3,200 on dining this month — review budget.", tag: "Market signal"),
        ]
        case "ramesh": return [
            NudgeItem(msg: "Increase term insurance cover to ₹2Cr.", tag: "Protection"),
            NudgeItem(msg: "Debt at 58% — equity is too low for your horizon.", tag: "Rebalance"),
            NudgeItem(msg: "₹5L FD matures next month — reinvest at a higher rate.", tag: "FD maturity"),
        ]
        case "arjun": return [
            NudgeItem(msg: "Equity at 82% — rebalance ₹85,000 to debt now.", tag: "Risk alert"),
            NudgeItem(msg: "Consider REITs for real estate exposure without illiquidity.", tag: "Diversify"),
            NudgeItem(msg: "Axis Small Cap down 12.4% — review your exit strategy.", tag: "Loss review"),
        ]
        default: return []
        }
    }
}
