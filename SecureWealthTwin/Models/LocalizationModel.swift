import Foundation

// MARK: - Language definitions

struct Language: Identifiable {
    let id: String
    let flag: String
    let label: String
    var speechLocale: String
}

enum Languages {
    static let all: [Language] = [
        Language(id: "en", flag: "🇬🇧", label: "English",    speechLocale: "en-IN"),
        Language(id: "hi", flag: "🇮🇳", label: "हिन्दी",     speechLocale: "hi-IN"),
        Language(id: "ta", flag: "🇮🇳", label: "தமிழ்",      speechLocale: "ta-IN"),
        Language(id: "te", flag: "🇮🇳", label: "తెలుగు",     speechLocale: "te-IN"),
        Language(id: "bn", flag: "🇮🇳", label: "বাংলা",      speechLocale: "bn-IN"),
        Language(id: "mr", flag: "🇮🇳", label: "मराठी",      speechLocale: "mr-IN"),
        Language(id: "kn", flag: "🇮🇳", label: "ಕನ್ನಡ",     speechLocale: "kn-IN"),
        Language(id: "gu", flag: "🇮🇳", label: "ગુજરાતી",    speechLocale: "gu-IN"),
    ]

    static func current(_ code: String) -> Language {
        all.first { $0.id == code } ?? all[0]
    }

    static func speechLocale(for code: String) -> String {
        all.first { $0.id == code }?.speechLocale ?? "en-IN"
    }
}

// MARK: - Translation function

typealias L10nDict = [String: [String: String]]

func t(_ lang: String, _ key: String) -> String {
    L10N[lang]?[key] ?? L10N["en"]?[key] ?? key
}

// MARK: - Full translation dictionary

