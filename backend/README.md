# SecureWealth Twin — Production Backend API

A production-grade financial platform backend built with NestJS, PostgreSQL, Redis, and OpenAI. Powers every screen of the SecureWealth Twin iOS app with real APIs, a Wealth Intelligence Engine, and a GPT-4 AI financial assistant.

---

## Architecture

```
backend/
├── src/
│   ├── main.ts                         # App bootstrap, Swagger, global middleware
│   ├── app.module.ts                   # Root module wiring all features
│   ├── config/configuration.ts         # Typed config with Joi validation
│   ├── common/
│   │   ├── prisma/                     # PrismaService (global DB client)
│   │   ├── guards/                     # JwtAuthGuard, RolesGuard
│   │   ├── filters/                    # HttpExceptionFilter (uniform errors)
│   │   ├── interceptors/               # TransformInterceptor, LoggingInterceptor
│   │   └── decorators/                 # @CurrentUser, @Public, @Roles
│   └── modules/
│       ├── auth/                       # JWT + refresh tokens + OAuth + settings
│       ├── users/                      # Profile, dashboard, aggregator
│       ├── accounts/                   # Financial accounts, net worth
│       ├── transactions/               # Transactions, spending insights
│       ├── investments/                # Portfolio, holdings, SIPs
│       ├── goals/                      # Goal tracking, projection
│       ├── wealth/                     # Wealth Intelligence Engine + Fraud
│       │   └── engines/                # Health score, risk, recommendations, projection
│       ├── ai/                         # OpenAI GPT-4 assistant + streaming
│       │   └── tools/                  # Function calling tool definitions
│       ├── notifications/              # Email, in-app, scheduled alerts
│       ├── admin/                      # Admin panel APIs
│       ├── integrations/               # Abstract provider interfaces (Plaid, Alpha Vantage)
│       └── market/                     # Market data stub
├── prisma/
│   ├── schema.prisma                   # 15+ models (User, Account, Transaction, ...)
│   └── seed.ts                         # Demo users + realistic financial data
├── docker-compose.yml                  # Postgres + Redis + API + PgAdmin
├── Dockerfile                          # Multi-stage: builder → production → dev
└── .env.example                        # All environment variable documentation
```

---

## Quick Start

### Prerequisites
- Node.js 20+
- Docker & Docker Compose
- OpenAI API key (for AI features)

### 1. Clone and configure

```bash
cd backend
cp .env.example .env
# Edit .env — minimum: set OPENAI_API_KEY, JWT secrets
```

### 2. Start infrastructure

```bash
# Start Postgres + Redis (+ PgAdmin on port 5050 with --profile dev)
docker compose up postgres redis -d
docker compose --profile dev up -d   # includes PgAdmin + Redis Commander
```

### 3. Install dependencies and migrate

```bash
npm install
npx prisma migrate dev --name init
npm run prisma:seed
```

### 4. Start the API

```bash
npm run start:dev
```

API available at: `http://localhost:8000/api/v1`  
Swagger docs at: `http://localhost:8000/api/v1/docs`

### 5. Full Docker (production-like)

```bash
docker compose up --build
```

---

## Environment Variables

| Variable | Required | Description |
|---|---|---|
| `DATABASE_URL` | ✅ | PostgreSQL connection string |
| `REDIS_HOST` / `REDIS_PORT` / `REDIS_PASSWORD` | ✅ | Redis connection |
| `JWT_ACCESS_SECRET` | ✅ | Min 32-char random string |
| `JWT_REFRESH_SECRET` | ✅ | Min 32-char random string (different from access) |
| `OPENAI_API_KEY` | ✅ for AI | OpenAI API key (sk-...) |
| `OPENAI_MODEL` | — | Default: `gpt-4o` |
| `SMTP_HOST/PORT/USER/PASS` | — | Email (Gmail, SES, etc.) |
| `GOOGLE_CLIENT_ID/SECRET` | — | Google OAuth |
| `ALPHA_VANTAGE_API_KEY` | — | Real market data (uses mock otherwise) |
| `PLAID_CLIENT_ID/SECRET` | — | Account aggregation (uses mock otherwise) |

---

## API Documentation

Interactive Swagger UI: `http://localhost:8000/api/v1/docs`

### Key Endpoints (iOS app API compatibility)

| iOS App Call | Backend Endpoint | Module |
|---|---|---|
| `POST /api/auth/login` | `POST /api/v1/auth/login/legacy` | Auth |
| `GET /api/auth/profile` | `GET /api/v1/auth/profile` | Auth |
| `POST /api/auth/settings/night-lock` | `POST /api/v1/auth/settings/night-lock` | Auth |
| `POST /api/auth/settings/nominee` | `POST /api/v1/auth/settings/nominee` | Auth |
| `GET /api/user/:id/dashboard` | `GET /api/v1/user/:id/dashboard` | Users |
| `GET /api/user/:id/goals` | `GET /api/v1/user/:id/goals` | Goals |
| `POST /api/user/:id/goals` | `POST /api/v1/user/:id/goals` | Goals |
| `GET /api/user/:id/assets` | `GET /api/v1/user/:id/assets` | Investments |
| `GET /api/user/:id/transactions` | `GET /api/v1/user/:id/transactions` | Transactions |
| `GET /api/user/:id/aggregator` | `GET /api/v1/user/:id/aggregator` | Users |
| `POST /api/action/execute` | `POST /api/v1/action/execute` | Wealth |
| `GET /api/risk/history/:id` | `GET /api/v1/risk/history/:id` | Wealth |
| `POST /api/chat/message` | `POST /api/v1/chat/message` | AI |
| `GET /api/news` | `GET /api/v1/news` | AI |
| `GET /api/chat/compliance` | `GET /api/v1/chat/compliance` | Wealth |
| `GET /api/health/all` | `GET /api/v1/health/all` | Wealth |
| `GET /api/portfolio/:id/history` | `GET /api/v1/portfolio/:id/history` | Investments |
| `POST /api/recommend/goal-projection` | `POST /api/v1/recommend/goal-projection` | Goals |

