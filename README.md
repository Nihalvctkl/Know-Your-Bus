# BusKaN

BusKaN is a live bus-tracking app for small-town private buses that do not have a GPS feed. In a later step, riders on a bus will share phone GPS anonymously so people waiting at stops can see its location and ETA.

## Architecture

The planned Android tracker will share location with a FastAPI backend, while a rider-facing PWA will show bus locations and ETAs on a Leaflet/OpenStreetMap map. Supabase will provide hosted Postgres with PostGIS, anonymous authentication, and Realtime; Docker Compose provides a local PostGIS database and backend for development without Supabase.

## Run locally

Prerequisites: Docker Desktop with Docker Compose. No Supabase account is needed for local development.

1. Copy the example environment file:

   ```powershell
   Copy-Item .env.example .env
   ```

2. Build and start the local PostGIS database and backend:

   ```powershell
   docker compose up --build -d
   ```

3. Apply the initial database migration once:

   ```powershell
   Get-Content -Raw supabase\migrations\20261202000000_initial_tracking_schema.sql | docker compose exec -T db psql -U buskan -d buskan -v ON_ERROR_STOP=1
   ```

4. Check the backend at <http://localhost:8000/health>. It should return `{"status":"ok"}`.

5. Run the tests:

   ```powershell
   docker compose run --build --rm backend pytest -q
   ```

6. Stop the stack when finished:

   ```powershell
   docker compose down
   ```

The equivalent Make targets are `make start`, `make test`, and `make stop` on systems with Make installed. Local development uses the Compose PostGIS database; set `DATABASE_URL` to the Supabase pooler URL and `ENVIRONMENT=production` in the deployment environment to use Supabase instead.

## Tests

Run `docker compose run --build --rm backend pytest -q` from the project root. The health test does not require a live database connection.

## Planned build steps

1. [x] Add the initial PostGIS schema and Supabase row-level security policies.
2. Import recorded GPX routes and stop data from CSV.
3. Add backend endpoints, route map-matching, and ETA logic.
4. Build the Android rider tracker.
5. Build the PWA map for riders waiting at stops.
