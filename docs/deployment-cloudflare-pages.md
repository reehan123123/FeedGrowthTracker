# Cloudflare Pages deployment

Configure GitHub Actions secrets `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`,
`CLOUDFLARE_ACCOUNT_ID`, `CLOUDFLARE_API_TOKEN`, and
`CLOUDFLARE_PAGES_PROJECT` (or the matching repository variable). The workflow
builds Flutter web with public Supabase defines and deploys `build/web`.

Manual deployment:

```powershell
flutter pub get
flutter build web --release `
  --dart-define=SUPABASE_URL=https://your-project.supabase.co `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_replace_me
npx --yes wrangler pages deploy build/web --project-name feed-growth-tracker
```

Cloudflare Pages serves the SPA fallback through `web/_redirects`. Never put
service-role keys or Cloudflare tokens in Dart code or committed files. A
deployment URL cannot be claimed until a real authenticated deployment
succeeds.