---

## Wealth Intelligence Engine

The engine (`src/modules/wealth/engines/`) runs four independent analyses:

### 1. Health Score Engine (`health-score.engine.ts`)
Produces a 0-100 score from six weighted dimensions:
- Savings Rate (max 20 pts)
- Debt Management (max 20 pts)
- Investment Quality (max 20 pts)
- Protection Coverage (max 15 pts)
- Goal Progress (max 15 pts)
- Diversification (max 10 pts)

### 2. Risk Profiler (`risk-profiler.engine.ts`)
Analyzes portfolio risk through:
- Equity/debt/gold/alternative allocation
- Single-holding concentration risk
- Negative return exposure
- Liquidity risk
- Target allocation drift (triggers rebalancing)

### 3. Recommendation Engine (`recommendation.engine.ts`)
Generates up to 8 prioritized recommendations:
- Emergency fund sizing
- 80C tax optimization
- Insurance coverage
- SIP step-up
- Expense reduction
- Goal boost
- Portfolio diversification
- Loss harvesting

### 4. Projection Engine (`projection.engine.ts`)
- Multi-scenario wealth projection (Conservative/Balanced/Optimistic)
- Goal completion simulation with compound interest
- Retirement corpus planning with inflation adjustment

---

## AI Financial Assistant

Powered by OpenAI GPT-4o with function calling:

**Capabilities:**
- Natural language financial conversations in 8 languages
- Tool calls to query user's real portfolio, goals, spending, net worth
- Streaming responses (SSE via `POST /api/v1/chat/stream`)
- Conversation history (persisted in `ChatSession` / `ChatMessage`)
- Weekly/monthly AI-generated summaries
- Rate limiting and graceful fallback when API key not configured

**Tools available to the AI:**
- `get_portfolio_summary` — live investment data
- `get_net_worth` — assets and liabilities
- `get_spending_analysis` — categorical expense analysis
- `get_goals_progress` — goal tracking
- `get_health_score` — financial health
- `simulate_goal` — compound interest projections
- `get_market_data` — live market prices
- `get_tax_saving_suggestions` — 80C/80D optimization

---

## Background Jobs (Bull Queue)

| Job | Schedule | Description |
|---|---|---|
| `recalculate-health-score` | Daily 2:00 AM | Recalculates health score for all users |
| `send-goal-reminders` | Weekly | Notifies users with off-track goals |
| `generate-weekly-summary` | Monday 8:00 AM | AI weekly reports |

---

## Security

- **JWT** access tokens (15m) + refresh tokens (7d) stored as bcrypt hashes
- **Helmet** HTTP security headers
- **Rate limiting** (100 req/min default, 10/min for login)
- **Input validation** via class-validator whitelist
- **Audit logs** for all sensitive operations
- **Fraud detection** on every wealth action (risk signals → ALLOW/WARN/BLOCK)
- **Encryption**: Sensitive fields (PAN, Aadhaar) should be encrypted at-rest
- **HTTPS**: Configure TLS termination at load balancer/reverse proxy level

---

## Database

PostgreSQL with Prisma ORM — 15 models:
`User`, `Account`, `Transaction`, `Investment`, `Goal`, `Budget`,
`ChatSession`, `ChatMessage`, `AiInsight`, `FraudEvent`, `AuditLog`,
`Notification`, `MarketDataSnapshot`, `ScheduledJob`, `FeatureFlag`

Migrations: `npm run prisma:migrate`  
Studio: `npm run prisma:studio`  
Seed: `npm run prisma:seed`  
Reset: `npm run prisma:reset`

---

## Financial Integration Interfaces

All external providers are abstracted behind interfaces in `src/modules/integrations/providers/`:

| Interface | Current Implementation | Production Implementation |
|---|---|---|
| `MarketDataProvider` | `MockMarketDataProvider` | `AlphaVantageProvider` / Yahoo Finance |
| `AccountAggregatorProvider` | `MockAggregatorProvider` | Plaid / Yodlee |

Swap providers by changing the factory in `IntegrationsModule` — zero code change needed in services.

---

## Known Limitations

1. **Market data**: Real-time prices use mock data unless `ALPHA_VANTAGE_API_KEY` is set
2. **Account aggregator**: Mock linked accounts unless Plaid credentials configured
3. **Push notifications**: APNs/FCM integration is stubbed — email notifications are functional
4. **Apple OAuth**: Requires Apple Developer account and private key configuration
5. **XIRR calculation**: Uses simplified gain% — real XIRR requires dated cash flow series
