import Foundation
import SwiftUI

// MARK: - Persona (mirrors src/data/personas.js PERSONAS object)

struct Persona: Identifiable {
    let id: String
    let name: String
    let age: Int
    let kyc: Bool
    let score: Int
    let scoreLabel: String
    let savings: Double
    let invested: Double
    let networth: Double
    let savingsTrend: [Double]
    let spending: [SpendingItem]
    let goals: [PersonaGoal]
    let holdings: [Holding]
    let assets: [AssetSlice]
    let liabilities: Double
}

struct SpendingItem: Identifiable {
    let id: String
    let label: String
    let val: Double
    let color: Color
}

struct PersonaGoal: Identifiable {
    let id: String
    let title: String
    let target: Double
    let saved: Double
    let monthly: Double
    let deadline: String
    let status: String  // "ok" | "warn"
}

struct Holding: Identifiable {
    let id: String
    let name: String
    let type: String
    let value: Double
    let gain: Double
    let sip: Double
}

struct AssetSlice: Identifiable {
    let id: String
    let label: String
    let val: Double
    let color: Color
}

// MARK: - Market Data (mirrors MARKET constant)

struct MarketData {
    var gold: Double = 92_400
    var nifty: Double = 24_180
    var fd: Double = 7.2
    var inflation: Double = 5.8
}

// MARK: - All Personas (static data mirroring personas.js)

