# Facna — Smart Campus

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)
![Gemini AI](https://img.shields.io/badge/Gemini_AI-3.5_Flash-8E75B2?logo=googlegemini&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white)
![Status](https://img.shields.io/badge/Status-Prototype-orange)

**Facna** is a smart-campus mobile application built for the **Faculty of Sciences and Techniques of Sidi Bouzid** (Université de Kairouan, Tunisia). It digitises the daily life of students, teachers and the faculty administration: attendance by rotating QR code, grade management with AI photo reading, a digital restaurant-ticket system (**Ftouri**), clubs, timetables and an AI assistant.

> Built during the FST Sidi Bouzid **Smart Campus hackathon** (December 2026).

---

## Features

### Students
- **Registration with AI card reading** — sign up with Gmail; the student card photo is read by Gemini AI to pre-fill the profile.
- **Animated login** — Gmail-based sign-in with an animated interface.
- **QR attendance** — mark presence by scanning the session QR code (rotates every 60 seconds) or by manual code entry.
- **Grades & averages** — consult grades per subject; the average follows the official FST weighting: **Exam 70 % · TP 10 % · DS/TD 20 %**, automatically renormalised on present components.
- **Ftouri digital tickets** — buy restaurant tickets (cash payment to the seller, 5 tickets issued instantly), receive them by QR or email, and use them at the restaurant where the seller scans the rotating QR ("Paiement confirmé").
- **Personal QR profile**, clubs directory, timetables, and a **Gemini-powered chatbot**.

### Teachers
- **Generate the session QR code** for attendance (real QR, refreshed every 60 s).
- **Photograph the grade list** — the photo is converted into an editable table (AI/OCR), corrected line by line, then published so each student sees only their own average.

### Administration
- **Validate student registrations** and manage accounts (search, role, deletion).
- A companion **web admin dashboard** (separate space) manages timetables for every group, DS/TP/Exam calendars and account validation.

---

## Tech stack

| Layer | Technology |
|---|---|
| Mobile app | Flutter (Dart), single-file architecture for the prototype |
| AI | Google Gemini 3.5 Flash (card reading, grade-list OCR, chatbot) |
| QR | `qr_flutter` (generation), `mobile_scanner` (camera scanning) |
| Auth UI | `animated_login`, `flutter_face_capture` |
| Networking | `http`, configuration via `flutter_dotenv` |
| Admin | Web dashboard (HTML/JS) |

## Project structure

```
facna/
├── lib/
│   └── main.dart          # Complete application (UI, data layer, AI services)
├── docs/
│   ├── cahier-des-charges.md
│   └── uml/               # Use-case, class and sequence diagrams (PlantUML)
├── pubspec.yaml
└── .env.example           # Configuration template (no secrets in the repo)
```

The use-case model covers **18 use cases (UC1–UC18)** — see [`docs/uml/facna-use-case.puml`](docs/uml/facna-use-case.puml), the class diagram in [`docs/uml/facna-class-diagram.puml`](docs/uml/facna-class-diagram.puml) and the QR attendance sequence in [`docs/uml/facna-sequence-qr.puml`](docs/uml/facna-sequence-qr.puml).

---

## Getting started

### Prerequisites
- Flutter SDK 3.x
- A Google Gemini API key ([Google AI Studio](https://aistudio.google.com/apikey))

### Installation

```bash
git clone https://github.com/mohamedgharsalli/facna.git
cd facna
flutter pub get
```

### Configuration

Create a `.env` file at the project root (see `.env.example`):

```env
GEMINI_API_KEY=votre_cle_gemini
```

> The `.env` file is git-ignored and must never be committed.

### Camera permission

In `android/app/src/main/AndroidManifest.xml`, add:

```xml
<uses-permission android:name="android.permission.CAMERA" />
```

### Run

```bash
flutter run
```

Demo accounts are seeded in the app (student, teacher and administrator roles) so every screen can be explored without a backend.

---

## Roadmap

- [ ] Connect the app to a real backend (Firebase) with persistent data
- [ ] Replace simulated OCR with full Gemini Vision extraction
- [ ] Push notifications for grade publication and timetable changes
- [ ] Split the prototype into a layered architecture (features / data / presentation)
- [ ] iOS build

## Team

Built by **Mohamed Amine Gharsalli** with Mohamed Ali, Aziz and Youssef — FST Sidi Bouzid, Smart Campus hackathon, December 2026.

## License

This project is shared for educational and portfolio purposes.
