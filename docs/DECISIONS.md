# Decisions

Each entry: the choice, the options considered, and why. Newest at the bottom.

## 1. Upgrade Flutter to current stable (2026-12-28)
- **Options:** stay on Flutter 3.24.3 and pin old package versions, or upgrade.
- **Chosen:** upgrade to the stable channel.
- **Why:** current Riverpod, go_router and supabase_flutter need a newer Dart SDK. Pinning old versions is fragile and looks dated in a portfolio.

## 2. One Python FastAPI service for AI; no Node.js (2026-12-28)
- **Options:** (a) Node API + separate Python AI service; (b) Supabase Edge Functions (TypeScript) only; (c) Flutter → Supabase directly for auth/data/storage, plus one Python FastAPI service for AI.
- **Chosen:** (c).
- **Why:** one server to host and explain. Python has the best libraries for extracting text from PDF, DOCX and PPTX. Supabase Row Level Security protects data the app reads directly, so a separate CRUD API adds nothing.
- **Trade-off:** the AI service must verify the Supabase JWT on every request itself.

## 3. No RAG in version 1 (2026-12-28)
- **Options:** pgvector RAG (chunks + embeddings + retrieval), or send the whole extracted text with page markers.
- **Chosen:** send the whole text, with a cap of about 60 pages per file.
- **Why:** Gemini Flash models have very long context windows; typical notes fit easily. Simpler pipeline, no retrieval misses, and `[Page n]` markers still allow page citations.
- **Revisit when:** users upload whole textbooks, or token costs or limits become a problem.

## 4. Gemini free tier behind a provider interface (2026-12-28)
- **Why:** free, multimodal (reads photos of maths problems), long context. The interface lets us swap to Groq, OpenAI or Claude by changing one class.
- **Caveat:** free-tier content may be used by Google to improve its products. The app must tell users this.

## 5. Hosting (2026-12-28)
- Web demo (demo mode) → GitHub Pages. APK → built by GitHub Actions, downloaded from GitHub Releases.
- Database, auth, storage → Supabase cloud.
- Python AI service → Render free tier (sleeps when idle, ~30–50 s cold start). Google Cloud Run is the upgrade path if cold starts hurt.

## 6. Product shape (2026-12-28)
- Launch: native splash → short animated logo → welcome screen (feature carousel + Sign up / Sign in). Signed-in users skip to Home.
- Sign-up in 5 steps: name → level (secondary/university) → level details → AI preferences → email and password.
- Multiple chats, each with its own memory and optional attached notes.
- AI memory: profile-based system prompt + rolling summary of older messages + last ~20 messages + attached notes (marked as content, not instructions).
- Design: palette #6F5849 / #A78B71 / #E5BF89 / #F6EBCE; Fraunces (headings) + Plus Jakarta Sans (body), bundled as assets; Cupertino touches on iOS.

## 7. material_ui and cupertino_ui packages (2026-12-28)
- **Context:** since Flutter 3.47, `package:flutter/material.dart` and `cupertino.dart` are deprecated; the widgets moved to the official `material_ui` and `cupertino_ui` packages (publisher: flutter.dev, BSD-3).
- **Chosen:** depend on both and import `package:material_ui/material_ui.dart` / `package:cupertino_ui/cupertino_ui.dart` everywhere.
- **Why:** deprecation notices fail `flutter analyze` in CI, and the new packages are where Material/Cupertino fixes ship.

## 8. Profile created by a database trigger from sign-up metadata (2026-12-29)
- **Options:** (a) sign up, then insert the profile from the app in a second request; (b) send the onboarding answers as user metadata in `signUp` and let a `security definer` trigger insert the `profiles` row.
- **Chosen:** (b).
- **Why:** account and profile are created in one transaction, so a half-created account (user without profile) can't exist. It also works when "Confirm email" is on, where the app has no session yet and couldn't insert under RLS.
- **Trade-off:** validation is duplicated (app validators + database `check` constraints). The database checks are the real guard; the app's are for friendly messages.

