# Architecture

The Flutter web client is organized around a small application controller and
typed domain models. `lib/core` contains configuration, validation, timer
calculation, and persistence primitives; `lib/app.dart` contains the responsive
presentation shell. Supabase is initialized only when public compile-time
configuration is present. The browser never receives a service-role key.

The client uses repositories for auth and records. Production writes go through
Supabase tables protected by RLS. Demo mode uses local preferences and is
explicitly labeled; it is not an authorization boundary and is not for
production data.

Parent routes expose only babies and records returned for the signed-in user.
Admin navigation is additionally gated by a server-provided role claim and the
database policies in `supabase/migrations`. UI hiding is convenience only; RLS
is the security boundary.