let L10N: L10nDict = [

    // ─────────────────────────────────────────────────────────────────
    // ENGLISH (source of truth)
    // ─────────────────────────────────────────────────────────────────
    "en": [
        // Navigation
        "dashboard":         "Dashboard",
        "goals":             "Goals",
        "networth":          "Net Worth",
        "portfolio":         "Portfolio",
        "ai_coach":          "AI Coach",
        "fraud_alerts":      "Fraud Alerts",
        "settings":          "Settings",

        // Auth
        "secure_access":     "SECURE ACCESS",
        "subtitle":          "Institutional wealth intelligence",
        "username":          "USERNAME",
        "passphrase":        "PASSPHRASE",
        "forgot":            "Forgot?",
        "security_verify":   "SECURITY VERIFICATION",
        "type_letters":      "Type letters",
        "login":             "Login",
        "new_platform":      "New to the platform?",
        "register_now":      "Register Now",
        "verification":      "VERIFICATION",
        "enter_otp":         "Enter OTP",
        "otp_sent":          "We've sent a 6-digit code to your registered device",
        "verify_code":       "Verify Code",
        "didnt_receive":     "Didn't receive?",
        "resend_otp":        "Resend OTP",
        "resend_in":         "Resend in",

        // Dashboard header
        "hi_greeting":       "Hi",
        "premium_member":    "PREMIUM MEMBER",
        "nominee_access":    "NOMINEE ACCESS",
        "health_score":      "HEALTH SCORE",
        "portfolio_lbl":     "Portfolio",
        "net_worth_lbl":     "Net Worth",

        // Dashboard charts
        "savings_velocity":  "Savings Velocity",
        "cumulative_growth": "Cumulative growth",
        "capital_outflow":   "Capital Outflow",
        "allocation_priority":"Allocation priority",
        "total":             "Total",

        // Dashboard market
        "market_news":       "Market News",
        "trending_stocks":   "Trending",
        "in_portfolio":      "In portfolio",
        "live":              "Live",

        // Dashboard spending categories
        "housing_equity":    "Housing & Equity",
        "lifestyle_tech":    "Lifestyle & Tech",
        "risk_management_cat":"Risk Management",
        "other":             "Other",

        // Dashboard insights
        "optimization_tip":  "OPTIMIZATION TIP",
        "emergency_buffer":  "Emergency Buffer Alert",
        "emergency_desc":    "Based on your recent outflow, we recommend moving ₹1,20,000 to a high-yield savings account.",
        "execute_opt":       "Execute Optimization",
        "investment_strat":  "INVESTMENT STRATEGY",
        "sector_rotation":   "Sector Rotation Signal",
        "sector_desc":       "Tech allocation has drifted 8.4% above target. Historical twins are rotating into Emerging Markets.",
        "review_analysis":   "Review Analysis",
        "tax_intel":         "TAX INTELLIGENCE",
        "tax_harvest":       "Tax Harvesting Window",
        "tax_desc":          "You have ₹42,205 in unrealized losses that could offset Q4 capital gains if liquidated before Oct 31.",
        "simulate_impact":   "Simulate Impact",

        // Dashboard goals
        "your_goals":        "Your Goals",
        "no_goals":          "No goals yet — add one to start tracking.",
        "add_goal_ph":       "Add a goal (e.g. Buy a Car)",
        "add":               "Add",
        "active":            "active",
        "target":            "Target",

        // Dashboard banners
        "sleep_on_it":       "Sleep On It Active",
        "sleep_desc":        "You had a pending transaction. Markets up 0.8% since then.",
        "proceed":           "Proceed",
        "cancel":            "Cancel",
        "nominee_banner":    "Nominee emergency view — wealth actions restricted.",
        "services_unavail":  "Some services are unavailable. Demo mode active.",

        // Settings
        "switch_profile":    "Switch Demo Profile",
        "night_lock":        "Transaction Night Lock",
        "night_lock_footer": "Block transactions placed during sleep hours.",
        "enable_night_lock": "Night Lock",
        "lock_start":        "Start",
        "lock_end":          "End",
        "save_night_lock":   "Save Night Lock",
        "trusted_contact":   "Trusted Contact (Nominee)",
        "contact_name":      "Contact Name",
        "contact_phone":     "Phone (+91...)",
        "contact_relation":  "Relation (Spouse, Parent...)",
        "nominee_mode":      "Enable Nominee Emergency Mode",
        "save_nominee":      "Save Nominee Settings",
        "sign_out":          "Sign Out",
        "done":              "Done",

        // Net Worth
        "exec_summary":      "EXECUTIVE SUMMARY",
        "aggregate":         "Aggregate Net Worth",
        "vs_last":           "vs last year",
        "trajectory":        "Growth Trajectory",
        "traj_desc":         "12-month net worth evolution",
        "liquid_fixed":      "Liquid & Fixed Assets",
        "total_lbl":         "Total",
        "add_asset":         "Add New Asset Category",
        "liabilities_debt":  "Liabilities & Debt",
        "debt_reduction":    "Debt Reduction Strategy",
        "debt_desc":         "Increase mortgage repayment by 10% to save ₹1.2L.",
        "apply_strategy":    "Apply Strategy",
        "ratio_lbl":         "Asset/Liability Ratio",
        "ratio_sub":         "Strong solvency",
        "freedom_lbl":       "Financial Freedom",
        "freedom_sub":       "Withdrawal rate",
        "velocity_lbl":      "Portfolio Velocity",
        "velocity_sub":      "Cap appreciation",
        "modal_title":       "Add New Asset Category",
        "modal_name":        "Asset Name",
        "modal_val":         "Asset Value (₹)",
        "add_btn":           "Add Asset",

        // Goals
        "arch_intent":       "Architectural Intent",
        "arch_subtitle":     "Visualize your capital allocation goals.",
        "capital_sim":       "Capital Simulator",
        "capital_sub":       "Stress-test your financial horizon.",
        "monthly_contrib":   "Monthly Contribution",
        "expected_yield":    "Expected Yield (%)",
        "risk_appetite":     "Risk Appetite",
        "recalculate":       "Recalculate Projections",
        "recalculating":     "Recalculating…",
        "wealth_projection": "Wealth Projection",
        "est_networth":      "Estimated Net Worth by 2045",
        "optimistic":        "Optimistic",
        "standard":          "Standard",
        "peak_liquidity":    "Peak Liquidity Event",
        "probability":       "Probability",
        "savings_sim":       "Goal Savings Simulator — Buy a Car",
        "savings_sim_sub":   "Target: ₹8,00,000 · Saved so far: ₹1,50,000",
        "extra_sip":         "Extra monthly SIP",
        "expected_return":   "Expected annual return",
        "cross_check":       "Cross-checking with wealth-engine…",
        "cross_ok":          "Wealth-engine agrees: ~%d months",
        "cross_unavail":     "Cross-check unavailable — showing estimate only.",
        "reach_goal":        "Reach goal",
        "months_earlier":    "months earlier",
        "same_timeline":     "on same timeline",

        // Portfolio
        "port_title":        "Portfolio Strategy",
        "port_desc":         "Your twin portfolio is optimized for institutional growth.",
        "export":            "Export Ledger",
        "rebalance":         "Execute Rebalance",
        "core_holdings":     "Core Holdings",
        "filter_ph":         "Filter funds...",
        "review_adj":        "Review Adjustment",
        "curr_alloc":        "CURRENT ALLOCATION",
        "target_alloc":      "TARGET",
        "inst_title":        "Institutional Oversight for Individual Wealth",
        "rebalance_banner":  "REBALANCING SUGGESTION",
        "rebalance_text":    "Your exposure to Emerging Markets Tech has drifted 8.4% above target threshold.",

        // Chat
        "ai_coach_title":    "SecureWealth AI",
        "ai_online":         "Online · Powered by Llama 3.3",
        "ai_offline":        "Offline — showing tips",
        "ai_banner":         "AI service offline — showing general tips.",
        "ask_anything":      "Ask anything about your finances…",
        "starter_1":         "What is my biggest financial risk?",
        "starter_2":         "How can I reach my goal faster?",
        "starter_3":         "Should I continue SIPs in this market?",
        "starter_4":         "How to maximise 80C tax savings?",

        // Alerts
        "fraud_title":       "Fraud Intercept",
        "fraud_sub":         "Every wealth action passes through this gate",
        "signal_weights":    "Signal weights",
        "audit_log":         "Audit log",
        "demo_triggers":     "Demo triggers",
        "live_sim":          "Live sim",
        "all":               "All",
        "security":          "Security",
        "honeypot":          "Honeypot",
        "blocked":           "Blocked",

        // Common buttons
        "save":              "Save",
        "close":             "Close",
        "back":              "Back",
        "ok":                "OK",
        "loading":           "Loading…",
        "retry":             "Retry",
        "refresh":           "Refresh",
    ],

    // ─────────────────────────────────────────────────────────────────
    // HINDI — Complete
    // ─────────────────────────────────────────────────────────────────
    "hi": [
        // Navigation
        "dashboard":         "डैशबोर्ड",
        "goals":             "लक्ष्य",
        "networth":          "कुल संपत्ति",
        "portfolio":         "पोर्टफोलियो",
        "ai_coach":          "AI कोच",
        "fraud_alerts":      "धोखाधड़ी अलर्ट",
        "settings":          "सेटिंग्स",

        // Auth
        "secure_access":     "सुरक्षित पहुँच",
        "subtitle":          "संस्थागत संपत्ति बुद्धिमत्ता",
        "username":          "उपयोगकर्ता नाम",
        "passphrase":        "पासफ्रेज",
        "forgot":            "भूल गए?",
        "security_verify":   "सुरक्षा सत्यापन",
        "type_letters":      "अक्षर टाइप करें",
        "login":             "लॉगिन",
        "new_platform":      "नए हैं?",
        "register_now":      "अभी पंजीकरण करें",
        "verification":      "सत्यापन",
        "enter_otp":         "OTP दर्ज करें",
        "otp_sent":          "हमने आपके डिवाइस पर 6-अंकीय कोड भेजा है",
        "verify_code":       "कोड सत्यापित करें",
        "didnt_receive":     "नहीं मिला?",
        "resend_otp":        "OTP फिर भेजें",
        "resend_in":         "फिर भेजें",

        // Dashboard header
        "hi_greeting":       "नमस्ते",
        "premium_member":    "प्रीमियम सदस्य",
        "nominee_access":    "नॉमिनी एक्सेस",
        "health_score":      "स्वास्थ्य स्कोर",
        "portfolio_lbl":     "पोर्टफोलियो",
        "net_worth_lbl":     "कुल संपत्ति",

        // Dashboard charts
        "savings_velocity":  "बचत की गति",
        "cumulative_growth": "संचयी वृद्धि",
        "capital_outflow":   "पूंजी बहिर्प्रवाह",
        "allocation_priority":"आवंटन प्राथमिकता",
        "total":             "कुल",

        // Dashboard market
        "market_news":       "बाज़ार समाचार",
        "trending_stocks":   "ट्रेंडिंग",
        "in_portfolio":      "पोर्टफोलियो में",
        "live":              "लाइव",

        // Dashboard categories
        "housing_equity":    "आवास और इक्विटी",
        "lifestyle_tech":    "जीवनशैली और तकनीक",
        "risk_management_cat":"जोखिम प्रबंधन",
        "other":             "अन्य",

        // Dashboard insights
        "optimization_tip":  "अनुकूलन सुझाव",
        "emergency_buffer":  "आपातकालीन बफर अलर्ट",
        "emergency_desc":    "हाल के खर्च के आधार पर, ₹1,20,000 उच्च-उपज बचत खाते में स्थानांतरित करने की सलाह है।",
        "execute_opt":       "अनुकूलन करें",
        "investment_strat":  "निवेश रणनीति",
        "sector_rotation":   "सेक्टर रोटेशन सिग्नल",
        "sector_desc":       "टेक आवंटन लक्ष्य से 8.4% ऊपर है। ऐतिहासिक जुड़वाँ उभरते बाजारों में स्थानांतरित हो रहे हैं।",
        "review_analysis":   "विश्लेषण देखें",
        "tax_intel":         "टैक्स बुद्धिमत्ता",
        "tax_harvest":       "टैक्स हार्वेस्टिंग अवसर",
        "tax_desc":          "आपके पास ₹42,205 का अवास्तविक नुकसान है जो Q4 पूंजीगत लाभ को ऑफसेट कर सकता है।",
        "simulate_impact":   "प्रभाव सिम्युलेट करें",

        // Dashboard goals
        "your_goals":        "आपके लक्ष्य",
        "no_goals":          "अभी कोई लक्ष्य नहीं — ऊपर जोड़ें।",
        "add_goal_ph":       "एक लक्ष्य जोड़ें (जैसे कार खरीदना)",
        "add":               "जोड़ें",
        "active":            "सक्रिय",
        "target":            "लक्ष्य",

        // Dashboard banners
        "sleep_on_it":       "स्लीप ऑन इट सक्रिय",
        "sleep_desc":        "आपका एक लंबित लेनदेन था। तब से बाजार 0.8% ऊपर है।",
        "proceed":           "आगे बढ़ें",
        "cancel":            "रद्द करें",
        "nominee_banner":    "नॉमिनी आपातकालीन दृश्य — संपत्ति कार्य प्रतिबंधित हैं।",
        "services_unavail":  "कुछ सेवाएं अनुपलब्ध हैं। डेमो मोड सक्रिय।",

        // Settings
        "switch_profile":    "डेमो प्रोफाइल बदलें",
        "night_lock":        "नाइट लॉक",
        "night_lock_footer": "रात के घंटों में लेनदेन रोकें।",
        "enable_night_lock": "नाइट लॉक सक्षम करें",
        "lock_start":        "शुरू",
        "lock_end":          "अंत",
        "save_night_lock":   "नाइट लॉक सेव करें",
        "trusted_contact":   "विश्वसनीय संपर्क (नॉमिनी)",
        "contact_name":      "संपर्क का नाम",
        "contact_phone":     "फोन (+91...)",
        "contact_relation":  "संबंध (पत्नी, माता-पिता...)",
        "nominee_mode":      "नॉमिनी आपातकालीन मोड सक्षम करें",
        "save_nominee":      "नॉमिनी सेटिंग्स सेव करें",
        "sign_out":          "साइन आउट",
        "done":              "हो गया",

        // Net Worth
        "exec_summary":      "कार्यकारी सारांश",
        "aggregate":         "कुल संपत्ति",
        "vs_last":           "पिछले वर्ष की तुलना में",
        "trajectory":        "विकास पथ",
        "traj_desc":         "12 महीने की संपत्ति वृद्धि",
        "liquid_fixed":      "तरल और अचल संपत्ति",
        "total_lbl":         "कुल",
        "add_asset":         "नई संपत्ति श्रेणी जोड़ें",
        "liabilities_debt":  "देनदारियां और ऋण",
        "debt_reduction":    "ऋण कमी रणनीति",
        "debt_desc":         "₹1.2L बचाने के लिए बंधक पुनर्भुगतान में 10% वृद्धि करें।",
        "apply_strategy":    "रणनीति लागू करें",
        "ratio_lbl":         "संपत्ति/देनदारी अनुपात",
        "ratio_sub":         "मजबूत शोधन क्षमता",
        "freedom_lbl":       "वित्तीय स्वतंत्रता",
        "freedom_sub":       "निकासी दर",
        "velocity_lbl":      "पोर्टफोलियो वेग",
        "velocity_sub":      "पूंजी वृद्धि",
        "modal_title":       "नई संपत्ति श्रेणी जोड़ें",
        "modal_name":        "संपत्ति का नाम",
        "modal_val":         "संपत्ति का मूल्य (₹)",
        "add_btn":           "संपत्ति जोड़ें",

        // Goals
        "arch_intent":       "वित्तीय लक्ष्य",
        "arch_subtitle":     "अपने पूंजी आवंटन लक्ष्यों को देखें।",
        "capital_sim":       "पूंजी सिम्युलेटर",
        "capital_sub":       "अपने वित्तीय भविष्य का परीक्षण करें।",
        "monthly_contrib":   "मासिक योगदान",
        "expected_yield":    "अपेक्षित प्रतिफल (%)",
        "risk_appetite":     "जोखिम क्षमता",
        "recalculate":       "पुनर्गणना करें",
        "recalculating":     "पुनर्गणना हो रही है…",
        "wealth_projection": "संपत्ति प्रक्षेपण",
        "est_networth":      "2045 तक अनुमानित कुल संपत्ति",
        "optimistic":        "आशावादी",
        "standard":          "मानक",
        "peak_liquidity":    "शीर्ष तरलता घटना",
        "probability":       "संभावना",
        "savings_sim":       "लक्ष्य बचत सिम्युलेटर — कार खरीदें",
        "savings_sim_sub":   "लक्ष्य: ₹8,00,000 · अब तक बचाया: ₹1,50,000",
        "extra_sip":         "अतिरिक्त मासिक SIP",
        "expected_return":   "अपेक्षित वार्षिक प्रतिफल",
        "cross_check":       "वेल्थ इंजन से जांच हो रही है…",
        "cross_ok":          "वेल्थ इंजन सहमत: ~%d महीने",
        "cross_unavail":     "जांच उपलब्ध नहीं — अनुमान दिखाया जा रहा है।",
        "reach_goal":        "लक्ष्य तक पहुँचें",
        "months_earlier":    "महीने पहले",
        "same_timeline":     "समान समय पर",

        // Portfolio
        "port_title":        "पोर्टफोलियो रणनीति",
        "port_desc":         "आपका पोर्टफोलियो संस्थागत विकास के लिए अनुकूलित है।",
        "export":            "बहीखाता निर्यात करें",
        "rebalance":         "संतुलन निष्पादित करें",
        "core_holdings":     "मुख्य होल्डिंग्स",
        "filter_ph":         "फंड छानें...",
        "review_adj":        "समायोजन समीक्षा",
        "curr_alloc":        "वर्तमान आवंटन",
        "target_alloc":      "लक्ष्य",
        "inst_title":        "व्यक्तिगत धन के लिए संस्थागत निरीक्षण",
        "rebalance_banner":  "पुनर्संतुलन सुझाव",
        "rebalance_text":    "उभरते बाजार टेक में आपका निवेश लक्ष्य से 8.4% अधिक है।",

        // Chat
        "ai_coach_title":    "SecureWealth AI",
        "ai_online":         "ऑनलाइन · Llama 3.3 द्वारा संचालित",
        "ai_offline":        "ऑफलाइन — सुझाव दिखाए जा रहे हैं",
        "ai_banner":         "AI सेवा ऑफलाइन है — सामान्य सुझाव दिखाए जा रहे हैं।",
        "ask_anything":      "अपने वित्त के बारे में कुछ भी पूछें…",
        "starter_1":         "मेरा सबसे बड़ा वित्तीय जोखिम क्या है?",
        "starter_2":         "मैं अपना लक्ष्य जल्दी कैसे पूरा करूँ?",
        "starter_3":         "क्या मुझे इस बाज़ार में SIP जारी रखना चाहिए?",
        "starter_4":         "80C में अधिकतम टैक्स कैसे बचाएं?",

        // Alerts
        "fraud_title":       "धोखाधड़ी अवरोधक",
        "fraud_sub":         "हर संपत्ति कार्य इस गेट से गुजरता है",
        "signal_weights":    "सिग्नल वजन",
        "audit_log":         "ऑडिट लॉग",
        "demo_triggers":     "डेमो ट्रिगर",
        "live_sim":          "लाइव सिम",
        "all":               "सभी",
        "security":          "सुरक्षा",
        "honeypot":          "हनीपॉट",
        "blocked":           "अवरुद्ध",

        // Common
        "save":              "सेव करें",
        "close":             "बंद करें",
        "back":              "वापस",
        "ok":                "ठीक है",
        "loading":           "लोड हो रहा है…",
        "retry":             "पुनः प्रयास",
        "refresh":           "रिफ्रेश",
    ],

    // ─────────────────────────────────────────────────────────────────
    // TAMIL
    // ─────────────────────────────────────────────────────────────────
    "ta": [
        "dashboard": "டாஷ்போர்டு", "goals": "இலக்குகள்", "networth": "நிகர மதிப்பு",
        "portfolio": "போர்ட்ஃபோலியோ", "ai_coach": "AI பயிற்சியாளர்", "settings": "அமைப்புகள்",
        "health_score": "சுகாதார மதிப்பெண்", "savings_velocity": "சேமிப்பு வேகம்",
        "total": "மொத்தம்", "total_lbl": "மொத்தம்", "market_news": "சந்தை செய்திகள்",
        "exec_summary": "நிர்வாக சுருக்கம்", "aggregate": "மொத்த நிகர மதிப்பு",
        "vs_last": "கடந்த ஆண்டை விட", "trajectory": "வளர்ச்சிப் பாதை",
        "liquid_fixed": "திரவ மற்றும் நிலையான சொத்துக்கள்",
        "liabilities_debt": "கடன்கள் மற்றும் கடன் பொறுப்பு",
        "debt_reduction": "கடன் குறைப்பு உத்தி", "apply_strategy": "உத்தியைப் பயன்படுத்து",
        "cancel": "ரத்து செய்", "add_btn": "சொத்தைச் சேர்", "done": "முடிந்தது",
        "login": "உள்நுழை", "proceed": "தொடர்க", "your_goals": "உங்கள் இலக்குகள்",
        "add": "சேர்க்க", "sign_out": "வெளியேறு",
    ],

    // ─────────────────────────────────────────────────────────────────
    // TELUGU
    // ─────────────────────────────────────────────────────────────────
    "te": [
        "dashboard": "డాష్‌బోర్డ్", "goals": "లక్ష్యాలు", "networth": "నికర విలువ",
        "portfolio": "పోర్ట్‌ఫోలియో", "ai_coach": "AI కోచ్", "settings": "సెట్టింగులు",
        "health_score": "ఆరోగ్య స్కోరు", "savings_velocity": "పొదుపు వేగం",
        "total": "మొత్తం", "total_lbl": "మొత్తం", "market_news": "మార్కెట్ వార్తలు",
        "exec_summary": "ఎగ్జిక్యూటివ్ సారాంశం", "aggregate": "మొత్తం నికర విలువ",
        "vs_last": "గత సంవత్సరంతో పోలిస్తే", "liabilities_debt": "అప్పులు & రుణాలు",
        "debt_reduction": "రుణ తగ్గింపు వ్యూహం", "apply_strategy": "వ్యూహాన్ని వర్తింపజేయి",
        "cancel": "రద్దు చేయి", "add_btn": "ఆస్తిని జోడించు", "done": "పూర్తయింది",
        "login": "లాగిన్", "proceed": "కొనసాగించు", "your_goals": "మీ లక్ష్యాలు",
        "add": "జోడించు", "sign_out": "సైన్ అవుట్",
    ],

    // ─────────────────────────────────────────────────────────────────
    // BENGALI
    // ─────────────────────────────────────────────────────────────────
    "bn": [
        "dashboard": "ড্যাশবোর্ড", "goals": "লক্ষ্য", "networth": "নিট মূল্য",
        "portfolio": "পোর্টফোলিও", "ai_coach": "AI কোচ", "settings": "সেটিংস",
        "health_score": "স্বাস্থ্য স্কোর", "savings_velocity": "সঞ্চয়ের গতি",
        "total": "মোট", "total_lbl": "মোট", "market_news": "বাজারের সংবাদ",
        "exec_summary": "নিবাহী সারসংক্ষেপ", "aggregate": "মোট নিট মূল্য",
        "vs_last": "গত বছরের তুলনায়", "liabilities_debt": "দায় ও ঋণ",
        "debt_reduction": "ঋণ হ্রাস করার কৌশল", "apply_strategy": "কৌশল প্রয়োগ করুন",
        "cancel": "বাতিল করুন", "add_btn": "সম্পদ যোগ করুন", "done": "সম্পন্ন",
        "login": "লগইন", "proceed": "এগিয়ে যান", "your_goals": "আপনার লক্ষ্য",
        "add": "যোগ করুন", "sign_out": "সাইন আউট",
    ],

    // ─────────────────────────────────────────────────────────────────
    // MARATHI
    // ─────────────────────────────────────────────────────────────────
    "mr": [
        "dashboard": "डॅशबोर्ड", "goals": "उद्दिष्टे", "networth": "निव्वळ मालमत्ता",
        "portfolio": "पोर्टफोलिओ", "ai_coach": "AI कोच", "settings": "सेटिंग्ज",
        "health_score": "आरोग्य स्कोर", "savings_velocity": "बचतीची गती",
        "total": "एकूण", "total_lbl": "एकूण", "market_news": "बाजार बातम्या",
        "exec_summary": "कार्यकारी सारांश", "aggregate": "एकूण निव्वळ मालमत्ता",
        "vs_last": "मागील वर्षाच्या तुलनेत", "liabilities_debt": "दायित्वे आणि कर्ज",
        "debt_reduction": "कर्ज कमी करण्याची रणनीती", "apply_strategy": "रणनीती लागू करा",
        "cancel": "रद्द करा", "add_btn": "मालमत्ता जोडा", "done": "झाले",
        "login": "लॉगिन", "proceed": "पुढे जा", "your_goals": "तुमची उद्दिष्टे",
        "add": "जोडा", "sign_out": "साइन आउट",
    ],

    // ─────────────────────────────────────────────────────────────────
    // KANNADA
    // ─────────────────────────────────────────────────────────────────
    "kn": [
        "dashboard": "ಡ್ಯಾಶ್‌ಬೋರ್ಡ್", "goals": "ಗುರಿಗಳು", "networth": "ನಿವ್ವಳ ಮೌಲ್ಯ",
        "portfolio": "ಪೋರ್ಟ್‌ಫೋಲಿಯೋ", "ai_coach": "AI ಕೋಚ್", "settings": "ಸೆಟ್ಟಿಂಗ್‌ಗಳು",
        "health_score": "ಆರೋಗ್ಯ ಸ್ಕೋರ್", "savings_velocity": "ಉಳಿತಾಯ ವೇಗ",
        "total": "ಒಟ್ಟು", "total_lbl": "ಒಟ್ಟು", "market_news": "ಮಾರುಕಟ್ಟೆ ಸುದ್ದಿ",
        "exec_summary": "ಕಾರ್ಯನಿರ್ವಾಹಕ ಸಾರಾಂಶ", "aggregate": "ಒಟ್ಟು ನಿವ್ವಳ ಮೌಲ್ಯ",
        "vs_last": "ಹಿಂದಿನ ವರ್ಷಕ್ಕೆ ಹೋಲಿಸಿ", "liabilities_debt": "ಹೊಣೆಗಾರಿಕೆಗಳು ಮತ್ತು ಸಾಲ",
        "debt_reduction": "ಸಾಲ ಕಡಿತ ತಂತ್ರ", "apply_strategy": "ತಂತ್ರವನ್ನು ಅನ್ವಯಿಸು",
        "cancel": "ರದ್ದುಮಾಡು", "add_btn": "ಆಸ್ತಿ ಸೇರಿಸಿ", "done": "ಮುಗಿದಿದೆ",
        "login": "ಲಾಗಿನ್", "proceed": "ಮುಂದುವರಿಯಿರಿ", "your_goals": "ನಿಮ್ಮ ಗುರಿಗಳು",
        "add": "ಸೇರಿಸಿ", "sign_out": "ಸೈನ್ ಔಟ್",
    ],

    // ─────────────────────────────────────────────────────────────────
    // GUJARATI
    // ─────────────────────────────────────────────────────────────────
    "gu": [
        "dashboard": "ડૅશબોર્ડ", "goals": "ધ્યેયો", "networth": "નિમળ સંપત્તિ",
        "portfolio": "પોર્ટફોલિયો", "ai_coach": "AI કોચ", "settings": "સેટિંગ્સ",
        "health_score": "આરોગ્ય સ્કોર", "savings_velocity": "બચત વેગ",
        "total": "કુલ", "total_lbl": "કુલ", "market_news": "બજાર સમાચાર",
        "exec_summary": "કાર્યકારી સારાંશ", "aggregate": "કુલ નિમળ સંપત્તિ",
        "vs_last": "ગયા વર્ષ કરતાં", "liabilities_debt": "જવાબદારીઓ અને દેવું",
        "debt_reduction": "દેવું ઘટાડવાની વ્યૂહરચના", "apply_strategy": "વ્યૂહરચના લાગુ કરો",
        "cancel": "રદ કરો", "add_btn": "સંપત્તિ ઉમેરો", "done": "પૂર્ણ",
        "login": "લૉગિન", "proceed": "આગળ વધો", "your_goals": "તમારા ધ્યેયો",
        "add": "ઉમેરો", "sign_out": "સાઇન આઉટ",
    ],
]
