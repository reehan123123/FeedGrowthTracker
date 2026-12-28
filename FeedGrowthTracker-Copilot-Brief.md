# FeedGrowthTracker — GitHub Copilot CLI End-to-End Build Brief

## Mission

Build, test, and deploy a production-ready baby feeding and growth tracking web application named **FeedGrowthTracker**.

The implementation must use **Dart/Flutter Web**, **Supabase** for authentication and PostgreSQL data storage, and **Cloudflare Pages** for hosting. Work autonomously through discovery, implementation, testing, build, and deployment preparation. Do not stop after scaffolding or after reporting a blocker that can be resolved from the repository or available tooling.

## Absolute workspace and safety boundaries

- Existing reference project (READ-ONLY): `D:\Users\Reehan.Gazge\source\repos\Parking`
- New project directory: `D:\Users\Reehan.Gazge\source\repos\FeedGrowthTracker`
- Create the new directory as a sibling of `Parking`.
- **Never modify, rename, delete, reformat, install dependencies into, or generate files inside the `Parking` directory.**
- You may inspect/read `Parking` to understand its architecture, conventions, Flutter/Dart versions, Supabase setup patterns, Cloudflare Pages deployment configuration, GitHub Actions workflows, and any reusable configuration ideas. Do not copy secrets, credentials, private keys, tokens, or production data.
- All new source code, generated files, tests, migrations, configuration, build output, and Git operations for this task must be confined to `FeedGrowthTracker`.
- Before doing anything, verify both paths and print the resolved paths. Confirm that the target is not inside the reference project and that the reference project will remain untouched.
- Do not overwrite an existing `FeedGrowthTracker` directory. If it already exists, inspect it and continue safely; preserve user work.
- Do not commit or push unless explicitly asked. Do not expose secrets in terminal output, logs, screenshots, source control, or the final report.

## Mandatory execution approach

1. Inspect the reference project thoroughly, but read-only. Record useful findings in `docs/reference-project-notes.md`, excluding secrets.
2. Inspect the local environment: Dart, Flutter, Git, Supabase CLI, Node/npm if needed, and Cloudflare tooling. Use versions compatible with the installed environment and explain any necessary version choice.
3. Create the new project in the exact target directory.
4. Produce a concise implementation plan in `docs/implementation-plan.md`, then execute it.
5. Implement the complete application, database migrations, security policies, tests, CI/deployment workflow, and documentation.
6. Run formatting, static analysis, unit/widget/integration tests that are feasible, and a production web build. Fix failures rather than merely listing them.
7. Deploy to Cloudflare Pages if valid credentials and project configuration are available. If credentials, project name, Supabase project, or required user approval are missing, finish all local work and deployment configuration, then report the exact one-time actions needed. Never invent credentials or claim a deployment succeeded when it did not.
8. Continue through all independent work even if one external step is blocked. Do not pause for routine decisions; use sensible, documented defaults.
9. At the end, provide a factual completion report: files created, architecture, tests and their actual results, build result, deployment URL if genuinely deployed, and any remaining external setup.

## Product vision

A warm, calm, motherly baby-care experience: simple enough to use one-handed during feeding, responsive on phones/tablets/desktops, accessible, and reassuring without looking childish or cluttered.

### Theme and baby-specific colors

- Ask for baby's sex when creating a baby profile: Girl, Boy, or Prefer not to say.
- Girl: use a soft blush/rose/pink accent theme.
- Boy: use a soft sky/blue accent theme.
- Prefer not to say: use a neutral lavender/peach theme.
- Keep backgrounds light, text high-contrast, controls large, and visual styling subtle. Do not make color the only way to communicate status.
- Each baby can have its own theme. Switching babies must switch the theme immediately.
- Include a polished responsive dashboard, empty states, loading states, error states, and accessible labels.

## User roles and access model

There are two application roles:

### Parent / normal registered user

- Must register or sign in through Supabase Auth before accessing private application pages.
- Can create and manage their own baby profiles.
- Can switch between babies they own or are explicitly authorized to access.
- Can record feeding sessions and enter the baby's weight and height/length measurements.
- Can see feeding-session details for their own babies: date/time, feeding method, duration, and breast side where applicable.
- Must **not** see admin-only analytics, cross-baby statistics, global dashboards, other users' babies, or other users' records.
- Do not expose another user's baby data through guessed IDs, modified API calls, URL manipulation, or direct Supabase queries.

### Super Admin

