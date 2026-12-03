# Study Sphere

An Android study app that turns a student's notes into summaries and practice quizzes. Built by Danyal Shah and Muhammad Talal Hassan for their final-year project at COMSATS University Islamabad, Wah Campus, supervised by Ms. Maha Rasheed.

**2nd place, CS Software Project category, CUI Wah Open House 2025.** Danyal led system testing across 21 core-feature test cases.

[Watch the demo](https://www.youtube.com/watch?v=IlrLBcQi86M) · [Explore the illustrated walkthrough](https://danyal-shah-tech.github.io/study-sphere.html)

![Quiz generated from student notes](https://raw.githubusercontent.com/Danyal-Shah-tech/Danyal-Shah-tech.github.io/main/assets/quiz.webp)

## How it works

Students upload notes, choose a summary or quiz activity, and review the generated material. The app also supports real-time group chat and admin moderation. Flutter and Dart provide the Android interface, Firebase supplies backend services, and the Gemini API generates study material.

## Development

The Flutter application code lives in `lib/`. Dependencies and assets are declared in `pubspec.yaml`. With Flutter, an Android emulator or device, and an authorized development configuration for Firebase and Gemini, run:

```sh
flutter pub get
flutter devices
flutter run
```

## Evaluation and next steps

The 21 test cases describe feature coverage. A separate evaluation could compare generated quizzes with instructor-written questions and check whether answers are supported by the source notes.

## Configuration

The Gemini API key is read from a `.env` file at runtime (`GEMINI_API_KEY`), which is not committed. To run your own copy, create a Firebase project, replace the Firebase configuration files with your own, and add a `.env` file with your Gemini key.

## Team

Built by Danyal Shah and Muhammad Talal Hassan, supervised by Ms. Maha Rasheed, COMSATS University Islamabad, Wah Campus (2025).
