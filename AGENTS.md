# AGENTS.md — Henshin POS

> Details: `docs/henshin_prd.md` (scope + business rules), `README.md` (quick start).
> Plan + status: `docs/implementasi.md` (step plan), `docs/progress.md` (what is done).
> **`docs/keputusan-arsitektur.md` — read before changing DB, PIN, or stock code.**
> It records decisions you cannot infer from the code and must not undo by accident.

## 1. Tech stack

Flutter (Android, offline-only) + flutter_bloc (Bloc + Freezed) + Drift (SQLite) + go_router (`StatefulShellRoute`), Clean Architecture per feature (`presentation → domain ← data`). No backend, no cloud — all data lives on one device.

## 2. Folder structure (actual)

```
lib/
  main.dart                    # initDependencies() then MaterialApp.router + BlocProvider
  app.dart                     # AppScreen + bottom nav (Dashboard/Produk/Riwayat/Pengaturan)
  injection_container.dart     # get_it wiring; `sl` + initDependencies(). Opens the DB.
  core/
    database/                  # app_database.dart (tables), dao/, app_database.steps.dart, *.g.dart
    errors/failures.dart
    router/app_router.dart
    theme/                     # app_color, app_spacing, app_radius, app_text_style
    utils/                     # page_routes.dart, currency_formatter.dart (no date formatter yet)
  features/
    product/                   # data/model+repositories, domain/entities+repositories+usecases, presentation/bloc+screens+widgets
    setting/                   # PIN: repository + usecases + bloc + screens + pin_gate.dart
    transaction/  dashboard/  report/
build.yaml                     # drift_dev config for make-migrations — required
drift_schemas/                 # schema snapshot per version — COMMIT THESE, they are migration history
test/drift/                    # generated migration tests + seed tests
test/features/                 # repository / bloc / widget tests
test/injection_container_test.dart  # resolves the whole DI graph — catches runtime-only wiring breaks
docs/struktur_folder.md        # ASPIRATIONAL — differs from code, do not follow blindly
```

## 3. Code conventions (required)

- Layering: `presentation → domain ← data`. Never touch Drift/DAO from widgets or blocs; go through `domain/repositories` (interface) + usecases.
- State: Bloc + Freezed (`*_event.dart`, `*_state.dart`, `*.freezed.dart`). Reactive lists use `watch*` streams + `emit.forEach` (see `product_bloc.dart`).
- Errors: repositories return `Either<Failure, T>` (dartz); `Failure` subclasses live in `core/errors/failures.dart`. Entities/models extend `Equatable`.
- Money: always `int` rupiah, never `double`. Snapshot price in `priceAtSale` per transaction item — history must not change when product price changes.
- Drift: tables in `app_database.dart`, queries in `dao/`. After any table/DAO/Freezed edit → run codegen. Schema change → add migration in `AppDatabase.migration.onUpgrade`; never bump `schemaVersion` without a migration.
- Sale + stock decrement must be atomic (one DB transaction). Void = set `status='voided'` + `voidReason` (soft delete, never delete rows) and record a `stock_movements` entry.
- `PRAGMA foreign_keys = ON` lives in `AppDatabase.beforeOpen`, outside `transaction()` and after `onUpgrade`. Without it SQLite ignores every `references` and sold products can be hard-deleted. Never remove it (ADR-008).
- Every stock change writes exactly one `stock_movements` row in the same transaction. Only `ProductDao.restock` / `adjustStock` / `addProduct` (initial stock) and `TransactionDao` may change stock; `updateProduct` deliberately ignores the `stock` column. `decrementStock`/`incrementStock` write NO ledger row — do not use them for sales (ADR-011). Initial stock `0` writes no ledger row: adding 0 is not a change, and the import path relies on it (ADR-066).
- Excel import: read `.xlsx` only through `ProductXlsxParser` and write only through `ProductRepository.importProducts`, which wraps the whole file in ONE Drift transaction. The parser must stay pure (no file, DB, platform or UI access) and import is INSERT-only — never update or delete an existing product, even when a barcode collides. `excel_plus` is the only `.xlsx` reader; do not add `excel` or `spreadsheet_decoder`, both pin `xml <7` and break `pdf` (ADR-062, ADR-063, ADR-064, ADR-065).
- Schema change → snapshot the OLD version with `dart run drift_dev make-migrations` BEFORE editing tables, then bump `schemaVersion`, re-run it, and fill `stepByStep`. Commit `drift_schemas/` and `app_database.steps.dart` (ADR-004).
- Money input: parse with `parseRupiah`, display with `formatRupiah` (`core/utils/currency_formatter.dart`).
- Navigation: add routes via `PageRoutes` constants + `app_router.dart`. Bottom tabs = `StatefulShellBranch`; full-screen routes (cashier) = top-level `GoRoute`.
- UI: use `AppColor/AppSpacing/AppRadius/AppTextStyle` tokens; format via `currency_formatter`.
- A `Column` inside `Scaffold.bottomNavigationBar` MUST set
  `mainAxisSize: MainAxisSize.min` (or be height-capped by a `SizedBox`).
  Scaffold lays that slot out with loose constraints as tall as the screen, so a
  default `Column` eats the whole screen, the body collapses to 0 px, and a
  zero-height `ListView` silently builds none of its children (ADR-051).
- `CrossAxisAlignment.stretch` is only safe when the parent's height is already
  decided. Inside a `ListView`, a scrollable `Column` or a
  `SingleChildScrollView` it asks the child for an **infinite** height and
  crashes on the first frame — wrap the `Row` in `IntrinsicHeight` (or cap it
  with a `SizedBox`) (ADR-058).
