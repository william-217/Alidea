# EUVI Tracker

One app to track books, comics, films, series, animation and games.
Flutter + Firebase (Auth and Cloud Firestore). Titles come from public catalogues.

**This code has not been compiled yet.** It was written without a Flutter toolchain,
so run `flutter analyze` and `flutter test` first and fix anything they report (see step 6).

## What is in the app

Built to match the Figma prototype (Library, Statistics, Discover, Request title, Lists, Settings, Detail, and the Add / Update progress / How was it? sheets).

| Tab | What it does |
|---|---|
| Library | Covers in a 3-column grid with the title on the cover, a progress badge and a quick **+1**. Underlined format tabs, search, filter (status) and sort, ⋮ menu with "Your reviews". |
| Collections | Segmented **Plan to start** (drag to reorder, **Start** button) and **My collections** (2-column grid, New collection). |
| Statistics | Week, Month, 3 months, Year, All time. ‹ period ▾ › navigator (tap the name to jump to any period or pick a custom range). Format filter, summary tiles, Titles finished chart, What you consume (Titles / Hours), rating graphs. |
| Discover | Search all titles (searches while you type), popular titles, one "Request this title" button when nothing is found. |
| Settings | Profile card (or Log in / Create account when signed out), privacy, import and sync (coming soon), My title requests, **Appearance**, export data, privacy policy, delete account. |

Tapping a cover opens the detail screen (progress card, rating card, status, description, "Remove from library"). "Add to library", "Update progress" and "How was it?" are bottom sheets.

### Appearance

Settings, Appearance: **System / Light / Dark**, eight colour palettes (EUVI Blue, Lavender, Green Apple,
Teal & Turquoise, Tidal Wave, Midnight Dusk, Sunset, Yin & Yang) shown as small phone previews, and a
**Pure black dark mode** switch. The choice is saved in the user's profile, so it follows the account.
To add a palette, add one line to `appPalettes` in `lib/core/theme.dart`. No screen hard-codes a colour:
everything reads `context.cs` (the active colour scheme).

### Changes from the usability test (problems U1 to U8)

| | Problem | In the app |
|---|---|---|
| U1 | Could not rate unless finished | Stars are tappable at every status, even before the title is added. "How was it?" opens when a title becomes finished (Skip keeps it optional) |
| U2 | Searching a title that is not in the library | "Search your library" in Library and "Search all titles" in Discover; an empty library search offers "Search all titles" |
| U3 | Lists vs Library | Plan to start lives inside Collections; the Library filter button shows any status |
| U4 | Weekly chart unclear | The chart says what a bar is ("per week") and the period is written as a date range |
| U5 | "+1" did nothing | "+1" on the cover and on the detail screen saves at once and can finish the title |
| U6 | Could not finish quickly | "Mark as finished" next to "+1", and also inside Update progress |
| U7 | Average rating unclear | One line under the tiles says how it is calculated |
| U8 | Request vs add looked like two buttons | One "Request this title" button; the form has a switch to also add it to your library. "Add to library" only appears on titles that exist |

Also: type the episode number directly (Update progress), link field in the request form, "Your reviews" list.
Not built (shown as "Coming soon"): import and sync, notifications, community, language.

## Set up

1. **Install Flutter** (3.22 or newer) and run `flutter doctor`.
2. **Create the platform folders** (they are not in this zip):
   ```
   cd euvi_tracker
   flutter create . --platforms=android,ios,web --project-name euvi_tracker
   ```
   This keeps `lib/` and `pubspec.yaml` and adds `android/`, `ios/` and `web/`.
3. **Create a Firebase project** at console.firebase.google.com, then:
   ```
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   (Or put `google-services.json` in `android/app/` and `GoogleService-Info.plist` in `ios/Runner/` by hand.)
   If you use `flutterfire configure`, also import the generated `firebase_options.dart` in `lib/main.dart`
   and call `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`.
4. **Turn on sign-in** in Firebase console, Authentication, Sign-in method: enable **Anonymous** and **Email/Password**.
   Create the **Firestore database** (production mode), then publish the rules:
   ```
   firebase deploy --only firestore:rules
   ```
5. **Get the free API keys**
   - Films, series and animation: TMDB, themoviedb.org/settings/api (API key v3)
   - Games: RAWG, rawg.io/apidocs
   - Books (Open Library) and comics (AniList) need no key.
   Run with:
   ```
   flutter run --dart-define=TMDB_API_KEY=xxxx --dart-define=RAWG_API_KEY=yyyy
   ```
   Without a key the app still runs; Discover says which source is missing.
6. **Check the code**
   ```
   flutter pub get
   flutter analyze
   flutter test
   ```

## About IMDb

IMDb has no free public API (the official one is a paid AWS Data Exchange product). The app uses
**TMDB**, which covers the same films and series, and stores each title's `imdbId` when TMDB has it.
All sources sit behind `CatalogProvider` (`lib/services/catalog/`), so another source can be added
or swapped by writing one class and listing it in `CatalogService`.

## Security notes

- Keys passed with `--dart-define` are inside the app and can be extracted. That is fine for a course
  prototype. For a real release, call the catalogues through a Cloud Function and keep the keys there.
- Never commit `google-services.json`, `GoogleService-Info.plist` or `firebase_options.dart` with real
  keys if the repository is public (they are in `.gitignore`).
- TMDB asks for attribution: add "This product uses the TMDB API but is not endorsed or certified by TMDB."
  before publishing. RAWG asks for a link back to rawg.io.

## Data model (Firestore)

```
users/{uid}                    displayName, ratingsVisible, privateReviewsDefault, themeMode, createdAt
users/{uid}/entries/{id}       source, externalId, format, title, year, coverUrl, description, creator, imdbId,
                               status, progress, total, hours, rating (0 = none), review, reviewPrivate,
                               order, addedAt, updatedAt, startedAt, finishedAt, communityRating, communityCount
users/{uid}/collections/{id}   name, entryIds, createdAt
requests/{id}                  uid, format, title, year, sourceLink, status, createdAt
```

## Code map

```
lib/core/       formats, theme, dates, config (API keys)
lib/models/     entry, catalog_item, misc, entry_logic (pure functions, tested)
lib/services/   firestore_repo, auth_service, catalog/* (TMDB, RAWG, Open Library, AniList)
lib/features/   library, lists, detail, discover, stats (stats_calc is pure and tested), settings, auth, widgets
test/           entry_logic, stats_calc, catalog, theme
```
