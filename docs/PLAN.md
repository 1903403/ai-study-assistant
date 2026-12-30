# AI Study Assistant: plan

Secondary-school and university students chat with an AI tutor, attach notes, and get summaries, explanations, step-by-step solutions and quizzes with feedback.

## Users
A student revising from lecture notes, often on limited mobile data.

## Version 1 features
- Email sign-in
- Upload a text-based PDF or paste notes (set a page and size limit)
- Summary at three lengths, streamed to the screen
- Quiz generated from the notes, with explanations and page references
- Quiz results by topic, showing weak areas
- Ask a question about the document, with answers citing pages, or "not in your notes" when unsupported
- Saved summaries and quizzes readable offline

## Later
Scanned pages (OCR), flashcards with spaced repetition, revision reminders, Hausa/Yoruba/Igbo explanations.

## Out of scope
Payments, social features, writing assignments for students.

## Main screens
Sign in | Library | Upload | Document (Summary, Quiz, Ask) | Take quiz | Results | Progress | Settings

## Data model
| Table | Key fields |
|---|---|
| documents | id, user_id, title, page_count, status (uploaded, processing, ready, failed), error |
| chunks | id, document_id, page, text, embedding |
| summaries | id, document_id, length, content |
| quizzes | id, document_id, difficulty, created_at |
| questions | id, quiz_id, prompt, options, correct_index, explanation, page, topic |
| attempts | id, quiz_id, user_id, answers, score, finished_at |
| usage | user_id, day, request_count |

## How answers are produced
1. Extract text page by page. Reject scanned PDFs with a clear message.
2. Split into overlapping chunks that keep their page number, then store embeddings.
3. For a question, embed it and fetch the closest chunks belonging to that user and document.
4. Send only those chunks to the model, and require page citations.
5. If nothing is close enough, say so instead of guessing.

## Hard parts to get right
- Long documents: process in batches, show progress, and allow retry without duplicates
- Rate limits: per-user daily cap on the server, back-off, and a friendly message
- Quality: keep 15 to 20 test questions with known answers, and report the results in the README

## Milestones
- [x] 1. Project setup, theme, fonts, routing, splash and welcome screen, demo mode, CI, live web demo
- [x] 2. Sign up (5-step onboarding), sign in, forgot password; Supabase profiles table and RLS, with a test that one user cannot read another's data
- [ ] 3. Python FastAPI AI service: provider interface, multiple chats with memory, streamed replies, daily cap; deploy to Render
  - Built and tested with a fake AI. Left: run migration 3 and its RLS test, try it with a real Gemini key, deploy.
- [ ] 4. Uploads (PDF, DOCX, PPTX, TXT, images), text extraction, library, summaries at three lengths
- [ ] 5. Quiz generation, taking a quiz, results by topic, AI feedback
- [ ] 6. Offline reading, evaluation set, polish, README, release v1.0.0

Note: the data model and "How answers are produced" sections above predate decision 3 (no RAG in v1). The `chunks` table and embedding steps are deferred; chats and messages tables are added in milestone 3.

## Interview talking points
Why the key stays on the server; why no RAG in v1 and when to add it; how chat memory works (system prompt + rolling summary + recent window); how wrong answers are reduced; how quality is measured; streaming in Flutter.