- In `app_theme.dart`, `styleFrom(...).copyWith(backgroundColor: ...)` replaces
  the colour for **every** `WidgetState` at once, `disabled` included. Any
  `resolveWith` added there must name `WidgetState.disabled` explicitly, or
  buttons whose `onPressed` is null will still look pressable (ADR-059).
- In the barcode scanner, anything between a detection and `Navigator.pop()`
  must sit **behind the `_isBusy` guard**, set before the first `await` — even
  an `await` that looks harmless like haptic feedback. A printed barcode is
  detected several times per second, so a second detection lands in that gap
  and calls `pop()` inside the first one: assert `!_debugLocked` in
  `navigator.dart` (ADR-055).
- Tests: flows that hit the DB go in repository/bloc tests (plain `test()`, real async). `testWidgets` runs in fake-async, so Drift streams stall and `pumpAndSettle` times out — keep widget tests to pure-UI assertions. Fake plugins via their platform interface (`FlutterSecureStoragePlatform.instance`, `PathProviderPlatform.instance`), never via a wrapper in production code (ADR-012).

## 4. Run / test / build

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # required after Drift/Freezed edits
flutter run          # barcode/Bluetooth features need a physical Android device
# Stale-build rules (have misled debugging three times — see ADR-025):
#   Dart code changed        -> hot reload (r)
#   initDependencies changed -> hot RESTART (R); main() does not re-run on reload
#   pubspec package added    -> full `flutter run`; native side is not recompiled
#                               by a restart (symptom: MissingPluginException)
flutter analyze
flutter test                            # whole suite; the stale counter template that used to
                                        # break this was deleted in design-v2 step D9
flutter test test/some_file_test.dart   # single file
dart run drift_dev make-migrations      # schema snapshot + migration steps + test template
dart run flutter_launcher_icons         # regenerate app icons after changing assets/henshin-logo
                                        # or the pubspec config; CI does not run it, commit the output
                                        # It also corrupts ios/Runner.xcodeproj/project.pbxproj
                                        # (GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES -> AppIcon).
                                        # Always undo that afterwards — HEAD already has APPICON_NAME = AppIcon:
git checkout -- ios/Runner.xcodeproj/project.pbxproj
flutter build apk --release
```

Versi rilis: `MAJOR.MINOR.PATCH` di `pubspec.yaml` dinaikkan manual (bugfix →
PATCH, fitur → MINOR, perubahan besar/data → MAJOR). `+BUILD` dihitung CI dari
tag rilis (`v1.0.0+6`), jadi jangan menaikkannya manual; build lokal tetap boleh
memakai angka di pubspec.

## 5. Per-step workflow (`docs/implementasi.md`)

Work one step at a time. Do not start the next step without explicit approval
from the repo owner. If a step needs a technical decision the plan does not
cover, stop and ask — do not assume. Finish each step with a 3–5 point summary.

Once the owner says a step is verified, deliver all three of these in one reply:

**1. Conventional commit message** — `Type(scope): deskripsi singkat` (imperative,
lower case after the colon). Body states what changed and **why**, names the
PRD/US rule it satisfies, and lists bugs fixed during verification. End with the
attribution line the harness specifies. Do not run `git commit` unless asked —
hand over the text.

**2. `docs/progress.md`** — update every part that went stale, not just the new
section: the "Diperbarui" date and step range, the summary table row, the
"berikutnya" sentence, the **test count** (count it, never estimate), the manual
verification paragraph, and the tech-debt table (new rows, and fix rows the step
made obsolete). Add one `## Langkah N` section with what was built and why.

**3. `docs/keputusan-arsitektur.md`** — one `## ADR-NNN` per decision that cannot
be inferred from the code: a rule a future change must not undo by accident, a
rejected alternative, a bug class with a non-obvious cause, or an assumption the
owner overruled. Take the next free number; never renumber. Each ADR states the
decision, the reason, and the consequence or limit accepted. Skip decisions the
code already shows. Cross-link ADRs that constrain each other.

A rule that an agent must follow *while writing code* belongs in §3 or §4 of this
file too — an ADR alone is too deep for operational rules (see ADR-025).

## 6. Do not (PRD §1.4 out-of-scope + production rules)

- No new features for: cloud sync / multi-device / multi-outlet / auto cloud backup, QRIS/transfer/card payment, multi-user login (one PIN only), loyalty/customer data, marketplace/accounting/WhatsApp integrations, Excel export, supplier/PO, discounts/promos/tax/partial returns, product variants/modifiers/table management, customer debt, cashier shift/cash close, iOS/web targets, cash drawer.
- Importing products from an Excel file is **allowed** — the rules live in `.scratch/import-produk-excel/spec.md`. Still banned: importing transactions or stock adjustments, and exporting to Excel.
- Never store money as `double`. Never hard-delete transactions.
- Never store the PIN raw in the DB (hash in secure storage); PIN gates void, restore, price/cost edits, and product import.
- Never commit `*.g.dart`/`*.freezed.dart` regenerated by hand — rerun build_runner instead.


## 7. Agent skills

Per-repo config for the `mattpocock/skills` set, written by
`/setup-matt-pocock-skills`. Edit the files directly; re-run the skill only to
switch issue tracker.

### Issue tracker

Local markdown — tickets and specs are files under `.scratch/<fitur>/`, not
GitHub Issues. See `docs/agents/issue-tracker.md`.

### Triage labels

The five canonical roles, each written as a `Status:` line in the issue file.
See `docs/agents/triage-labels.md`.

### Domain docs

Single-context. ADRs stay in the one file `docs/keputusan-arsitektur.md` — do
not create `docs/adr/`. See `docs/agents/domain.md`.
