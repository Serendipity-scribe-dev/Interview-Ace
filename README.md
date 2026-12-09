# InterviewAce: step-by-step build guide (Flutter + Dart + Firebase AI Logic + Gemini)

All commands are for **Windows PowerShell** (the default terminal in VS Code).
All the Dart code is in `ALL_CODE.md` (copy-paste) and in the zip (same folder layout).

---

## Step 0: Check your tools

```powershell
flutter doctor
node -v
npm -v
```

`flutter doctor` should show Flutter and the Android toolchain OK. Node.js is needed only for the
Firebase command-line tool. If `node -v` fails, install the LTS version from nodejs.org first.

## Step 1: Create the project

```powershell
cd "F:\SEM 7\MAD"
flutter create interview_ace
cd interview_ace
code .
flutter run
```

Confirm the default counter app launches on your Android emulator, then press `q` in the terminal to stop it.

## Step 2: Create the Firebase project and enable Gemini

1. Open https://console.firebase.google.com and click **Create a project**.
2. Name it `InterviewAce`. Google Analytics is not needed. Finish creation.
3. In the left menu open **AI Services > AI Logic** and click **Get started**.
4. Choose **Gemini Developer API** (works on the free Spark plan, no billing account).
5. Finish the guided setup. It enables the needed APIs and turns on App Check enforcement.

## Step 3: Connect Flutter to Firebase

```powershell
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android
```

- `flutterfire configure` asks you to pick your **InterviewAce** project. It creates
  `lib/firebase_options.dart` and registers your Android app.
- **If `flutterfire` is "not recognized"**: add `%LOCALAPPDATA%\Pub\Cache\bin` to your Windows PATH,
  then close and reopen VS Code.

## Step 4: Install the packages

```powershell
flutter pub add firebase_core firebase_ai firebase_app_check file_picker shared_preferences syncfusion_flutter_pdf
```

| Package | Why we need it |
|---|---|
| firebase_core | Connects the app to Firebase |
| firebase_ai | Calls Gemini through Firebase AI Logic (no API key in the app) |
| firebase_app_check | Stops other apps from using your Gemini quota |
| file_picker | Lets the user choose a PDF resume |
| syncfusion_flutter_pdf | Extracts text from the PDF |
| shared_preferences | Saves generated kits on the phone |

## Step 5: Android setting (only if the build complains about minSdk)

Open `android/app/build.gradle.kts` (or `build.gradle` in older projects) and set:

```
minSdk = 23
```

(Older Groovy files use `minSdkVersion 23`.)

## Step 6: Create the folders and add the code

```powershell
mkdir lib\screens, lib\services, lib\models, lib\widgets
```

Create these files and paste the matching code from `ALL_CODE.md`:

```
lib/
  main.dart                          (replace the existing file)
  firebase_options.dart              (already generated, do not touch)
  models/interview_model.dart
  services/gemini_service.dart
  services/resume_service.dart
  services/storage_service.dart
  screens/home_screen.dart
  screens/input_screen.dart
  screens/results_screen.dart
  screens/mock_interview_screen.dart
  widgets/answer_card.dart
  widgets/skill_chip.dart
test/interview_model_test.dart       (new file)
```

Then delete the default test, because it refers to the old counter app and would fail:

```powershell
Remove-Item test\widget_test.dart
```

Check for errors:

```powershell
flutter analyze
flutter test
```

## Step 7: Run and register the App Check debug token

```powershell
flutter run
```

1. Open the app and try to generate a kit. The first time it fails, which is expected.
2. In the VS Code **Debug Console** (or `flutter run` output) find a line like:
   `Enter this debug secret into the allow list in the Firebase Console for your project: xxxxxxxx-xxxx-...`
3. Copy the token. In Firebase Console go to **Security > App Check > Apps**, click the
   three-dot menu on your Android app, choose **Manage debug tokens**, and add it.
4. Restart the app (press `R` in the terminal) and try again.

Never commit this token to a public repository.

## Step 8: Test checklist

1. Home screen shows "Saved kits" empty state.
2. Upload a text-based PDF resume (or paste text). Paste a real job description from any careers page.
3. Tap **Generate my answers** and wait 10 to 20 seconds.
4. Check all three tabs: **Answers**, **Match**, **Ask them**.
5. Tap **Mock interview**, answer a question, tap **Get feedback**.
6. Go back to Home. The kit is saved. Close and reopen the app: it is still there.
7. Turn on airplane mode and generate: you should see "No internet connection."

## Step 9: Troubleshooting

| Problem | Fix |
|---|---|
| "Request blocked (App Check...)" or 403 | Register the debug token (Step 7). Confirm App Check shows as enforced for AI Logic. |
| "AI model not found" | Open the Firebase AI Logic docs, copy the current model name, and update `kGeminiModel` in `gemini_service.dart`. |
| "Too many requests" / 429 | Free-tier limit. Wait a minute. Do not spam Generate during a demo. |
| `FilePicker.platform` shows an error | Your file_picker version changed its API. Check the Usage section on pub.dev for `file_picker`. |
| PDF gives empty text | The PDF is a scanned image. Paste the text instead. |
| minSdk error during build | Do Step 5. |
| `flutterfire` not recognized | Add `%LOCALAPPDATA%\Pub\Cache\bin` to PATH (Step 3). |
| Release APK fails with App Check | Release builds use Play Integrity, which needs extra console setup. For your demo, run in debug mode (`flutter run`). |

## How it works (for your evaluation)

```
InputScreen ─ resume text + job description + tone + length
     │
     ▼
GeminiService.generateKit()
  1. builds a prompt (rules + resume + job description + JSON shape)
  2. firebase_ai sends it to Gemini (Firebase AI Logic is the secure middleman,
     so there is no API key inside the app; App Check blocks other apps)
  3. Gemini replies with JSON  (responseMimeType = application/json)
  4. InterviewKit.fromJson() turns the JSON into Dart objects
     │
     ▼
StorageService saves it (shared_preferences)  →  ResultsScreen shows it
```

Points to mention:
- **No hallucinated experience**: the prompt says to use only resume facts and write `[ADD DETAIL]`
  otherwise. The Answers tab warns the user to fill those in.
- **Security**: API key is never in the app. App Check proves requests come from our app.
- **Robust parsing**: `fromJson` uses safe defaults, so a missing field in the AI reply cannot crash the app.
- **Error handling**: `GeminiService._friendlyError` turns raw exceptions into readable messages.
- **Privacy**: the resume text is sent to Google's Gemini service and kits are stored only on the device.
  Read Google's data-use terms for the Gemini Developer API free tier and mention them in your report.
- **Testing**: `test/interview_model_test.dart` unit-tests JSON parsing.

### Ideas to extend the project
- Speech: `speech_to_text` for spoken answers in the mock interview and `flutter_tts` to read answers aloud.
- Export or share a kit as PDF (`pdf` + `share_plus` packages).
- Send the PDF straight to Gemini instead of extracting text (better for fancy layouts).
- Remote Config to change the model name without releasing an app update.
