-- Database initialization for Docker PostgreSQL

CREATE SCHEMA IF NOT EXISTS public;

CREATE TABLE IF NOT EXISTS public.raw_events (
    event_id VARCHAR(100) PRIMARY KEY,
    user_id VARCHAR(100) NOT NULL,
    event_type VARCHAR(50) NOT NULL,
    event_timestamp TIMESTAMP NOT NULL,
    properties JSONB,
    received_at TIMESTAMP DEFAULT NOW(),
    _loaded_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.raw_users (
    user_id VARCHAR(100) PRIMARY KEY,
    email VARCHAR(255) NOT NULL,
    company_name VARCHAR(255),
    company_size VARCHAR(50),
    plan_tier VARCHAR(50),
    country_code VARCHAR(5),
    timezone VARCHAR(50) DEFAULT 'UTC',
    created_at TIMESTAMP NOT NULL,
    updated_at TIMESTAMP DEFAULT NOW(),
    is_active BOOLEAN DEFAULT TRUE,
    _loaded_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.raw_subscriptions (
    subscription_id VARCHAR(100) PRIMARY KEY,
    user_id VARCHAR(100) NOT NULL,
    plan_id VARCHAR(50) NOT NULL,
    status VARCHAR(50) NOT NULL,
    started_at TIMESTAMP NOT NULL,
    canceled_at TIMESTAMP,
    current_period_start TIMESTAMP,
    current_period_end TIMESTAMP,
    trial_start TIMESTAMP,
    trial_end TIMESTAMP,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    _loaded_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.raw_payments (
    payment_id VARCHAR(100) PRIMARY KEY,
    subscription_id VARCHAR(100),
    user_id VARCHAR(100) NOT NULL,
    amount_cents INTEGER NOT NULL,
    currency VARCHAR(10) DEFAULT 'usd',
    status VARCHAR(50) NOT NULL,
    payment_method VARCHAR(50),
    failure_reason VARCHAR(255),
    refund_reason VARCHAR(255),
    created_at TIMESTAMP DEFAULT NOW(),
    _loaded_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.raw_plans (
    plan_id VARCHAR(50) PRIMARY KEY,
    plan_name VARCHAR(100) NOT NULL,
    price_cents INTEGER NOT NULL,
    billing_interval VARCHAR(20) DEFAULT 'monthly',
    features JSONB,
    max_users INTEGER,
    max_storage_gb INTEGER,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    _loaded_at TIMESTAMP DEFAULT NOW()
);

CREATE SCHEMA IF NOT EXISTS analytics;
CREATE SCHEMA IF NOT EXISTS snapshots;

INSERT INTO public.raw_plans (plan_id, plan_name, price_cents, billing_interval, features, max_users, max_storage_gb) VALUES
    ('plan_free', 'Free', 0, 'monthly', '["basic_analytics"]', 1, 1),
    ('plan_starter', 'Starter', 2900, 'monthly', '["basic_analytics", "api_access"]', 5, 10),
    ('plan_pro', 'Professional', 9900, 'monthly', '["advanced_reports", "api_access", "webhooks"]', 25, 100),
    ('plan_enterprise', 'Enterprise', 29900, 'monthly', '["all_features", "sso", "audit_log"]', 999, 1000)
ON CONFLICT (plan_id) DO NOTHING;
