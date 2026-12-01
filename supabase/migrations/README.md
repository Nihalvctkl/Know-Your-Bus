# Migrations

Keep schema changes here as timestamped SQL files, for example `YYYYMMDDHHMMSS_create_routes.sql`. Apply migrations in timestamp order.

The initial migration creates routes, directions, ordered stops, bus trips, hashed trip access codes, and one replaceable live-position row per trip. It enables PostGIS and row-level security. Public roles can read active routes and live trip locations but cannot write locations or read trip-code hashes; trusted server-side code will verify a trip code and write positions in a later step.

Raw GPS history and tracker identities are not stored. Each trip's latest position replaces the previous one.
