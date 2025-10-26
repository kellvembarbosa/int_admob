# Repository Guidelines

## Project Structure & Module Organization
- `lib/int_admob.dart` exposes the public package API; keep exports stable and documented.
- `lib/src/` holds production code split by responsibility: `core/` for shared primitives, `enums/` for typed flags, `models/` for data DTOs, `services/` for AdMob orchestration, `utils/` for helpers, and `widgets/` for reusable UI.
- `example/` provides a runnable Flutter app that mirrors real ad flows—use it to validate integration changes before release.
- `test/` contains unit tests; mirror the `lib/` layout so each module has a matching test suite.

## Build, Test, and Development Commands
- `flutter pub get` — sync dependencies for both the package and the `example/` app.
- `dart format .` — normalize formatting; run before committing.
- `flutter analyze` — enforce the rules in `analysis_options.yaml`.
- `flutter test` — execute the package test suite.
- `flutter run example/lib/main.dart` — manually validate ads with the sample app (use physical devices when touching real ad flows).

## Coding Style & Naming Conventions
- Follow the lints in `analysis_options.yaml`; the project targets the Dart recommended set with a 2-space indent.
- Name files with `snake_case.dart`, classes and widgets with `PascalCase`, and methods or variables with `lowerCamelCase`.
- Prefer `final` for immutability, expose public APIs through the top-level `int_admob.dart`, and keep platform-specific constants in dedicated files under `lib/src/utils/`.

## Testing Guidelines
- Add new tests under `test/`, grouping by feature (for example, `services/` tests should mirror `lib/src/services/`).
- Use `flutter test --coverage` locally when adding complex ad logic; aim to keep coverage stable or trending upward.
- Stub AdMob identifiers with the values documented in `ADMOB_TEST_IDS.md` to avoid live network calls during tests.

## Commit & Pull Request Guidelines
- Follow a Conventional Commits style (`feat:`, `fix:`, `docs:`) as seen in recent history; keep messages scoped and imperative.
- Each PR should describe the change set, list any new commands or migrations, link issues when available, and attach screenshots/GIFs for UI-facing updates.
- Confirm `flutter analyze` and `flutter test` pass before requesting review; note any skipped checks in the PR body.

## Security & Configuration Tips
- Never commit production AdMob keys or identifiers; load them via environment or CI secrets and rely on the documented test IDs for local work.
- Review `architecture.md` when editing data flow or service boundaries to ensure new code aligns with the existing design.
