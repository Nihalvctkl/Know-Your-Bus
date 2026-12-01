# Supabase setup

Supabase is optional for local development; Docker Compose runs a local PostGIS database. Use the Supabase Free plan if you choose to create a hosted project, and do not enable paid add-ons for this setup.

1. Sign in to the Supabase dashboard and create a project named `buskan`. Choose the Free plan and a database password; save the password securely. The hosted project is not needed to run the local stack.
2. In the project, open **Database → Extensions**, search for `postgis`, and enable it. If prompted for a schema, choose `extensions`.
3. Open **Project Settings → Database → Connection string**. Select the **Session pooler** connection string and copy it. Use this as the production `DATABASE_URL`; SQLAlchemy's async driver requires the URL scheme `postgresql+asyncpg://` (replace a leading `postgresql://` if the dashboard's URL uses that scheme). Keep credentials URL-encoded.
4. Open **Project Settings → API** (or **Data API**, depending on the dashboard layout). Copy the **Project URL** into `SUPABASE_URL` and the publishable/anon key into `SUPABASE_ANON_KEY`.
5. Copy the `service_role` key into `SUPABASE_SERVICE_ROLE_KEY` only in a trusted backend/deployment secret store. It must never go into the Android app or the PWA. Do not commit `.env` or paste secret keys into source code.
6. For production, set `ENVIRONMENT=production` and set `DATABASE_URL` to the pooler connection string in the backend deployment environment. Keep the local `.env` configured for Compose when developing locally.

The initial schema and row-level security policies are in `supabase/migrations/`. This scaffold does not yet connect to Supabase Auth or Realtime. Those integrations will be added in later steps. The trip access code is stored only as a SHA-256 hash in a table that is not readable by public or authenticated client roles.

To apply the migration to the hosted project, install the Supabase CLI, then run these commands from the repository root:

```powershell
supabase login
supabase link --project-ref YOUR_PROJECT_REF
supabase db push
```

Find the project reference in **Project Settings → General**. For local Docker development, use the PowerShell migration command in the root README.
