# SecureWealth Twin

A production-quality **native iOS app** + **NestJS backend** — a fully functional AI-powered personal wealth management platform.

---

## What's Inside

```
secureWealthtwinApp/
├── SecureWealthTwin/          ← Native iOS app (SwiftUI + Swift)
│   SecureWealthTwin.xcodeproj ← Open this in Xcode
├── backend/                   ← NestJS API server
│   ├── src/                   ← All source code
│   ├── prisma/                ← Database schema + seed
│   ├── docker-compose.yml     ← Postgres + Redis
│   ├── .env.example           ← Copy to .env and fill in keys
│   └── README.md              ← Full backend docs
└── project.yml                ← xcodegen config (regenerate .xcodeproj)
```

---

## Run on a New Mac — Quick Start

### Prerequisites

| Tool | Install |
|---|---|
| Xcode 15+ | App Store |
| Node.js 20+ | https://nodejs.org |
| Docker Desktop | https://docker.com/products/docker-desktop |
| xcodegen (optional) | `brew install xcodegen` |

---

### Step 1 — Backend

```bash
cd backend

# 1. Copy and configure environment
cp .env.example .env
# Edit .env — minimum required:
#   GROQ_API_KEY=gsk_...   ← Free at https://console.groq.com
#   JWT_ACCESS_SECRET=any-32-char-random-string
#   JWT_REFRESH_SECRET=another-32-char-random-string

# 2. Start database + cache
docker compose up postgres redis -d

# 3. Install dependencies
npm install

# 4. Run database migrations + seed demo data
npx prisma migrate deploy
npx ts-node prisma/seed.ts

# 5. Start the API server
npm run start:dev
```

API runs at: `http://localhost:8000/api/v1`  
Swagger docs: `http://localhost:8000/api/v1/docs`

---

### Step 2 — iOS App

1. Open **`SecureWealthTwin.xcodeproj`** in Xcode
2. Select any **iPhone Simulator** in the toolbar
3. Go to **Signing & Capabilities** → select your Apple Developer Team
4. Press **⌘R** to build and run

> If `.xcodeproj` is missing, regenerate it: `brew install xcodegen && xcodegen generate`

---

### Demo Login Credentials

All demo accounts use password: **`1234`**

| Username | Name | Profile |
|---|---|---|
| `arjun` | Arjun Mehta | Aggressive — ₹87L net worth |
| `priya` | Priya Sharma | Balanced — ₹9.8L net worth |
| `ramesh` | Ramesh Kumar | Conservative — ₹45.2L net worth |

Enter the username, enter `1234` as passphrase, solve the CAPTCHA, then any 6-digit OTP.

---

## Environment Variables

See `backend/.env.example` for full documentation. Minimum to set:

```env
DATABASE_URL=postgresql://swt_user:swt_password_2026@localhost:5432/securewealthtwin?schema=public
REDIS_HOST=localhost
REDIS_PORT=6379
REDIS_PASSWORD=swt_redis_2026

JWT_ACCESS_SECRET=<random-32-char-string>
JWT_REFRESH_SECRET=<another-random-32-char-string>

# Free AI — get key at https://console.groq.com (no credit card)
GROQ_API_KEY=gsk_...
```

---

## Features

- **Login** with CAPTCHA + OTP verification
- **Dashboard** — health score, savings velocity chart, capital outflow donut, market news, AI nudges, goals
- **Goals** — pillar cards, capital simulator, savings simulator with server cross-check
- **Net Worth** — assets/liabilities, growth trajectory, account aggregator
- **Portfolio** — holdings table, rebalancing suggestion, performance chart
- **AI Coach** — powered by Groq Llama 3.3 70B (free), reads your real portfolio data
- **Fraud Intercept** — real-time risk scoring, audit log, honeypot detection
- **8 languages** — EN/HI/TA/TE/BN/MR/KN/GU
- **Dark mode** — system-aware + manual toggle
- **Pull-to-refresh** on every screen
- **Persona switcher** — switch between Arjun, Priya, Ramesh in Settings

---

## Tech Stack

| Layer | Technology |
|---|---|
| iOS | SwiftUI · Swift 6 · Swift Charts · AVFoundation · Speech |
| Backend | NestJS · TypeScript · Prisma ORM |
| Database | PostgreSQL 16 |
| Cache / Queue | Redis 7 · Bull |
| AI | Groq (Llama 3.3 70B) or OpenAI GPT-4o |
| Auth | JWT + Refresh Tokens · Bcrypt · Keychain |
| Infra | Docker · Docker Compose |
