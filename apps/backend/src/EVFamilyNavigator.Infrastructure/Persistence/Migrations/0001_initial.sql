-- Phase 1 DB architecture — PostgreSQL 16 + PostGIS. Full EF migrations in Phase 12.
-- Run: psql $DATABASE_URL -f 0001_initial.sql   (idempotent-ish: CREATE EXTENSION IF NOT EXISTS)
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  apple_sub text NOT NULL UNIQUE,
  display_name text, email_ciphertext bytea,
  home_location geography(point,4326),
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE vehicles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  make text NOT NULL, model text NOT NULL, year int, battery_kwh numeric(6,2) NOT NULL,
  efficiency_wh_per_km numeric(6,1) NOT NULL, connector_types text[] NOT NULL DEFAULT '{}',
  degradation_pct numeric(4,1) NOT NULL DEFAULT 0, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE trips (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES users(id),
  origin_name text NOT NULL, destination_name text NOT NULL,
  route_polyline geography(linestring,4326), total_minutes int, charging_minutes int,
  total_cost_minor int, currency char(3) NOT NULL DEFAULT 'SGD',
  start_soc_pct numeric(4,1), arrival_soc_pct numeric(4,1), status text NOT NULL DEFAULT 'planned',
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE charging_stations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), external_source text NOT NULL, external_id text NOT NULL,
  name text NOT NULL, location geography(point,4326) NOT NULL,
  connector_types text[] NOT NULL DEFAULT '{}', max_kw numeric(6,1),
  reliability_score numeric(3,2) NOT NULL DEFAULT 0.5, price_per_kwh_minor int,
  UNIQUE (external_source, external_id)
);
CREATE INDEX charging_stations_location_gist ON charging_stations USING GIST (location);
CREATE TABLE parking_facilities (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), name text NOT NULL,
  location geography(point,4326) NOT NULL, hourly_minor int, daily_minor int,
  ev_bays int NOT NULL DEFAULT 0, total_bays int
);
CREATE INDEX parking_location_gist ON parking_facilities USING GIST (location);
CREATE TABLE traffic_reports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), reporter_id uuid NOT NULL REFERENCES users(id),
  kind text NOT NULL, location geography(point,4326) NOT NULL,
  trust_score int NOT NULL DEFAULT 50, expires_at timestamptz NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX traffic_reports_location_gist ON traffic_reports USING GIST (location);
CREATE INDEX traffic_reports_expires ON traffic_reports (expires_at);
-- Audit log (append-only, Phase 13): who did what, when, from where. No PII in payload.
CREATE TABLE audit_log (id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, user_id uuid, action text NOT NULL, entity text, entity_id uuid, created_at timestamptz NOT NULL DEFAULT now());