enum Personas {
    static let all: [String: Persona] = [
        "priya": Persona(
            id: "priya",
            name: "Priya S.",
            age: 27, kyc: true, score: 62, scoreLabel: "Growing",
            savings: 8_400, invested: 2_40_000, networth: 9_80_000,
            savingsTrend: [4200,5800,3900,6100,7200,5500,8100,7600,9200,8800,10400,8400],
            spending: [
                SpendingItem(id: "rent", label: "Rent", val: 35, color: Color(hex: "#6366f1")),
                SpendingItem(id: "food", label: "Food", val: 25, color: Color(hex: "#22c55e")),
                SpendingItem(id: "shopping", label: "Shopping", val: 20, color: Color(hex: "#f59e0b")),
                SpendingItem(id: "dining", label: "Dining", val: 12, color: Color(hex: "#ef4444")),
                SpendingItem(id: "other", label: "Other", val: 8, color: Color(hex: "#cbd5e1")),
            ],
            goals: [
                PersonaGoal(id: "g1", title: "Dream home", target: 15_00_000, saved: 5_70_000, monthly: 8000, deadline: "Dec 2027", status: "warn"),
                PersonaGoal(id: "g2", title: "Education fund", target: 8_00_000, saved: 4_96_000, monthly: 5000, deadline: "Jun 2030", status: "ok"),
                PersonaGoal(id: "g3", title: "Retirement", target: 2_50_00_000, saved: 2_00_000, monthly: 3000, deadline: "2058", status: "ok"),
            ],
            holdings: [
                Holding(id: "h1", name: "HDFC Mid Cap", type: "Equity SIP", value: 1_24_000, gain: 18.4, sip: 3000),
                Holding(id: "h2", name: "Axis ELSS", type: "Tax saver", value: 78_000, gain: 12.1, sip: 0),
                Holding(id: "h3", name: "SBI Liquid", type: "Debt", value: 50_000, gain: 6.8, sip: 0),
                Holding(id: "h4", name: "NPS Tier I", type: "Retirement", value: 2_00_000, gain: 9.3, sip: 2000),
                Holding(id: "h5", name: "Digital Gold", type: "Commodity", value: 46_000, gain: 11.2, sip: 0),
            ],
            assets: [
                AssetSlice(id: "a1", label: "Bank", val: 6_60_000, color: Color(hex: "#6366f1")),
                AssetSlice(id: "a2", label: "Investments", val: 4_40_000, color: Color(hex: "#22c55e")),
                AssetSlice(id: "a3", label: "Gold", val: 2_10_000, color: Color(hex: "#f59e0b")),
                AssetSlice(id: "a4", label: "Vehicle", val: 1_10_000, color: Color(hex: "#cbd5e1")),
            ],
            liabilities: 4_80_000
        ),
        "ramesh": Persona(
            id: "ramesh",
            name: "Ramesh K.",
            age: 45, kyc: true, score: 78, scoreLabel: "Excellent",
            savings: 22_000, invested: 18_50_000, networth: 45_20_000,
            savingsTrend: [18000,20000,21000,19000,22000,23000,21500,22000,24000,22000,23000,22000],
            spending: [
                SpendingItem(id: "emi", label: "EMI", val: 40, color: Color(hex: "#6366f1")),
                SpendingItem(id: "groceries", label: "Groceries", val: 20, color: Color(hex: "#22c55e")),
                SpendingItem(id: "medical", label: "Medical", val: 18, color: Color(hex: "#f59e0b")),
                SpendingItem(id: "utilities", label: "Utilities", val: 12, color: Color(hex: "#ef4444")),
                SpendingItem(id: "other", label: "Other", val: 10, color: Color(hex: "#cbd5e1")),
            ],
            goals: [
                PersonaGoal(id: "g1", title: "Retirement", target: 3_00_00_000, saved: 42_00_000, monthly: 50000, deadline: "2034", status: "ok"),
                PersonaGoal(id: "g2", title: "Son's education", target: 20_00_000, saved: 12_00_000, monthly: 15000, deadline: "2028", status: "ok"),
                PersonaGoal(id: "g3", title: "Vacation home", target: 50_00_000, saved: 8_00_000, monthly: 20000, deadline: "2030", status: "warn"),
            ],
            holdings: [
                Holding(id: "h1", name: "HDFC Balanced Adv", type: "Hybrid", value: 6_50_000, gain: 11.2, sip: 20000),
                Holding(id: "h2", name: "SBI Fixed Deposit", type: "FD 7.2%", value: 5_00_000, gain: 7.2, sip: 0),
                Holding(id: "h3", name: "PPF Account", type: "Govt scheme", value: 4_80_000, gain: 7.1, sip: 10000),
                Holding(id: "h4", name: "NPS Tier I", type: "Retirement", value: 2_20_000, gain: 9.8, sip: 20000),
            ],
            assets: [
                AssetSlice(id: "a1", label: "Real estate", val: 28_00_000, color: Color(hex: "#6366f1")),
                AssetSlice(id: "a2", label: "Investments", val: 18_50_000, color: Color(hex: "#22c55e")),
                AssetSlice(id: "a3", label: "Bank", val: 12_00_000, color: Color(hex: "#f59e0b")),
            ],
            liabilities: 13_30_000
        ),
        "arjun": Persona(
            id: "arjun",
            name: "Arjun M.",
            age: 38, kyc: true, score: 55, scoreLabel: "At risk",
            savings: 31_000, invested: 52_00_000, networth: 87_00_000,
            savingsTrend: [28000,35000,22000,40000,31000,28000,45000,29000,33000,38000,30000,31000],
            spending: [
                SpendingItem(id: "inv", label: "Investments", val: 45, color: Color(hex: "#6366f1")),
                SpendingItem(id: "life", label: "Lifestyle", val: 25, color: Color(hex: "#ef4444")),
                SpendingItem(id: "food", label: "Food", val: 15, color: Color(hex: "#22c55e")),
                SpendingItem(id: "travel", label: "Travel", val: 10, color: Color(hex: "#f59e0b")),
                SpendingItem(id: "other", label: "Other", val: 5, color: Color(hex: "#cbd5e1")),
            ],
            goals: [
                PersonaGoal(id: "g1", title: "Wealth target", target: 2_00_00_000, saved: 87_00_000, monthly: 80000, deadline: "2030", status: "warn"),
                PersonaGoal(id: "g2", title: "Early retirement", target: 5_00_00_000, saved: 87_00_000, monthly: 80000, deadline: "2040", status: "ok"),
            ],
            holdings: [
                Holding(id: "h1", name: "Mirae Asset Large Cap", type: "Equity", value: 18_00_000, gain: -8.2, sip: 30000),
                Holding(id: "h2", name: "Axis Small Cap", type: "Equity", value: 12_00_000, gain: -12.4, sip: 20000),
                Holding(id: "h3", name: "US Tech ETF", type: "Intl equity", value: 9_00_000, gain: 22.1, sip: 15000),
                Holding(id: "h4", name: "ICICI Value Discovery", type: "Equity", value: 13_00_000, gain: 4.2, sip: 15000),
            ],
            assets: [
                AssetSlice(id: "a1", label: "Equity", val: 52_00_000, color: Color(hex: "#ef4444")),
                AssetSlice(id: "a2", label: "Real estate", val: 28_00_000, color: Color(hex: "#6366f1")),
                AssetSlice(id: "a3", label: "Cash", val: 7_00_000, color: Color(hex: "#22c55e")),
            ],
            liabilities: 0
        ),
    ]
}