- Can view all babies and all permitted records across the application.
- Can access platform-wide statistics, charts, growth trends, feeding patterns, and operational dashboards.
- Can filter by date range, baby, age range, sex, feeding method, and other useful dimensions where the data supports it.
- Can inspect individual baby timelines and compare aggregated trends.
- Must not be able to modify a parent's records unless an explicit administrative workflow is implemented and audited. Default to read-only access to user-entered records.
- Admin role assignment must be secure. Never let a user grant themselves admin through a client-side field or editable `user_metadata`.
- Use Supabase `app_metadata` or a secure server-controlled role table/RPC. Document the exact bootstrap procedure for the first super admin. Do not hardcode an admin email or password.
- Admin access must be enforced by database policies and trusted server-side logic, not merely by hiding UI controls.

### Baby ownership and optional sharing

- Model ownership explicitly. A parent should see only babies for whom they are the owner or an explicitly authorized caregiver.
- Design the schema so caregiver invitations/sharing can be added safely later, but do not build an insecure public-sharing shortcut.
- For the first release, baby creation should make the authenticated user the owner.

## Required features

### 1. Authentication and onboarding

- Supabase email/password registration, sign-in, sign-out, session restoration, and password reset.
- Validate email and password; show clear validation and server errors.
- Protect all private routes.
- Handle expired sessions and auth state changes.
- After first sign-in, guide the user to add a baby profile.
- Do not expose Supabase service-role keys in Flutter/web code. Only the publishable/anon key may be used in the client, with RLS correctly configured.
- Keep secrets in environment variables or GitHub/Cloudflare secrets. Provide `.env.example` with placeholders only.

### 2. Baby profiles

Provide an **Add Baby** flow with at least:

- Baby name (required)
- Date of birth (required)
- Sex/theme selection: Girl, Boy, Prefer not to say
- Optional birth weight and birth length/height
- Optional profile photo, only if a secure Supabase Storage design is implemented; otherwise leave this as a documented future enhancement.
- Created/updated timestamps and owner identity.

Provide a baby selector for users with more than one baby. Make the active baby obvious. Support editing a profile and safe deletion/archive behavior. Prefer archive/soft-delete over destructive deletion; explain the consequences before any irreversible action.

### 3. Feeding tracker — primary screen

This is the most important screen. It must be quick to operate during a feed.

#### Feeding method selector

- Two clear choices: **Breast milk** and **Formula milk**.
- On opening the feeding screen, **Breast milk must always be the default selected method**, regardless of the previously selected method.
- Make the selected method visually obvious.
- Changing method updates the relevant controls immediately.

#### Breast milk session

- Show breast-side choices: **Left**, **Right**, and **Both** (Both is useful for real-world tracking; if implemented, record the duration per side or clearly record the session as both).
- Side selection must be available before starting and editable during a session only if the data model can accurately preserve side changes.
- Include a prominent **Start Feed** button.
- Starting a feed begins a stopwatch with a **10-minute default target**.
- The timer must count elapsed time accurately; do not implement it as a counter that drifts when the browser tab sleeps. Derive elapsed time from persisted start timestamp and current time.
- User can stop the feed at any time, including before 10 minutes.
- At 10 minutes, show a clear target-reached state and a gentle sound/vibration only if supported and permitted; do not force-stop the session.
- Offer **+2 min** to extend the target by two minutes per tap. The user may tap it repeatedly.
- Allow the user to stop at any time after extension.
- Save actual elapsed duration, start timestamp, end timestamp, selected side(s), target duration, and any extension information.
- Handle accidental refresh, tab closure, browser restart, and network interruption. Restore an active session safely from its stored start timestamp; prevent duplicate sessions.
- Provide pause/resume only if it can be implemented without corrupting elapsed-time calculations. Otherwise omit pause and clearly provide Stop.
- Prevent two concurrent active sessions for the same baby/user unless an explicit multi-session model is introduced.
- Ask for confirmation before discarding an active session. Do not silently lose a session.
- Clearly distinguish a completed feed from an active timer.

#### Formula milk session

- Use the same Start Feed / Stop flow and elapsed-time timer, with a 10-minute initial target and repeatable +2 min target extension.
- Provide a quantity field for the amount consumed and a unit selector (ml/oz). Do not assume the amount equals the amount prepared.
- Optional fields: formula brand/type and notes. Avoid requiring these fields for a quick feed.
- Breast-side controls must not appear for formula.
- Save start/end timestamps, actual duration, quantity consumed, unit, target duration, extensions, and optional notes.

#### Feeding history

