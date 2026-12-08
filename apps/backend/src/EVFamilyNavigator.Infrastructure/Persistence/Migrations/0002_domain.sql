-- Phase 2 — full domain schema. PostgreSQL 16 + PostGIS. Idempotent guards where cheap.
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS pgcrypto;
-- users / vehicles (0001 created minimal versions; alter to full shape)
ALTER TABLE users ADD COLUMN IF NOT EXISTS email_ciphertext bytea;
ALTER TABLE users ADD COLUMN IF NOT EXISTS home_lat double precision;
ALTER TABLE users ADD COLUMN IF NOT EXISTS home_lng double precision;
ALTER TABLE users ADD COLUMN IF NOT EXISTS home_name text;
ALTER TABLE users ADD COLUMN IF NOT EXISTS child_ages int[] NOT NULL DEFAULT '{}';
ALTER TABLE users ADD COLUMN IF NOT EXISTS preferred_connectors text NOT NULL DEFAULT 'CCS,Type2';
ALTER TABLE users ADD COLUMN IF NOT EXISTS preferred_max_walk_metres int NOT NULL DEFAULT 500;
ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS year int;
ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS plate text;
ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS usable_battery_kwh numeric(6,2);
ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS max_charge_kw numeric(6,1) NOT NULL DEFAULT 0;
ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS is_default boolean NOT NULL DEFAULT false;
ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS connector_types text NOT NULL DEFAULT 'CCS';
CREATE UNIQUE INDEX IF NOT EXISTS vehicles_one_default_per_user ON vehicles (user_id) WHERE is_default;

CREATE TABLE IF NOT EXISTS waypoints (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), trip_id uuid NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
  kind text NOT NULL, name text NOT NULL, lat double precision NOT NULL, lng double precision NOT NULL,
  address text, arrival_soc_pct numeric(4,1), departure_soc_pct numeric(4,1),
  dwell_minutes int, "order" int NOT NULL DEFAULT 0
);
CREATE INDEX IF NOT EXISTS waypoints_trip ON waypoints (trip_id, "order");
CREATE TABLE IF NOT EXISTS routes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), trip_id uuid NOT NULL UNIQUE REFERENCES trips(id) ON DELETE CASCADE,
  encoded_polyline text, distance_metres numeric(10,1) NOT NULL, duration_seconds int NOT NULL,
  duration_with_traffic_seconds int, legs jsonb NOT NULL DEFAULT '[]'
);
CREATE TABLE IF NOT EXISTS charging_sessions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES users(id),
  vehicle_id uuid NOT NULL REFERENCES vehicles(id), station_id uuid NOT NULL REFERENCES charging_stations(id),
  charger_id uuid, trip_id uuid REFERENCES trips(id) ON DELETE SET NULL,
  start_soc_pct numeric(4,1) NOT NULL, end_soc_pct numeric(4,1), target_soc_pct numeric(4,1) NOT NULL,
  energy_kwh numeric(6,2), cost_minor int, currency char(3) NOT NULL DEFAULT 'SGD',
  duration_minutes int, status text NOT NULL DEFAULT 'planned',
  started_at timestamptz NOT NULL DEFAULT now(), ended_at timestamptz
);
CREATE INDEX IF NOT EXISTS charging_sessions_user ON charging_sessions (user_id, started_at DESC);
CREATE TABLE IF NOT EXISTS family_stops (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), kind text NOT NULL, name text NOT NULL,
  lat double precision NOT NULL, lng double precision NOT NULL, address text,
  suitable_age_min int, suitable_age_max int, score numeric(3,2) NOT NULL DEFAULT 0,
  has_nursing_room boolean NOT NULL DEFAULT false, has_baby_changing boolean NOT NULL DEFAULT false,
  has_playground boolean NOT NULL DEFAULT false, is_halal boolean, average_rating numeric(2,1)
);
CREATE INDEX IF NOT EXISTS family_stops_geo ON family_stops USING GIST (ST_MakePoint(lng, lat));
CREATE TABLE IF NOT EXISTS reviews (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES users(id),
  target_kind text NOT NULL, target_id uuid NOT NULL, rating int NOT NULL CHECK (rating BETWEEN 1 AND 5),
  title text, body text, photo_urls text[] NOT NULL DEFAULT '{}', helpful_count int NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS reviews_target ON reviews (target_kind, target_id, created_at DESC);
CREATE TABLE IF NOT EXISTS favorite_locations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  kind text NOT NULL, name text NOT NULL, lat double precision NOT NULL, lng double precision NOT NULL,
  address text, reference_id uuid, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS favorites_user ON favorite_locations (user_id, created_at DESC);
CREATE TABLE IF NOT EXISTS notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  kind text NOT NULL, title text NOT NULL, body text NOT NULL, deep_link text,
  is_read boolean NOT NULL DEFAULT false, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS notifications_user ON notifications (user_id, created_at DESC) WHERE NOT is_read;
-- trips: full columns
ALTER TABLE trips ADD COLUMN IF NOT EXISTS vehicle_id uuid REFERENCES vehicles(id);
ALTER TABLE trips ADD COLUMN IF NOT EXISTS name text;
ALTER TABLE trips ADD COLUMN IF NOT EXISTS origin_lat double precision;
ALTER TABLE trips ADD COLUMN IF NOT EXISTS origin_lng double precision;
ALTER TABLE trips ADD COLUMN IF NOT EXISTS dest_lat double precision;
ALTER TABLE trips ADD COLUMN IF NOT EXISTS dest_lng double precision;
ALTER TABLE trips ADD COLUMN IF NOT EXISTS driving_minutes int;
ALTER TABLE trips ADD COLUMN IF NOT EXISTS child_ages int[] NOT NULL DEFAULT '{}';
ALTER TABLE trips ADD COLUMN IF NOT EXISTS avoid_tolls boolean NOT NULL DEFAULT false;
ALTER TABLE trips ADD COLUMN IF NOT EXISTS started_at timestamptz;
ALTER TABLE trips ADD COLUMN IF NOT EXISTS completed_at timestamptz;
ALTER TABLE trips ADD COLUMN IF NOT EXISTS start_soc_pct numeric(4,1);
ALTER TABLE trips ADD COLUMN IF NOT EXISTS min_arrival_soc_pct numeric(4,1) NOT NULL DEFAULT 20;
ALTER TABLE trips ADD COLUMN IF NOT EXISTS arrival_soc_pct numeric(4,1);
