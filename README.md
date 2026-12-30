# Studia: AI study companion

A Flutter app for secondary-school and university students. Chat with an AI tutor that knows your level and subjects, attach your notes (PDF, DOCX, PPTX, images), and get summaries, step-by-step explanations, worked solutions and quizzes with feedback.

> 🚧 In active development. See [docs/PLAN.md](docs/PLAN.md) for progress.

**Live demo:** [1903403.github.io/ai-study-assistant](https://1903403.github.io/ai-study-assistant/) (demo mode, sample data) · **Android APK:** _coming soon (GitHub Releases)_

## Tech stack

| Layer | Choice |
|---|---|
| App | Flutter 3.50 (Android, iOS, web), Riverpod, go_router |
| Auth, database, storage | Supabase (Postgres with Row Level Security) |
| AI service | Python FastAPI on Render, Gemini API behind a provider interface |
| CI/CD | GitHub Actions: checks, web demo to Pages, signed APK to Releases |

## Architecture

```
Flutter app ──(auth, data, files)──▶ Supabase   (RLS on every table)
     │
     └──(JWT)──▶ Python FastAPI (Render) ──▶ Gemini API
                 │  verifies the JWT; the only place the AI key lives
                 └──(same JWT)──▶ Supabase   (RLS still applies)
```

Feature-first folders: `lib/features/<feature>/{data,domain,presentation}`, shared code in `lib/core`. Widgets talk to repository interfaces, never to the backend directly.

## Running locally

```sh
flutter pub get

# Demo mode: fake data, no backend
flutter run -d chrome --dart-define=DEMO=true

# Real Supabase backend: copy env/example.json to env/dev.json (git-ignored)
# and fill in your project URL and publishable key
flutter run -d chrome --web-port 5000 --dart-define-from-file=env/dev.json

flutter analyze && flutter test
```

Database setup: run the SQL files in `supabase/migrations/` in filename order in the Supabase SQL Editor, then the scripts in `supabase/tests/` to prove Row Level Security works.

AI service: see [backend/README.md](backend/README.md).

## Key decisions

See [docs/DECISIONS.md](docs/DECISIONS.md), e.g. why there's one Python service and no Node, and why there's no RAG in v1.

## Credits

Fonts: [Fraunces](https://github.com/undercasetype/Fraunces) and [Plus Jakarta Sans](https://github.com/tokotype/PlusJakartaSans), both under the SIL Open Font Licence.