- Display a chronological list for the selected baby.
- Each record should show local date/time, feeding method, actual duration, and (for breast milk) side(s). For formula, show consumed quantity and unit.
- Include useful date filters and pagination or lazy loading.
- Allow correcting a record with clear audit metadata (`updated_at`, and preferably an audit event). Do not silently rewrite historical values.
- Make time-zone handling explicit: persist timestamps in UTC and render in the user's local time zone.
- Prevent duplicate saves on repeated taps/network retries with an idempotency key or equivalent.

### 4. Baby measurements — weight and height/length

Provide a dedicated **Add Measurement** page/form:

- Measurement date/time (default now; editable for historical entries)
- Weight with unit selection (kg/g or lb/oz; choose a consistent canonical storage unit)
- Height/length with unit selection (cm/in; store canonically in cm)
- Optional notes
- Validate positive, plausible values and show understandable validation messages. Avoid overly restrictive medical assumptions.
- Allow parents to enter and correct measurements for their own baby.
- Keep raw measurement entry available to the parent. In the parent experience, do not show growth charts, percentiles, developmental interpretations, or platform-wide statistics; these are super-admin-only in this product's first release.
- Super Admin can see measurement history, growth charts, measurement cadence, and trends.
- Do not calculate or label medical percentiles unless a reliable, versioned clinical reference standard and age/sex calculation method have been explicitly implemented. Do not present the app as a diagnostic tool.

### 5. Parent dashboard

Keep the parent dashboard intentionally limited:

- Active baby profile and baby switcher.
- Quick Start Feed action.
- Recent feeding history with method, time, duration, and breast side (or formula quantity).
- Add measurement action.
- Parent can enter measurements, but no growth analytics/graphs or platform statistics are visible in the parent role.
- Do not show other families' data or global counts.

### 6. Super Admin dashboard and analytics

Create a distinct protected admin area with:

- Total registered users and total baby profiles.
- Feeding sessions over time (daily/weekly/monthly).
- Breast milk vs formula distribution.
- Average and distribution of feeding durations.
- Breast-side usage distribution (left/right/both), where applicable.
- Formula quantity trends by unit (normalize units before aggregating).
- Measurement-entry frequency and baby growth-over-time charts.
- Filters for date range and baby/profile dimensions.
- Individual baby timeline: feeds and measurements in chronological order.
- Data export (CSV) only if it is securely scoped and does not expose unnecessary personal information.
- Clear labels for sample size, date range, missing data, and units.
- Avoid misleading averages, mixing ml with oz, or comparing babies of different ages without context.
- Admin queries must be efficient and paginated. Prefer secure SQL views/RPCs with explicit permissions for aggregate data.
- Add audit logging for admin access/actions where practical.

### 7. Thoughtful additions

Implement only additions that are useful and safe, keeping the first version focused:

- Daily feeding summary for the selected baby (parent-visible only as simple counts/durations if consistent with the restriction that parents see feeding details; do not expose growth analytics).
- Notes for a feed or measurement.
- Empty-state guidance and first-feed onboarding.
- Local-time display and clear date grouping.
- Responsive installable PWA behavior if compatible with the chosen Flutter web setup.
- Optional reminder/notification architecture may be documented, but do not add intrusive notifications or request browser permissions without an explicit user action.
- No public baby profiles, social feed, public leaderboards, or public sharing.

## Data model and Supabase database

Design a normalized PostgreSQL schema and commit SQL migrations under `supabase/migrations/`. At minimum consider:

- `profiles`: user profile and non-authoritative display preferences.
- `babies`: baby profile, owner user ID, date of birth, sex/theme, timestamps, archived state.
- `baby_caregivers` (optional for future sharing; if included, secure it fully).
- `feeding_sessions`: baby ID, owner/creator ID, method, start/end timestamps, actual duration, target duration, extension count/seconds, breast side, formula amount/unit, notes, idempotency key, timestamps.
- `baby_measurements`: baby ID, creator ID, measured timestamp, weight canonical value/unit, length canonical value/unit, notes, timestamps.
- `audit_events` where useful.

Requirements:

