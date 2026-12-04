# Milestone 1 — Remaining Work

MS1 scope (from the spec): the full app layout (Requirement #1) with mock data —
all screens, light and dark themes, phone and tablet/landscape layouts — plus a
PDF report with the Dart code, screenshots of every page and the components used
in each layout.

## Done

- Project setup, MVVM folder structure, Provider, go_router
- Material 3 light/dark themes (purple brand, Nunito), saved theme choice,
  spacing tokens and shared widgets
- Data models, repository interfaces and mock repositories (144 questions,
  12 per category)
- App shell: bottom navigation on phones, navigation rail on wide layouts
- Screen 1 — Splash & Authentication (login, register, forgot password, guest)
- Screen 2 — Home (daily challenge, streak, game modes)
- Screen 3 — Game Setup (category, difficulty, question count, players)
- Screen 4 — Question (timer, score, streak, 50/50, skip, 2×2 grid on wide)
- Game engine (scoring, lifelines, pass-and-play turns) with unit tests
- Screen 5 — Results & Review (stats, answer review, standings with ties,
  Play again back to a pre-filled setup)

## Remaining screens

### Screen 5 — Results & Review
- [x] Final score, correct count, accuracy, best streak, total time
- [x] Review list: each question with the player's answer, the correct answer
      and the time taken
- [x] Pass-and-play standings with the winner (ties handled)
- [x] "Play again" and "Home" actions; clear the finished game when leaving
- [x] Phone and wide layouts

### Screen 6 — Leaderboards & Profile
- [ ] Leaderboard tab: Global / Weekly rankings, current player highlighted
- [ ] Challenges: sent and received lists with status and scores
- [ ] Profile: nickname, stats (games, score, accuracy, streaks)
- [ ] Accuracy per category chart (fl_chart)
- [ ] Match history list
- [ ] Settings entry point and sign out

### Screen 7 — Question Packs
- [ ] My packs and shared packs lists, empty states
- [ ] Pack editor: title, description, questions
- [ ] Question form validation: question text, four different non-empty
      options, exactly one correct answer
- [ ] Share and delete actions with confirmation

### Settings
- [ ] Theme (light / system / dark), profile, sign out
- [ ] Placeholders for language and notification preferences

## Remaining cross-cutting work

- [ ] Voice command button on the main screens (UI only for MS1; speech
      recognition and text-to-speech are wired in the final delivery)
- [ ] Remove `PlaceholderBody` once every placeholder screen is replaced
- [ ] Check every screen in light and dark, phone and tablet, portrait and
      landscape, and after rotation
- [ ] Decide whether the mock repository should filter difficulty strictly,
      like the Open Trivia DB API
- [ ] Widget tests for the new screens

## MS1 deliverables

- [ ] Screenshots of every page: light + dark, phone + tablet
- [ ] Word document: Dart code, screenshots, components used in each layout
- [ ] Export the document to PDF and submit it on LMS
- [ ] Push to the private GitHub repository and give the instructor access
- [ ] Create the `MS1` tag and push it
- [ ] Make sure every team member's work appears in the commit history
