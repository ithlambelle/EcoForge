-- Supabase schema for DropQuery extension
-- Run these SQL commands in your Supabase SQL editor

-- Users table: stores user survey data and average usage
CREATE TABLE IF NOT EXISTS users (
  user_id TEXT PRIMARY KEY,
  survey_answers JSONB NOT NULL,
  average_usage INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Queries table: tracks individual AI queries
CREATE TABLE IF NOT EXISTS queries (
  id BIGSERIAL PRIMARY KEY,
  user_id TEXT REFERENCES users(user_id) ON DELETE CASCADE,
  model TEXT NOT NULL,
  water_usage DOUBLE PRECISION NOT NULL,
  timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Collective totals table: tracks total water usage across all users
CREATE TABLE IF NOT EXISTS collective_totals (
  id SERIAL PRIMARY KEY,
  total_usage DOUBLE PRECISION DEFAULT 0,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Usage is a fraction of a ml per query, so upgrade older integer columns
-- (a column used by a policy cannot be altered, so drop that policy first)
DROP POLICY IF EXISTS "Clients can add queries" ON queries;
ALTER TABLE queries ALTER COLUMN water_usage TYPE DOUBLE PRECISION;
ALTER TABLE collective_totals ALTER COLUMN total_usage TYPE DOUBLE PRECISION;

-- Indexes for better query performance
CREATE INDEX IF NOT EXISTS idx_queries_user_id ON queries(user_id);
CREATE INDEX IF NOT EXISTS idx_queries_timestamp ON queries(timestamp);
CREATE INDEX IF NOT EXISTS idx_queries_model ON queries(model);

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Triggers to auto-update updated_at
CREATE OR REPLACE TRIGGER update_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE OR REPLACE TRIGGER update_collective_totals_updated_at BEFORE UPDATE ON collective_totals
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Insert initial collective total if it doesn't exist
INSERT INTO collective_totals (total_usage)
SELECT 0
WHERE NOT EXISTS (SELECT 1 FROM collective_totals);

-- Keep the collective total in step with inserted queries.
-- SECURITY DEFINER lets the trigger update a table clients can only read.
CREATE OR REPLACE FUNCTION add_query_to_collective_total()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    UPDATE collective_totals
    SET total_usage = total_usage + NEW.water_usage
    WHERE id = (SELECT MIN(id) FROM collective_totals);
    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER add_query_to_collective_total AFTER INSERT ON queries
    FOR EACH ROW EXECUTE FUNCTION add_query_to_collective_total();

-- Row Level Security
-- The extension has no sign-in, so clients can add rows but never read, change
-- or delete anyone's survey answers or queries. Only the total is readable.
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE queries ENABLE ROW LEVEL SECURITY;
ALTER TABLE collective_totals ENABLE ROW LEVEL SECURITY;

-- Remove the old allow-everything policies
DROP POLICY IF EXISTS "Allow all operations on users" ON users;
DROP POLICY IF EXISTS "Allow all operations on queries" ON queries;
DROP POLICY IF EXISTS "Allow all operations on collective_totals" ON collective_totals;

DROP POLICY IF EXISTS "Clients can add users" ON users;
CREATE POLICY "Clients can add users" ON users
    FOR INSERT WITH CHECK (true);

DROP POLICY IF EXISTS "Clients can add queries" ON queries;
CREATE POLICY "Clients can add queries" ON queries
    FOR INSERT WITH CHECK (water_usage >= 0);

DROP POLICY IF EXISTS "Anyone can read the collective total" ON collective_totals;
CREATE POLICY "Anyone can read the collective total" ON collective_totals
    FOR SELECT USING (true);
