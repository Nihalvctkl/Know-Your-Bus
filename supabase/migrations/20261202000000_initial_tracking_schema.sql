CREATE SCHEMA IF NOT EXISTS extensions;
CREATE EXTENSION IF NOT EXISTS postgis WITH SCHEMA extensions;
SET search_path = public, extensions;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
        CREATE ROLE anon NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN
        CREATE ROLE authenticated NOLOGIN;
    END IF;
END
$$;

CREATE TABLE public.routes (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    name text NOT NULL CHECK (btrim(name) <> ''),
    description text,
    is_active boolean NOT NULL DEFAULT true,
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.stops (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    name text NOT NULL CHECK (btrim(name) <> ''),
    location geography(Point, 4326) NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.route_directions (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    route_id uuid NOT NULL REFERENCES public.routes(id) ON DELETE CASCADE,
    name text NOT NULL CHECK (btrim(name) <> ''),
    created_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE (route_id, name)
);

CREATE TABLE public.route_stops (
    direction_id uuid NOT NULL REFERENCES public.route_directions(id) ON DELETE CASCADE,
    stop_id uuid NOT NULL REFERENCES public.stops(id) ON DELETE RESTRICT,
    stop_order integer NOT NULL CHECK (stop_order > 0),
    PRIMARY KEY (direction_id, stop_order)
);

CREATE INDEX route_stops_stop_id_idx ON public.route_stops(stop_id);
CREATE INDEX stops_location_gix ON public.stops USING GIST (location);

CREATE TABLE public.bus_trips (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    direction_id uuid NOT NULL REFERENCES public.route_directions(id) ON DELETE RESTRICT,
    started_at timestamptz NOT NULL DEFAULT now(),
    ended_at timestamptz,
    CHECK (ended_at IS NULL OR ended_at >= started_at)
);

CREATE INDEX bus_trips_active_direction_idx
    ON public.bus_trips(direction_id, started_at DESC)
    WHERE ended_at IS NULL;

CREATE TABLE public.trip_access_codes (
    trip_id uuid PRIMARY KEY REFERENCES public.bus_trips(id) ON DELETE CASCADE,
    code_hash bytea NOT NULL UNIQUE CHECK (octet_length(code_hash) = 32),
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.live_positions (
    trip_id uuid PRIMARY KEY REFERENCES public.bus_trips(id) ON DELETE CASCADE,
    location geography(Point, 4326) NOT NULL,
    observed_at timestamptz NOT NULL,
    received_at timestamptz NOT NULL DEFAULT now(),
    accuracy_m double precision CHECK (accuracy_m IS NULL OR accuracy_m >= 0)
);

CREATE INDEX live_positions_location_gix
    ON public.live_positions USING GIST (location);

ALTER TABLE public.routes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.stops ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.route_directions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.route_stops ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bus_trips ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.trip_access_codes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.live_positions ENABLE ROW LEVEL SECURITY;

CREATE POLICY public_read_routes
    ON public.routes FOR SELECT TO anon, authenticated
    USING (is_active);

CREATE POLICY public_read_stops
    ON public.stops FOR SELECT TO anon, authenticated
    USING (true);

CREATE POLICY public_read_active_route_directions
    ON public.route_directions FOR SELECT TO anon, authenticated
    USING (
        EXISTS (
            SELECT 1
            FROM public.routes
            WHERE routes.id = route_directions.route_id
              AND routes.is_active
        )
    );

CREATE POLICY public_read_active_route_stops
    ON public.route_stops FOR SELECT TO anon, authenticated
    USING (
        EXISTS (
            SELECT 1
            FROM public.route_directions
            JOIN public.routes ON routes.id = route_directions.route_id
            WHERE route_directions.id = route_stops.direction_id
              AND routes.is_active
        )
    );

CREATE POLICY public_read_active_trips
    ON public.bus_trips FOR SELECT TO anon, authenticated
    USING (ended_at IS NULL);

CREATE POLICY public_read_active_trip_positions
    ON public.live_positions FOR SELECT TO anon, authenticated
    USING (
        EXISTS (
            SELECT 1
            FROM public.bus_trips
            WHERE bus_trips.id = live_positions.trip_id
              AND bus_trips.ended_at IS NULL
        )
    );

REVOKE ALL ON
    public.routes,
    public.stops,
    public.route_directions,
    public.route_stops,
    public.bus_trips,
    public.live_positions
FROM PUBLIC, anon, authenticated;
REVOKE ALL ON public.trip_access_codes FROM PUBLIC, anon, authenticated;

GRANT USAGE ON SCHEMA public, extensions TO anon, authenticated;
GRANT SELECT ON
    public.routes,
    public.stops,
    public.route_directions,
    public.route_stops,
    public.bus_trips,
    public.live_positions
TO anon, authenticated;

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
        GRANT USAGE ON SCHEMA public, extensions TO service_role;
        GRANT ALL ON
            public.routes,
            public.stops,
            public.route_directions,
            public.route_stops,
            public.bus_trips,
            public.trip_access_codes,
            public.live_positions
        TO service_role;
    END IF;
END
$$;
