# frozen_string_literal: true

require "rails_helper"

# The API's contract, generated from the request specs in spec/openapi
# (`bin/openapi` writes swagger/openapi.yaml, which is committed). The app's
# types are generated from that file (openapi-typescript), so no client writes
# a response type by hand (ADR 0001, docs/decisions.md "The API's contract is
# OpenAPI"). CI fails when the committed file is out of date.
#
# Schemas are strict (additionalProperties: false): a field added to a
# response without being added here fails its spec, so the contract cannot
# fall behind the code. The behaviour (ownership, validation, balances) is
# specified in spec/requests; these specs are about the shape.
RSpec.configure do |config|
  config.openapi_root = Rails.root.join("swagger").to_s
  config.openapi_format = :yaml
  config.openapi_strict_schema_validation = false

  nullable = ->(schema) { schema.merge(nullable: true) }
  ref = ->(name) { { "$ref" => "#/components/schemas/#{name}" } }
  money = { type: :number, description: "Tenge; the API keeps two decimals" }
  date = { type: :string, format: :date }
  color = { type: :string, pattern: "^#[0-9A-Fa-f]{6}$" }
  kind = { type: :string, enum: %w[expense income] }
  account_type = { type: :string, enum: %w[cash card savings investment] }
  frequency = { type: :string, enum: %w[daily weekly monthly yearly] }
  period_range = {
    type: :object, additionalProperties: false,
    properties: { start_date: date, end_date: date },
    required: %w[start_date end_date]
  }

  config.openapi_specs = {
    "openapi.yaml" => {
      openapi: "3.0.3",
      info: {
        title: "Budget API",
        version: "1",
        description: "The JSON API the Budget app calls (iOS and Android); the site signs in through it too. " \
                     "Amounts are in tenge (KZT), dates are ISO dates in the person's own calendar."
      },
      # Requests in these specs go to /api/v1/..., as in production; a client's
      # base URL ends in /api/v1 (https://budget.hokage.dev/api/v1).
      servers: [ { url: "/api/v1" } ],
      components: {
        securitySchemes: {
          # The phone app: the JWT a confirmed Telegram sign-in hands over,
          # kept in expo-secure-store.
          bearer: { type: :http, scheme: :bearer, bearerFormat: "JWT" },
          # The web (the site's sign-in, ADR 0002): the session cookie from
          # POST /auth/telegram/{token}/session, with X-CSRF-Token on every change.
          cookie: { type: :apiKey, in: :cookie, name: "_budget_session" },
          # A program that adds expenses for one person (IntegrationToken);
          # opens /import only.
          integration: { type: :http, scheme: :bearer }
        },
        schemas: {
          Error: {
            type: :object, additionalProperties: false,
            properties: { error: { type: :string } },
            required: %w[error]
          },
          Errors: {
            type: :object, additionalProperties: false,
            description: "Validation failed: one message per problem, in the API's language.",
            properties: { errors: { type: :array, items: { type: :string } } },
            required: %w[errors]
          },
          User: {
            type: :object, additionalProperties: false,
            properties: {
              id: { type: :integer }, name: { type: :string },
              default_currency: { type: :string, enum: %w[KZT] },
              created_at: { type: :string, format: "date-time" },
              telegram_username: nullable.({ type: :string })
            },
            required: %w[id name default_currency created_at telegram_username]
          },
          Account: {
            type: :object, additionalProperties: false,
            properties: {
              id: { type: :integer }, name: { type: :string }, account_type: account_type,
              currency: { type: :string, enum: %w[KZT] }, color: color, icon: { type: :string },
              balance: money
            },
            required: %w[id name account_type currency color icon balance]
          },
          AccountInput: {
            type: :object, additionalProperties: false,
            properties: {
              name: { type: :string, maxLength: 50 }, account_type: account_type, balance: { type: :number },
              currency: { type: :string, enum: %w[KZT] }, color: color, icon: { type: :string }
            }
          },
          Subcategory: {
            type: :object, additionalProperties: false,
            properties: {
              id: { type: :integer }, name: { type: :string }, category_type: kind, color: color,
              icon: { type: :string }, is_default: nullable.({ type: :boolean }),
              parent_id: nullable.({ type: :integer })
            },
            required: %w[id name category_type color icon is_default parent_id]
          },
          Category: {
            type: :object, additionalProperties: false,
            description: "A category; a top-level one lists its subcategories (one level deep), " \
                         "a subcategory has null there.",
            properties: {
              id: { type: :integer }, name: { type: :string }, category_type: kind, color: color,
              icon: { type: :string }, is_default: nullable.({ type: :boolean }),
              parent_id: nullable.({ type: :integer }),
              subcategories: nullable.({ type: :array, items: ref.("Subcategory") })
            },
            required: %w[id name category_type color icon is_default parent_id subcategories]
          },
          CategoryInput: {
            type: :object, additionalProperties: false,
            properties: {
              name: { type: :string, maxLength: 50 }, category_type: kind, color: color,
              icon: { type: :string }, parent_id: nullable.({ type: :integer })
            }
          },
          CategoryRef: {
            type: :object, additionalProperties: false,
            properties: { id: { type: :integer }, name: { type: :string }, color: color, icon: { type: :string } },
            required: %w[id name color icon]
          },
          AccountRef: {
            type: :object, additionalProperties: false,
            properties: {
              id: { type: :integer }, name: { type: :string }, account_type: account_type, color: color
            },
            required: %w[id name account_type color]
          },
          Transaction: {
            type: :object, additionalProperties: false,
            properties: {
              id: { type: :integer }, transaction_type: kind, currency: { type: :string, enum: %w[KZT] },
              description: nullable.({ type: :string }), transaction_date: date,
              created_at: { type: :string, format: "date-time" },
              amount: money, converted_amount: money, cashback_amount: nullable.(money),
              category: nullable.(ref.("CategoryRef")), account: nullable.(ref.("AccountRef"))
            },
            required: %w[id transaction_type currency description transaction_date created_at amount
                         converted_amount cashback_amount category account]
          },
          TransactionInput: {
            type: :object, additionalProperties: false,
            properties: {
              account_id: nullable.({ type: :integer }), category_id: { type: :integer },
              transaction_type: kind, amount: { type: :number }, currency: { type: :string, enum: %w[KZT] },
              description: nullable.({ type: :string }), transaction_date: date,
              cashback_amount: nullable.({ type: :number })
            }
          },
          Transfer: {
            type: :object, additionalProperties: false,
            properties: {
              id: { type: :integer }, currency: { type: :string, enum: %w[KZT] },
              description: nullable.({ type: :string }), transfer_date: date,
              created_at: { type: :string, format: "date-time" }, amount: money,
              from_account: nullable.(ref.("AccountRef")), to_account: nullable.(ref.("AccountRef"))
            },
            required: %w[id currency description transfer_date created_at amount from_account to_account]
          },
          TransferInput: {
            type: :object, additionalProperties: false,
            properties: {
              from_account_id: { type: :integer }, to_account_id: { type: :integer }, amount: { type: :number },
              currency: { type: :string, enum: %w[KZT] }, description: nullable.({ type: :string }),
              transfer_date: date
            }
          },
          Budget: {
            type: :object, additionalProperties: false,
            properties: {
              id: { type: :integer }, amount: money, currency: { type: :string, enum: %w[KZT] },
              period: { type: :string, enum: %w[monthly weekly yearly] }, start_date: date,
              category: ref.("CategoryRef"),
              spent_amount: money, remaining_amount: money,
              progress_percentage: { type: :number, description: "0–100, capped at 100" },
              exceeded: { type: :boolean }
            },
            required: %w[id amount currency period start_date category spent_amount remaining_amount
                         progress_percentage exceeded]
          },
          BudgetInput: {
            type: :object, additionalProperties: false,
            properties: {
              category_id: { type: :integer }, amount: { type: :number },
              currency: { type: :string, enum: %w[KZT] },
              period: { type: :string, enum: %w[monthly weekly yearly] }, start_date: date
            }
          },
          Goal: {
            type: :object, additionalProperties: false,
            properties: {
              id: { type: :integer }, name: { type: :string }, currency: { type: :string, enum: %w[KZT] },
              target_amount: money, current_amount: money, deadline: nullable.(date), color: color,
              icon: nullable.({ type: :string }), created_at: { type: :string, format: "date-time" },
              progress_percentage: { type: :number, description: "0–100, capped at 100" },
              remaining_amount: money, completed: { type: :boolean },
              days_remaining: nullable.({ type: :integer, description: "Days to the deadline; negative once it has passed" })
            },
            required: %w[id name currency target_amount current_amount deadline color icon created_at
                         progress_percentage remaining_amount completed days_remaining]
          },
          GoalInput: {
            type: :object, additionalProperties: false,
            properties: {
              name: { type: :string, maxLength: 100 }, target_amount: { type: :number },
              current_amount: { type: :number }, currency: { type: :string, enum: %w[KZT] },
              deadline: nullable.(date), color: color, icon: { type: :string }
            }
          },
          RecurringTransaction: {
            type: :object, additionalProperties: false,
            properties: {
              id: { type: :integer }, transaction_type: kind, amount: money,
              currency: { type: :string, enum: %w[KZT] }, description: nullable.({ type: :string }),
              frequency: frequency, next_date: date, is_active: nullable.({ type: :boolean }),
              category: ref.("CategoryRef"),
              account: nullable.({
                type: :object, additionalProperties: false,
                properties: { id: { type: :integer }, name: { type: :string } },
                required: %w[id name]
              })
            },
            required: %w[id transaction_type amount currency description frequency next_date is_active
                         category account]
          },
          RecurringTransactionInput: {
            type: :object, additionalProperties: false,
            properties: {
              account_id: nullable.({ type: :integer }), category_id: { type: :integer },
              transaction_type: kind, amount: { type: :number }, currency: { type: :string, enum: %w[KZT] },
              description: nullable.({ type: :string }), frequency: frequency, next_date: date,
              is_active: { type: :boolean }
            }
          },
          Dashboard: {
            type: :object, additionalProperties: false,
            properties: {
              balance: {
                type: :object, additionalProperties: false,
                properties: {
                  total_income: money, total_expense: money,
                  balance: { type: :number, description: "The sum of the accounts' balances" },
                  currency: { type: :string }
                },
                required: %w[total_income total_expense balance currency]
              },
              this_month: {
                type: :object, additionalProperties: false,
                properties: { income: money, expense: money, transaction_count: { type: :integer } },
                required: %w[income expense transaction_count]
              },
              recent_transactions: { type: :array, items: ref.("Transaction") }
            },
            required: %w[balance this_month recent_transactions]
          },
          CategoryAmount: {
            type: :object, additionalProperties: false,
            properties: {
              category_id: { type: :integer }, category_name: { type: :string }, category_color: color,
              category_icon: { type: :string }, parent_id: nullable.({ type: :integer }),
              parent_name: nullable.({ type: :string }), parent_color: nullable.(color),
              parent_icon: nullable.({ type: :string }), amount: money,
              percentage: { type: :number, description: "Share of the total, one decimal" }
            },
            required: %w[category_id category_name category_color category_icon parent_id parent_name
                         parent_color parent_icon amount percentage]
          },
          CategoryBreakdown: {
            type: :object, additionalProperties: false,
            properties: {
              data: { type: :array, items: ref.("CategoryAmount") },
              total: money,
              period: period_range
            },
            required: %w[data total period]
          },
          PeriodAmount: {
            type: :object, additionalProperties: false,
            properties: {
              period: { type: :string, description: "2026-12 (monthly), 2026-W50, 2026-12-15 or 2026" },
              label: { type: :string, description: "English; a client formats `period` in its own language" },
              income: money, expense: money
            },
            required: %w[period label income expense]
          },
          Summary: {
            type: :object, additionalProperties: false,
            properties: {
              income: money, expense: money, cashback: money, net_expense: money,
              balance: { type: :number, description: "income − expense + cashback" },
              transaction_count: { type: :integer },
              period: period_range
            },
            required: %w[income expense cashback net_expense balance transaction_count period]
          },
          TelegramStatus: {
            type: :object, additionalProperties: false,
            properties: { enabled: { type: :boolean }, bot: nullable.({ type: :string }) },
            required: %w[enabled bot]
          },
          TelegramStart: {
            type: :object, additionalProperties: false,
            properties: {
              url: { type: :string },
              code: { type: :string, pattern: "^[1-9][0-9]$",
                      description: "Two digits to show; the person presses them in the bot (number matching)" },
              expires_in: { type: :integer }
            },
            required: %w[url code expires_in]
          },
          TelegramPoll: {
            type: :object, additionalProperties: false,
            properties: {
              status: { type: :string, enum: %w[pending confirmed rejected expired] },
              token: { type: :string, description: "The JWT, once, on confirmed (the phone's poll)" },
              csrf_token: { type: :string, description: "The new session's CSRF token (the web's poll)" },
              user: ref.("User")
            },
            required: %w[status]
          }
        }
      }
    }
  }
end
