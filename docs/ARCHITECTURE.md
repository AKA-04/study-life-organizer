# Architecture

## Starting point

There was no earlier code: the project was created with Flutter 3.38.5 for
Android (`com.studylife.study_life_organizer`).

## Main decisions

- **The device is the source of truth.** Every screen reads the local database, so
  everything works offline. Sync copies changed rows in the background.
- **Newest edit wins.** Each row has `updated_at`; deletes are kept as marked rows
  so they reach other devices. The server numbers accepted writes and devices ask
  for numbers above their last one. A device holding one account's data refuses to
  sync with another account.
- **The planner is plain code, not AI.** `ScheduleEngine` checks overlaps, study
  hours, breaks, daily load and deadlines, and returns a proposal. Nothing is
  saved until it is approved; done and locked tasks never move. AI suggestions go
  through the same engine and approval screen.
- **The timer stores times, not ticks.** Remaining time is worked out from saved
  timestamps, so locking the phone or killing the app doesn't affect it. Its
  alarms are handed to Android in advance.
- **AI has one seam, `AiClient`.** By default `ChatGptHandoff` writes the request,
  the user carries it to their own ChatGPT and pastes the answer, and
  `handoff_request.dart` checks it. With `AI_SERVER=true` the server function
  answers instead. Prompts exist in both `handoff_request.dart` and `jobs.ts`:
  change them together.
- **Secrets stay on the server.** The app only gets the Supabase URL and
  publishable key. Only the Edge Function `ai` uses the OpenAI key. It checks who
  is asking, counts the request against that account's limits, builds the prompt
  itself and returns an error code, never the provider's message.
- **AI answers are untrusted.** The request asks for a fixed form, the app
  checks and repairs it again, and a person approves it before anything is saved.

## Folders

```
lib/
  app/              startup, routes, theme
  core/             database, settings store, notifications, shared widgets
  data/             tables' helpers, repository, sync
  features/
    dashboard/      Home, More
    scheduling/     domain/ (engine), service, screens
    timer/          domain/ (run), controller, screens
    reminders/      alarm planning, screen
    library/        subjects, lessons, files, text extraction, notes, search
    ai/             ChatGPT hand-off, client for the server function, readers for answers
    ai_tutor/       chats and what they may read
    assistant/      floating assistant, approving and applying its suggestions
    studio/         summaries, maps, charts: making, drawing, export
    revision/       flashcards, spaced revision, quizzes, exams
    life/           routines, habits, lists
    analytics/      statistics, Progress
    authentication/ account, cloud connection
    settings/       preferences, screen
  l10n/             translations
supabase/migrations/  cloud schema and access rules
supabase/functions/ai/  optional server route to OpenAI
test/               engine, timer, data, sync, and whole-app tests;
                    layout_*_test.dart open every page at phone and tablet sizes
```

## Dependencies

| Package | Why |
|---|---|
| flutter_riverpod | state |
| go_router | routes, preserved tabs |
| drift, drift_flutter | typed on-device SQLite |
| supabase_flutter | accounts and sync |
| flutter_local_notifications, timezone, flutter_timezone | alarms at local times |
| fl_chart | progress charts |
| intl, flutter_localizations | languages, dates |
| uuid | ids created offline |
| file_picker, image_picker, path, path_provider | adding and storing files |
| pdfrx, archive, xml | reading PDF, DOCX and PPTX |
| google_mlkit_text_recognition | on-device OCR |
| video_player, open_filex | playing media, opening files in other apps |
| speech_to_text, flutter_tts | voice input and spoken answers |
| gpt_markdown | formatted answers and formulas |
| pdf, share_plus | exporting and sharing |
| image | pinned only so that `pdf` compiles |

## Database

The device and the cloud hold the same tables. Each row also has `id`,
`updated_at`, `deleted`; the cloud adds `user_id` and `rev`, the device `dirty`.

| Table | Columns |
|---|---|
| subjects | name, color, icon |
| lessons | subject_id, title, chapter, page_from, page_to, description, done |
| tasks | title, description, category, subject_id, lesson_id, parent_id (step of), duration_min, break_after_min, start_at, deadline, priority, done, completed_at, locked, sort_order |
| commitments | title, weekdays (bits) or date, start_min, end_min |
| timer_sessions | task_id, subject_id, is_break, started_at, ended_at, planned_sec, actual_sec, completed |
| reminders | title, task_id, at, recurrence, enabled |

Settings, the running timer and sync positions are in a device-only key-value
table. Row Level Security limits every cloud table to its owner.

Added by the second migration: `folders`, `documents`, `document_pages`,
`collection_items`, `notes`, `studio_items`, `flashcards`, `card_reviews`,
`quizzes`, `quiz_questions`, `quiz_attempts`, `exams`, `revisions`, `habits`,
`habit_logs`, `user_lists`, `list_items`, `conversations`, `messages`. Their
columns are in `lib/core/db/database.dart`. `ai_usage` exists only in the cloud
and only the server function writes it. Files are in a private storage bucket,
in a folder named after the account.

## Navigation

Tabs: `/home`, `/schedule`, `/tutor`, `/library`, `/progress`.
Over the tabs: `/more`, `/timer`, `/reminders`, `/commitments`,
`/import-schedule`, `/plan`,
`/task/new`, `/task/:id`, `/subject/:id`, `/settings`, `/personalise`,
`/account`, `/search`, `/folder/:id`, `/document/:id`, `/note/new`, `/note/:id`,
`/make`, `/studio/:id`, `/quiz/:id`, `/quiz/:id/run`, `/attempt/:id`, `/cards`,
`/cards/review`, `/revision`, `/exam/:id`, `/life`, `/list/:id`, `/assistant`,
`/chat/new`, `/chat/:id`.

From 600 wide (and 480 high) the tabs are a side bar instead of a bottom bar.
`lib/core/widgets/wide.dart` holds the widths: pages stay centred and readable,
and card pages use two columns from 700.

## Importing a timetable

`lib/features/scheduling/import/` reads Excel (.xlsx), CSV and calendar (.ics)

A sheet with a date, a subject and a task column is a study plan: its rows keep
their subject, notes and break, never turn into weekly classes, and are saved as
unlocked study tasks, so missed ones can be planned again.
files on the phone, in a second isolate. PDF, Word and pictures go to the
`timetable` job of the server function. Both give `ClassDraft`s, which the user
corrects and ticks in `ImportScheduleScreen`; only then are weekly classes saved
as commitments and dated entries as tasks. The planner keeps those times free.

## Design system

Material 3 from one user-chosen seed colour (soft purple by default), Cairo or
Tajawal type covering both scripts, and shared spacing and corner values in
`app_theme.dart`. Subjects carry a colour that follows them through the schedule,
timer and charts. The day ribbon on Home shows the whole day as one strip.

## Roadmap

The phases and their state are in [TODO.md](../TODO.md).
