# Database and security

Apply the SQL in `supabase/migrations/20261228120000_feed_growth_tracker.sql`
with Supabase migrations. It creates profiles, babies, feeding sessions,
measurements, audit events, indexes, validation constraints, and RLS.

The first super admin is provisioned by a trusted operator after the user has
registered: update that user's `profiles.is_super_admin` from a server-side
SQL session or controlled migration. Never expose that operation to the
browser and never trust editable user metadata. Parent policies use
`auth.uid()` and ownership joins; admin policies use the server-controlled
profile flag. The migration includes a security-definer helper with a fixed
search path to avoid recursive policy evaluation.

Timestamps are `timestamptz` in UTC. Weight is stored in kilograms, length in
centimetres, and formula quantity in millilitres. Original display units can
be retained by the client for presentation.
