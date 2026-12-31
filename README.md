# Study & Life Organizer

An Android study planner in Arabic and English: a schedule that checks itself, a
focus timer that keeps time while the phone is locked, alarms, a library that
reads your files, flashcards, quizzes, exam plans, a study studio, habits and
lists, and progress built only from what you actually did. All of that works
offline. Signing in adds sync. An AI tutor answers from your own files through
your own ChatGPT, without a key.

What is finished and what is not: [TODO.md](TODO.md).
How it is built: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Run it

Needs Flutter 3.38 and the Android SDK.

```
flutter pub get
flutter run
```

Without configuration the app runs fully on the device and says that cloud sync
is not set up.

## Import a timetable you already have

More > Import my schedule. Excel (.xlsx), CSV and calendar (.ics) files are read

A study plan works too: with the columns Date, Start, End, Subject and Task (and,
if you like, Break after and Notes), every row becomes a study task and missing
subjects are created. Study times that have passed are listed but not ticked.
on the phone. PDF, Word (.docx) and photos are read with ChatGPT. Everything
found is shown first, and only what you tick is added.

## Turn on accounts and sync

1. Create a Supabase project. In its SQL editor run the two files in
   `supabase/migrations/`, oldest first.
2. Copy `.env.example` to `.env` and fill in the project URL and the
   **publishable** key.
3. `flutter run --dart-define-from-file=.env`

Never put the service-role key or the OpenAI key in `.env`: everything in it ends
up inside the APK.

## How AI works

The app writes the whole request, and you carry it to ChatGPT:

1. Tap an AI button, then **Send to ChatGPT** (or **Copy request** for the website).
2. Copy ChatGPT's answer, come back and tap **Paste answer**.
3. The app checks the answer. Anything that would change your data waits for approval.

If Android closed the app in the meantime, tap the same AI button again and paste;
the request need not be sent twice. Turning audio into text is not possible this
way, so that button only shows with a server.

## Optional: answers without copying

Needs a paid OpenAI key. Add `AI_SERVER=true` to `.env`. Requests then go through the server function in `supabase/functions/ai`, which holds
the key. The app never sees it. Users must be signed in.

1. In the Supabase dashboard open **Edge Functions > Secrets** and add
   `OPENAI_API_KEY`.
2. Deploy the function: `npx supabase functions deploy ai --project-ref YOUR-REF`

Optional secrets:

| Secret | Default | Meaning |
|---|---|---|
| `AI_ALLOWED_EMAILS` | everyone | Comma-separated accounts that may use AI |
| `AI_PER_DAY` | 200 | Requests one account may make in 24 hours |
| `AI_PER_MINUTE` | 15 | Requests one account may make in a minute |
| `OPENAI_MODEL` | gpt-6.2-sol | Tutor, planning, studio, questions |
| `OPENAI_MODEL_SMALL` | gpt-6-luna | Reading pages, finding lessons, translating |
| `OPENAI_EFFORT` | low | How long the main model thinks |

**Anyone who can sign up can spend your OpenAI credit** unless
`AI_ALLOWED_EMAILS` is set. Set it, or at least a monthly limit in the OpenAI
account, before sharing the APK.

## Check it

```
flutter analyze
flutter test
node --test supabase/functions/ai/handler.test.ts
```

After changing `lib/core/db/database.dart`: `dart run build_runner build --force-jit`.
After changing `lib/l10n/*.arb`: `flutter gen-l10n`.

## Build an APK

```
flutter build apk --release --split-per-abi --dart-define-from-file=.env
```

The files are in `build/app/outputs/flutter-apk/`; almost every phone needs
`app-arm64-v8a-release.apk`. Without a signing key
it is signed with this computer's debug key: fine for trying out, but it can't be
updated by a build from anywhere else. For real releases create a key once and
back it up. Losing it means nobody can update the app:

```
keytool -genkey -v -keystore android/app/release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias study
```

Then create `android/key.properties` (git ignores both files):

```
storeFile=release.jks
storePassword=...
keyPassword=...
keyAlias=study
```

### Releases through GitHub

Releases are built on a computer and uploaded with `gh release create`. A GitHub
workflow can do it instead once `.github/workflows/android.yml` is added: then
pushing a tag such as `v1.0.0` tests, builds and attaches the APK to a GitHub
release. The repository needs the secrets `ANDROID_KEYSTORE_BASE64`,
`ANDROID_KEYSTORE_PASSWORD` and `ANDROID_KEY_ALIAS` (store and key share one
password), and optionally the variables `SUPABASE_URL` and
`SUPABASE_PUBLISHABLE_KEY`.

## Install the APK on a phone or tablet

1. Open the release page on the device and download
   `app-arm64-v8a-release.apk` (`armeabi-v7a` is for old 32-bit devices).
2. Open it. Android asks to allow installs from that browser or file app: allow
   it, go back, and tap **Install**.
3. Open the app and allow notifications and exact alarms when Home asks.
   Without them timers still count correctly but can't alert you.

Some devices stop background apps aggressively. If alarms arrive late, exclude
the app from battery optimisation in the system settings.

### Updates

From version 0.1.1 the app asks GitHub for the latest release when it opens and
shows a pop-up if there is a newer one. **Update** downloads it and opens
Android's installer; the first time, Android asks to allow installs from this
app. Nothing about the user is sent. For this to work, a release needs a tag such
as `v0.1.2`, a matching `version:` with a higher build number in `pubspec.yaml`,
and APKs with their original names (`app-arm64-v8a-release.apk`).

### Huawei tablets (MatePad 11.5)

Not yet tried on a real Huawei device.

1. Check **Settings > About tablet** first. HarmonyOS 4.x should run Android
   apps. HarmonyOS 5 or later may not install APK files at all.
2. Install as above.
3. In Settings, search for **App launch**, find this app, turn off automatic
   management and leave all three switches on. Otherwise the system may stop
   the alarms. The app shows this tip on Home until it is closed.
4. If the ChatGPT app doesn't work on the tablet, use **Open the ChatGPT
   website** in the hand-off window: it copies the request and opens the
   browser. Paste it there, then copy the answer back.
5. Voice typing needs a speech recognizer on the device. If there is none the
   app says so, and typing works as usual.
