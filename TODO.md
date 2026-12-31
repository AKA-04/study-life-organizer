# Status

## Phase 1: Foundation
- [x] App shell, five tabs, More, preserved tab state
- [x] Design system, light and dark, colours, text size, spacing
- [x] Arabic (right to left) and English
- [x] On-device database and settings
- [x] Sign up, sign in, reset, sync code and database rules
- [ ] Test accounts and sync against a real Supabase project (needs project)

## Phase 2: Scheduling
- [x] Tasks with steps, subject, lesson, priority, deadline, lock
- [x] Day, week, month and checklist views
- [x] Planner with weekly commitments, study hours, breaks, daily limit, deadlines
- [x] Import an existing timetable (Excel, CSV, calendar; PDF, Word and pictures by AI), reminders before classes
- [x] Import tried with a real study plan (Excel, on an emulator)
- [ ] Try reading a photo of a timetable with ChatGPT
- [x] Reschedule everything left, one task, a day or a week, with preview and approval
- [x] Import a study plan with subject, notes and breaks (read back 232 of 232 rows of a real one)

## Phase 3: Timer and notifications
- [x] Three shapes and full screen; manual, schedule and Pomodoro modes
- [x] Survives being closed; conflict choices; recorded statistics
- [x] Task alarms with actions; reminders once, hourly, daily, weekly, monthly
- [x] Floating timer window over other apps

## Phase 4: AI (not yet tried with the real ChatGPT)
- [x] Requests go to the user's own ChatGPT by share or copy, answers come back by paste; no key
- [ ] Try every AI feature with the ChatGPT app: long texts, pictures, copied answers
- [x] Optional server function (`AI_SERVER=true`) with sign-in check, limits and usage log
- [x] Tutor chats: styles, languages, files and notes as context, images, voice, search
- [x] AI plans through the same planner and approval screen
- [x] Floating assistant button; every suggestion is approved before it is saved

## Phase 5: Library
- [x] PDF, images, DOCX, PPTX, audio, video, text; folders, collections, search
- [x] Text extraction, on-device OCR for Latin letters
- [x] Lessons, formulas and definitions found by AI; answers with page sources
- [ ] Arabic OCR on the device: not offered by the OCR library, so Arabic scans need AI

## Phase 6: Advanced learning
- [x] Studio: summaries, maps, flowcharts, timelines, tables, charts; PDF and image export
- [x] Flashcards, spaced revision, quizzes, mock exams, exam plans
- Video generation is deliberately not offered.

## Phase 7: Organization and analytics
- [x] Routines, habits, shopping and other lists
- [x] Progress from recorded sessions, comparisons between periods

## Phase 8: Polish and release
- [x] Touch sizes, screen-reader labels and colour contrast checked by tests
- [x] Tablet layouts: side bar, two columns, split screen; phone on its side
- [x] Huawei: tip for letting alarms ring, ChatGPT website when its app doesn't work
- [ ] Try it on the Huawei MatePad 11.5: install, alarms, ChatGPT, OCR, voice
- [ ] A full walk through the app with TalkBack
- [ ] Try the microphone, read-aloud and camera on a real phone
- [x] Release workflow (not yet run on GitHub)
- [x] Release signing key, first GitHub release
- [x] Update pop-up at start, from the GitHub releases