## 9. RLS verified with a SQL test script (2026-12-29)
- `supabase/tests/rls_profiles_test.sql` impersonates two users exactly as PostgREST does (role `authenticated` + `request.jwt.claims`) and asserts 7 rules, then cleans up.
- **Why not a Dart test against the live project:** it would need real accounts, network and secrets in CI. The SQL test checks the policies themselves, which is what matters. It can move to pgTAP + `supabase test db` in CI later.

## 10. Password reset via deep link (2026-12-29)
- Reset emails link to `com.abdulsalam.studia://reset-password` on phones (registered in AndroidManifest.xml / Info.plist) and to the page's origin on web. supabase_flutter turns the link into a recovery session; the router opens "Choose a new password" on the recovery event.
- Both URLs must be in Supabase → Authentication → URL Configuration → Redirect URLs.

## 11. Supabase publishable key (2026-12-29)
- supabase_flutter 2.18 deprecates `anonKey` in favour of `publishableKey` (`sb_publishable_…`). Config names follow: `SUPABASE_PUBLISHABLE_KEY` in `env/*.json` and GitHub Secrets.

## 12. Explicit table grants alongside RLS (2026-12-30)
- **Context:** the RLS test failed on the real project with `permission denied for table profiles`. Policies choose which rows a role can reach, but the role also needs a `GRANT` on the table, and this project does not add one automatically.
- **Chosen:** every table's migration states its own grants. For `profiles`: `select, update` for `authenticated`, nothing for `anon`.
- **Why:** least privilege, and the same result on every Supabase project. It is a second migration because the first had already been run.

## 13. Sharper secondary text (2026-12-30)
- **Context:** the app rendered at full phone resolution, but subtitles, labels and hints looked soft: thin, pale and partly transparent (4.3:1 contrast on cream, below the 4.5:1 WCAG AA minimum).
- **Chosen:** body text in Medium (500) instead of Regular, a deeper shade of the same brown for secondary text (6.7:1), and solid cream instead of 75-80% cream on the dark panels.
- **Unchanged:** fonts, sizes, spacing, layout and wording.

## 14. The AI service acts as the student, with no Supabase secret key (2026-12-30)
- **Options:** (a) give the Python service Supabase's secret key, which bypasses RLS; (b) forward the student's own token on every database request.
- **Chosen:** (b). The service first verifies the token (ES256 signature against the project's public keys, issuer, audience, expiry).
- **Why:** RLS keeps protecting the data even if the service has a bug, and Gemini's key is the only secret on Render.
- **Trade-off:** a few extra web requests to Supabase per message.

## 15. Daily limit enforced in the database (2026-12-30)
- `use_daily_message()` checks and adds in one SQL statement, so two requests at the same moment can't both take the last message. Students can read their count but not change it. The day changes at midnight Nigerian time.
- Every attempt counts, including failed ones, because each uses the shared AI quota.

## 16. Chat memory: summary plus recent messages (2026-12-30)
- Once a chat has more than 30 unsummarised messages, all but the newest 20 are folded into a summary stored on the chat. This runs after the reply is sent, so nobody waits for it, and costs about one extra AI call per ten messages.
- If summarising fails, the messages stay unsummarised and the next reply tries again.

## 17. Streaming with Server-Sent Events (2026-12-30)
- **Options:** WebSockets, Supabase Realtime, or SSE over a normal POST.
- **Chosen:** SSE. Replies only flow one way, and it works with plain HTTP on web and Android.
- The app chooses each question's id. Retrying after a dropped connection can't save it twice, and returns the answer if it was already saved. Stop closes the connection and the server keeps the partial answer.

## 18. Gemini model (2026-12-30)
- `gemini-3.8-flash` by default: stable and free of charge on the free tier per Google's pricing page. Set by `GEMINI_MODEL`, so it can change without a code change.

## 19. gpt_markdown for replies (2026-12-30)
- Renders Markdown and LaTeX, supports web and Android, BSD-3, and 1.4+ uses `material_ui` so it follows our theme (1.3 doesn't). Images in AI text are never downloaded, because an image address could leak what a student wrote.
- It adds about 2 MB to the web download, so the chat screen is loaded only when a chat is first opened (`chat_page.dart`).
