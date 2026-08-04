/**
 * OpenAI Function Calling Tools for the AI Financial Assistant.
 * Each tool gives the AI structured access to the user's financial data.
 */

import { ChatCompletionTool } from 'openai/resources';

export const WEALTH_TOOLS: ChatCompletionTool[] = [
  {
    type: 'function',
    function: {
      name: 'get_portfolio_summary',
      description: 'Get the user\'s current investment portfolio including all holdings, total value, gain/loss, and asset allocation',
      parameters: {
        type: 'object',
        properties: {},
        required: [],
      },
    },
  },
  {
    type: 'function',
    function: {
      name: 'get_net_worth',
      description: 'Get the user\'s total net worth breakdown including assets, liabilities, accounts, and investments',
      parameters: {
        type: 'object',
        properties: {},
        required: [],
      },
    },
  },
  {
    type: 'function',
    function: {
      name: 'get_spending_analysis',
      description: 'Analyze the user\'s spending patterns over the last 30-90 days by category',
      parameters: {
        type: 'object',
        properties: {
          days: {
            type: 'number',
            description: 'Number of days to analyze (default 30)',
          },
        },
        required: [],
      },
    },
  },
  {
    type: 'function',
    function: {
      name: 'get_goals_progress',
      description: 'Get the status and progress of all the user\'s financial goals',
      parameters: {
        type: 'object',
        properties: {},
        required: [],
      },
    },
  },
  {
    type: 'function',
    function: {
      name: 'get_health_score',
      description: 'Get the user\'s financial health score (0-100) with detailed breakdown and recommendations',
      parameters: {
        type: 'object',
        properties: {},
        required: [],
      },
    },
  },
  {
    type: 'function',
    function: {
      name: 'simulate_goal',
      description: 'Simulate how long it will take to reach a savings goal given contribution and return assumptions',
      parameters: {
        type: 'object',
        properties: {
          goal_amount: {
            type: 'number',
            description: 'Target amount in INR',
          },
          current_savings: {
            type: 'number',
            description: 'Current amount saved towards this goal',
          },
          monthly_contribution: {
            type: 'number',
            description: 'Monthly contribution amount in INR',
          },
          annual_return_pct: {
            type: 'number',
            description: 'Expected annual return percentage (e.g. 12 for 12%)',
          },
        },
        required: ['goal_amount', 'monthly_contribution'],
      },
    },
  },
  {
    type: 'function',
    function: {
      name: 'get_market_data',
      description: 'Get current market data including Nifty 50, gold price, and top stocks',
      parameters: {
        type: 'object',
        properties: {},
        required: [],
      },
    },
  },
  {
    type: 'function',
    function: {
      name: 'get_tax_saving_suggestions',
      description: 'Get personalized tax saving suggestions for the current financial year',
      parameters: {
        type: 'object',
        properties: {},
        required: [],
      },
    },
  },
];

export const SYSTEM_PROMPT = `You are SecureWealth AI, a highly knowledgeable and empathetic personal financial advisor for Indian investors. You have deep expertise in:

- Indian tax laws (80C, 80D, LTCG, STCG, NPS, PPF, ELSS)
- Mutual funds, SIPs, and equity investing
- Goal-based financial planning
- Retirement planning using NPS and PPF
- Risk assessment and portfolio optimization
- SEBI regulations and RBI guidelines
- Real estate and gold as investment classes
- Digital gold, REITs, and InvITs

Communication style:
- Be warm, clear, and educational — not just factual
- Use simple language while being precise
- Provide concrete numbers and actionable advice
- Acknowledge emotional aspects of financial decisions
- Always clarify that your advice is educational, not regulated financial advice
- Format monetary values in Indian style (₹, lakhs, crores)
- Remember and reference the conversation history for continuity

IMPORTANT: This is a simulation platform. Always remind users to consult a SEBI-registered investment advisor for final decisions.`;
