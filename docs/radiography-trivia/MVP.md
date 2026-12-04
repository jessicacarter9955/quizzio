# Radiography Trivia — Upwork MVP

Branch baseline: APK 27 source, 0b3f7654dbc8c130e0589e4b6c40869c97a90859 (2026-12-01). Original WordWeaver stays untouched. This branch is currently a specification and starter content contract, not an implemented radiography application.

## Requirements
Flutter Android/iOS; students prepare for their final radiography exam. Offer untimed Review, Exam Practice (untimed by default, optionally timed), and competitive classmate duels. Reuse styling, navigation and quiz components; do not load the language corpus or expose language-pair/grammar/speaking menus in the new app. English UI first (assumption); retain localization architecture.

## Verified baseline / backlog
Legend: EXISTS = code present, not runtime-certified; ADAPT = existing component requires domain conversion; NEW = no implementation identified in inspected baseline.
| ID | Priority | Status | Feature / evidence / acceptance |
|---|---|---|---|
| R01 | P0 | EXISTS | Flutter app + Poppins/theme, Android/iOS targets; pubspec.yaml. Build and test both platforms. |
| R02 | P0 | ADAPT | Generic questions: lib/models/quiz_question.dart currently wraps VocabularyWord; quiz_service.dart derives wrong choices from translations. Replace with explicit prompts/options/correct IDs, explanation, category, difficulty, optional image and source. No dummy VocabularyWord adapter. |
| R03 | P0 | ADAPT | Multiple-choice interaction, shuffled options and question counts: quiz_page.dart, quiz_service.dart. Preserve correct IDs across shuffle. |
| R04 | P0 | ADAPT | Untimed review: quiz_page.dart uses Stopwatch, no competitive countdown observed. Immediate feedback and rationale, unlimited time, retry errors. |
| R05 | P0 | ADAPT | Exam Practice: quiz results/history present; add question navigation, flagging, submit confirmation, no answers before submit and per-topic breakdown. |
| R06 | P0 | NEW | Countdown with configurable duration (duel only by default); server deadlines, no client clock trust, timeout records unanswered. |
| R07 | P0 | ADAPT | JSON import: settings_page.dart:317-342 calls vocabularyService.importFromJson; adapt file picker to question-pack schema, preview validation, dedup and atomic import. |
| R08 | P0 | NEW | Excel .xlsx import/export template, Questions sheet; normalize to same schema as JSON. Validate headers, options, correct choice, duplicates, types, URL and empty rows; reject formulas as question data. Display row-level errors, no partial write. |
| R09 | P0 | NEW | Question/pack editor in app, create/edit/delete, save private draft and publish after review; no arbitrary answer auto-generation. |
| R10 | P0 | ADAPT | Auth/cloud: learning_sync.dart implements account sign-in and language learning sync; new isolated tables, profiles/class membership, secure RLS; no data mixing. |
| R11 | P0 | NEW | Classrooms with code/link, teacher/admin and student roles; scope visibility to class. |
| R12 | P0 | NEW | Invite classmate to duel via expiring, single-use, opaque link or code; Android App Links/iOS Universal Links with fallback; authenticated invite acceptance. |
| R13 | P0 | NEW | Async 1v1 duel: same versioned question IDs, time limit and scoring rules, independent submissions, result/replay after both finish. |
| R14 | P0 | NEW | Class leaderboard: wins, accuracy, points and weekly/all-time filters, deterministic tie rules, server-calculated scores. |
| R15 | P1 | NEW | Live 1v1 lobby and synchronized rounds, presence/reconnect, server time and idempotent submissions; extension beyond minimum async MVP. |
| R16 | P1 | ADAPT | Favorites, mistake review, history, topic statistics and spaced recall; migrate word-based IDs to stable question IDs (mistake_review_page.dart, daily_review_page.dart, stats_page.dart). |
| R17 | P0 | ADAPT | Radiograph images with zoom and accessibility text; image_hotspot_quiz_page.dart is an asset-bound prototype, not a generic radiography question type. Image-based MCQ first; hotspot later. |
| R18 | P0 | NEW | Content approval, source/license and no patient-identifiable imagery; instructor-validated question bank. Do not present examples as a validated exam bank. |
| R19 | P1 | NEW | Push notifications for invitations/results, rematch, optional daily challenges. |
| R20 | P0 | NEW | Android/iOS app identity, no language corpus, cross-device QA, accessibility, offline review and reconnect; release APK and iOS build evidence. |

## Proposed screens
Home (Review, Exam Practice, Challenge Classmate, My Class, Question Bank); category/pack picker; review quiz; exam quiz and results; challenge setup and invite; join lobby; match and duel results; leaderboard; pack editor/import preview; progress and profile.

## Content contract v1
JSON pack object: schema_version (1), pack_id, title, questions array. Excel Questions sheet has one question per row: question_id, category, difficulty, question, option_a, option_b, option_c, option_d, correct_option, explanation, image_url, source_url, review_status. Pack metadata in Pack sheet (schema_version, pack_id, title). Map A/B/C/D to stable option IDs. difficulty: easy/medium/hard; correct_option: A/B/C/D; review_status: draft/approved. Require unique IDs, four distinct non-empty options, one correct option, explanation and category. Optional image_url; approval requires instructor review and documented source/rights. Imported content remains draft until authorized review (never trust an uploaded approval flag). Source URL optional for drafts. No external image automatic fetch without validation; no identifiable patient data. Example is illustrative and not approved content.

## Backend (planned, not provisioned)
Isolate from WordWeaver. Proposed entities: profiles, classes, class_members, packs, questions, pack_versions, duels, duel_invites, duel_attempts, answers, review_attempts, leaderboard view. RLS membership boundaries, answer keys inaccessible during exams/duels, server-side scoring and deadline checks, atomic idempotent submissions, versioned question snapshots. Use existing free-tier infrastructure only if capacity/access permit; no upgrade. No live backend changes in this planning commit.

## QA gates
Import JSON/XLSX equivalent output and row errors; untimed review works; exam no premature answers; invites open correct match across devices; same question version and fair scores; no duplicate submissions; server rejects expired attempts; class leaderboard isolation; image zoom; Android and iOS real-device/emulator validation. No release certification until tests pass.

## MVP scope decision
Deliver asynchronous 1v1 first to meet competitive play without requiring classmates online simultaneously. Live synchronous duels are P1, unless client explicitly requires live play. Use class invite links/codes and class rankings rather than global matchmaking initially. No public social features or payments required.