- Add primary keys, foreign keys, check constraints, indexes, and sensible delete behavior.
- Use UTC `timestamptz` for timestamps.
- Store canonical measurement and quantity values consistently. Preserve original display unit if useful.
- Enforce valid combinations: breast sessions require breast-side data and must not contain formula quantity; formula sessions require quantity/unit and must not contain breast-side data.
- Validate positive duration and sensible session lifecycle (`ended_at` after `started_at` for completed sessions).
- Prevent duplicate idempotency keys within the appropriate owner/baby scope.
- Add indexes for owner/baby/date queries and admin analytics.
- Create and test Row Level Security (RLS) on every table exposed to the client.
- Parent policies must enforce ownership/caregiver access through trusted relationships, not a client-supplied owner ID.
- Parent must not be able to read other users' records, even if they know UUIDs.
- Admin access must use a trusted role claim or secure server-controlled table/policy function. Never trust a role sent from the browser.
- Be careful to avoid recursive RLS policies. Use secure `SECURITY DEFINER` functions only where needed, with fixed `search_path`, minimal grants, and reviewed SQL.
- Do not expose service-role credentials in client code or static hosting environment.
- Include migration and local setup instructions.
- Add SQL tests or an explicit RLS verification script covering allowed and denied cases for parent A, parent B, and super admin.

## Technical architecture

- Flutter Web using Dart. Follow the reference project's compatible Flutter/Dart conventions where appropriate, without modifying it.
- Use a maintainable feature-first structure, for example:
  - `lib/app/`
  - `lib/core/`
  - `lib/features/auth/`
  - `lib/features/babies/`
  - `lib/features/feeding/`
  - `lib/features/measurements/`
  - `lib/features/admin/`
  - `lib/shared/`
- Separate presentation, domain/business rules, and data access.
- Use typed models and repositories/services. Avoid giant widgets and business logic in UI components.
- Select stable, compatible packages after checking the installed Flutter/Dart versions. Keep dependencies minimal and document choices.
- Use a robust state-management approach consistent with the reference project if suitable; otherwise choose and document a mainstream Flutter approach.
- Use Supabase Flutter SDK for Auth and database access.
- Store only non-secret public Supabase configuration in the web client.
- Add proper routing and role-aware route guards, while retaining database authorization as the source of truth.
- Use a single consistent date/time abstraction and injectable clock for timer tests.
- Make the stopwatch resilient to background tabs and reloads by calculating elapsed time from timestamps, not relying on periodic timer ticks as the source of truth.
- Handle offline/network errors honestly. Do not claim a record was saved until Supabase confirms it. If local draft persistence is added, clearly distinguish pending sync from saved records.
- Provide structured logging without personal/medical data or secrets.

## Cloudflare Pages deployment

- Build Flutter Web for production and deploy the generated web output to Cloudflare Pages.
- Inspect the reference project for its actual Cloudflare Pages/GitHub Actions setup and adapt only non-secret configuration patterns.
- Add a GitHub Actions workflow in the new repository for format, analyze, tests, build, and (when configured) deployment.
- Use repository secrets/environment variables for Supabase URL, Supabase publishable/anon key, Cloudflare account ID, Cloudflare API token, and Pages project name as required by the chosen deployment method.
- Never put secrets in committed files or Flutter assets.
- Add SPA fallback/routing configuration appropriate for Cloudflare Pages.
- Ensure direct navigation/refresh on nested routes works.
- Add a deployment guide with exact commands and required secrets.
- Verify the deployed site's health and key routes if deployment is actually performed.
- Do not claim deployment succeeded without a real successful deployment result and URL.

## UI/UX expectations

- Mobile-first, responsive, touch-friendly controls.
- Feeding timer screen should prioritize the timer, selected method, side, and Start/Stop controls.
- Use large tap targets and avoid tiny icons as the only controls.
- Show timer in `mm:ss` or `hh:mm:ss` as appropriate.
- Use calm typography, soft surfaces, rounded cards, restrained shadows, and consistent spacing.
- Include clear confirmation and error states.
- Support keyboard navigation, semantic labels, focus visibility, and sufficient color contrast.
- Do not use alarming or judgmental language around feeding duration or measurements.
- Add a visible informational disclaimer: this is a tracking tool, not medical advice; consult the baby's pediatrician for health or feeding concerns.

## Testing requirements

Write meaningful automated tests. At minimum:

### Unit tests
- Timer elapsed-time calculation from timestamps.
- 10-minute default target.
- Repeated +2-minute extensions.
- Stop before target.
- Stop after target.
- Session restore after simulated app reload.
- Prevent duplicate active sessions.
- Breast/formula validation rules.
- Side selection and both-side representation.
- Formula quantity/unit normalization.
- Weight/length conversion and validation.
- Role/ownership access decisions in application logic.

### Widget tests
- Breast milk is selected by default whenever the feeding page is opened.
- Switching to formula hides breast-side controls and shows quantity controls.
- Start, +2 min, and Stop controls behave correctly.
- Baby selector changes the active profile/theme.
- Parent navigation does not show admin analytics.
- Admin navigation is visible only to authorized admin users.
- Forms show validation errors and loading/success/failure states.

