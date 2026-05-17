-- ARIA: Autonomous Incident Response Intelligence Agent
-- Run this in Supabase SQL Editor

-- Drop existing (for clean setup)
DROP TABLE IF EXISTS audit_log CASCADE;
DROP TABLE IF EXISTS actions CASCADE;
DROP TABLE IF EXISTS agent_runs CASCADE;
DROP TABLE IF EXISTS incidents CASCADE;

-- incidents: incoming enterprise alerts
CREATE TABLE incidents (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  type TEXT NOT NULL CHECK (type IN ('database','security','api','compliance','service')),
  severity TEXT NOT NULL CHECK (severity IN ('critical','high','medium','low')),
  source TEXT NOT NULL,
  title TEXT NOT NULL,
  raw_data JSONB NOT NULL DEFAULT '{}',
  status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open','triaged','investigating','resolved')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  resolved_at TIMESTAMPTZ
);

-- agent_runs: each agent's execution record
CREATE TABLE agent_runs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  incident_id UUID NOT NULL REFERENCES incidents(id) ON DELETE CASCADE,
  agent_name TEXT NOT NULL CHECK (agent_name IN ('monitor','triage','investigate','respond','audit')),
  model TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'running' CHECK (status IN ('running','done','error')),
  input JSONB NOT NULL DEFAULT '{}',
  output JSONB,
  chain_of_thought TEXT,
  duration_ms INTEGER,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- actions: what ARIA decided to do
CREATE TABLE actions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  incident_id UUID NOT NULL REFERENCES incidents(id) ON DELETE CASCADE,
  action_type TEXT NOT NULL CHECK (action_type IN ('ticket','notification','runbook','escalation')),
  priority TEXT NOT NULL CHECK (priority IN ('immediate','urgent','normal')),
  assignee TEXT,
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- audit_log: immutable record (INSERT only — never UPDATE or DELETE)
CREATE TABLE audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  incident_id UUID NOT NULL REFERENCES incidents(id) ON DELETE CASCADE,
  event TEXT NOT NULL,
  actor TEXT NOT NULL,
  details JSONB NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Indexes
CREATE INDEX idx_incidents_status ON incidents(status);
CREATE INDEX idx_incidents_severity ON incidents(severity);
CREATE INDEX idx_agent_runs_incident ON agent_runs(incident_id);
CREATE INDEX idx_actions_incident ON actions(incident_id);
CREATE INDEX idx_audit_log_incident ON audit_log(incident_id);

-- Enable Supabase Realtime
ALTER TABLE incidents REPLICA IDENTITY FULL;
ALTER TABLE agent_runs REPLICA IDENTITY FULL;
ALTER TABLE actions REPLICA IDENTITY FULL;

-- Row Level Security (open for hackathon — lock down in prod)
ALTER TABLE incidents ENABLE ROW LEVEL SECURITY;
ALTER TABLE agent_runs ENABLE ROW LEVEL SECURITY;
ALTER TABLE actions ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_log ENABLE ROW LEVEL SECURITY;

CREATE POLICY "public_read" ON incidents FOR SELECT USING (true);
CREATE POLICY "public_insert" ON incidents FOR INSERT WITH CHECK (true);
CREATE POLICY "public_update" ON incidents FOR UPDATE USING (true);
CREATE POLICY "public_read" ON agent_runs FOR SELECT USING (true);
CREATE POLICY "public_insert" ON agent_runs FOR INSERT WITH CHECK (true);
CREATE POLICY "public_update" ON agent_runs FOR UPDATE USING (true);
CREATE POLICY "public_read" ON actions FOR SELECT USING (true);
CREATE POLICY "public_insert" ON actions FOR INSERT WITH CHECK (true);
CREATE POLICY "public_read" ON audit_log FOR SELECT USING (true);
CREATE POLICY "public_insert" ON audit_log FOR INSERT WITH CHECK (true);
