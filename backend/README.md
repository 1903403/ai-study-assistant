# Studia AI service

FastAPI service between the app and Gemini. It verifies the student's Supabase login, applies the daily limit, builds the prompt from their profile and chat memory, and streams the reply.

| File | Job |
|---|---|
| `app/main.py` | Creates the app, `/health` |
| `app/auth.py` | Verifies the Supabase token |
| `app/chat.py` | `POST /chats/{id}/messages`, streams the reply |
| `app/memory.py` | Summarises older messages |
| `app/prompts.py` | The tutor's instructions |
| `app/database.py` | Supabase requests, made as the student |
| `app/ai/` | Provider interface, Gemini, and a fake for tests |

## Run it (Windows, Git Bash)

```sh
cd backend
python -m venv .venv
.venv/Scripts/python -m pip install -r requirements-dev.txt
cp .env.example .env      # then fill in the values
.venv/Scripts/python -m uvicorn app.main:app --port 8000
```

Set `AI_PROVIDER=fake` in `.env` to try it without a Gemini key. Then put `http://localhost:8000` in `AI_API_URL` in `env/dev.json` and run the app on port 5000.

Tests need no keys or network: `.venv/Scripts/python -m pytest`

## Deploy

`render.yaml` in the repo root describes the service. In Render: **New → Blueprint**, choose the repo, and enter the three values it asks for.