### Integration/security tests
- Supabase sign-up/sign-in flow where local Supabase/test credentials are available.
- Parent A can access only Parent A's baby and records.
- Parent B cannot read Parent A's baby, feeds, or measurements by direct ID.
- A normal user cannot assign themselves super-admin.
- Super Admin can read platform analytics.
- Unauthenticated users cannot read private records.
- RLS is tested at the database layer, not only mocked in Flutter.

### Quality gates
Run and record actual output/status for:
- `dart format --output=none --set-exit-if-changed .` (or the compatible Flutter equivalent)
- `flutter analyze`
- `flutter test`
- Supabase migration/RLS checks where tooling is available
- `flutter build web --release`
- Deployment verification if deployed

Do not suppress warnings or weaken tests merely to obtain a green build. Fix root causes. If a check cannot run, state precisely why and what remains.

## Documentation deliverables

Create and maintain:

- `README.md` — product overview, screenshots placeholder, setup, run, test, build.
- `docs/reference-project-notes.md` — read-only findings from Parking; no secrets.
- `docs/implementation-plan.md` — phases and completed status.
- `docs/architecture.md` — app layers, data flow, role model, security boundaries.
- `docs/database.md` — schema, migrations, RLS policies, admin bootstrap.
- `docs/deployment-cloudflare-pages.md` — build, Pages setup, GitHub secrets, deployment and rollback.
- `docs/testing.md` — test strategy and actual commands.
- `.env.example` — placeholders only.
- `.gitignore` — exclude secrets, local config, build output, and generated files as appropriate.

## Suggested implementation phases

1. **Safety and discovery** — verify paths, inspect Parking read-only, inspect tools/versions.
2. **Foundation** — Flutter app, architecture, theme system, routing, configuration.
3. **Supabase foundation** — migrations, Auth, profiles, baby ownership, RLS.
4. **Baby profiles** — add/edit/archive/switch baby and sex-based theme.
5. **Feeding timer** — breast/formula selector, default 10-minute target, +2 minutes, stop, restore, save.
6. **Feeding history** — history list, filters, correction/audit.
7. **Measurements** — weight/height entry and history access consistent with role restrictions.
8. **Admin analytics** — secure admin role, dashboards, charts, filters, exports if safe.
9. **Polish** — responsive/accessibility, errors, loading/empty states, PWA if appropriate.
10. **Verification** — unit/widget/integration/RLS tests, format, analyze, production build.
11. **Deployment** — Cloudflare Pages and CI/CD, only when credentials/authorization exist.
12. **Handover** — docs and factual completion report.

Update the implementation plan as phases are completed. Do not mark a phase complete until its acceptance criteria and relevant tests pass.

## Acceptance criteria

The project is complete only when:

- The new app exists entirely under `FeedGrowthTracker`; `Parking` remains untouched.
- A user can register/sign in and create a baby profile.
- Baby theme automatically follows the selected sex.
- Every new opening of the feeding page defaults to Breast milk.
- Breast milk supports Left/Right/Both, a 10-minute target, repeatable +2-minute extensions, and stopping at any time.
- Formula supports a timer and consumed quantity/unit without breast-side controls.
- Active feeds survive refresh/reload without timer drift or duplicate records.
- Parent can see only their own baby's feeding details and enter measurements.
- Parent cannot access admin charts/statistics or any other family's data.
- Super Admin can securely view all-baby feeding and growth analytics.
- RLS prevents unauthorized reads/writes even when requests bypass the UI.
- Automated tests cover core timer, UI, and security behavior.
- Formatting, analysis, tests, and production build pass, or any unavoidable limitation is explicitly documented.
- Cloudflare Pages deployment is completed and verified when credentials and project access are available; otherwise all deployment configuration is ready and exact missing actions are documented.
- README and operational documentation are complete.

## Final operating instructions for Copilot

- Work inside `D:\Users\Reehan.Gazge\source\repos\FeedGrowthTracker` only.
- Treat `D:\Users\Reehan.Gazge\source\repos\Parking` as read-only reference material.
- Make reasonable engineering decisions without repeatedly asking the user.
- Never fabricate test results, credentials, deployment status, URLs, or Supabase configuration.
- Do not stop after creating a plan. Execute the plan end to end.
- If one task is blocked by missing credentials or external authorization, continue every other task that does not depend on it.
- Before finishing, inspect `git status` and confirm all changed/untracked files are confined to the new project.
- Do not commit or push unless explicitly instructed.
