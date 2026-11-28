# Ladoguide mobile

Flutter application for exploring destinations in Lâm Đồng, with authentication,
place discovery, articles, maps, vouchers, reviews, trip planning and account
management. Booking remains an informational page; it does not implement a
booking API flow.

## Development

The verified toolchain is **Flutter 3.44.0 stable / Dart 3.12.0**. CI uses the
same Flutter version. Android builds require an Android SDK and Java 17 (the
JBR bundled with Android Studio also works locally).

```sh
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub
flutter run
```

Keep `pubspec.lock` in source control. Update it intentionally when changing
dependencies; do not delete it to work around resolution errors.

Source is organized by feature under `lib/features`, with shared networking,
storage, services and widgets in `lib/core`. `lib/di/injection.dart` wires
dependencies. AuthBloc is owned by GetIt and exposed using `BlocProvider.value`;
screen-specific blocs are factories or parameterized instances owned and closed
by their providers/widgets.

### Feature architecture

Use the existing auth/home dependency direction for every feature:

```text
features/<feature>/
  data/
    datasources/   # Retrofit clients and local storage adapters
    models/        # Request serialization and API-specific models
    repositories/  # Implementations of domain contracts
  domain/
    entities/      # Transport-independent values where needed
    repositories/  # Abstract contracts
  presentation/
    bloc/          # Separate *_bloc.dart, *_event.dart, *_state.dart
    pages/
    widgets/
```

Presentation imports domain contracts, never data implementations, Dio or
Retrofit. Repository implementations validate/map responses and delegate HTTP
to their feature data source. Keep endpoint paths in data sources and register
repositories/clients in `lib/di/injection.dart`. Every remote client receives
`sl<DioClient>().dio`, preserving authentication recovery and shared interceptors.
Keep field controllers and transient visual selections local to widgets; use
feature blocs for asynchronous screen/list/action state. Features with no actual
data flow (such as Booking) do not need empty repository or bloc scaffolding.
Shared payload, pagination and error utilities live in `lib/core/base`; helpers
that import Flutter belong to presentation. `test/architecture` guards these
dependency boundaries.

The API base URL is currently defined in
`lib/core/constants/app_constants.dart`. Tests use fake HTTP adapters and
repositories and do not require production credentials or call production.

## Retrofit API clients

Remote data sources use [Retrofit](https://pub.dev/packages/retrofit).
Add or update annotated methods in the owning feature's `data/datasources`
directory (or `core/network/datasources` for shared infrastructure), then run:

```sh
dart run build_runner build
# Regenerate as files change:
dart run build_runner watch
```

Keep the generated `.g.dart` files with their source definitions in Git; do not
edit generated code by hand. `retrofit_generator` and `build_runner` versions
are resolved in `pubspec.lock`. The verified build_runner version is 2.15.1,
which is compatible with the project's Flutter SDK dependency constraints.

GetIt creates every Retrofit client from `sl<DioClient>().dio`. This is the same
configured Dio instance used for Authorization, shared 401 recovery, timeouts
and redacted debug logs. The generated `_dio` field therefore retains those
interceptors; do not create a fresh Dio inside a remote data source.

Auth endpoints opt out of recovery through `@Extra`, and protected requests can
be replayed at most once. Repositories call `requireData` on typed API envelopes
before using results. `ApiListResponse<T>` validates list payloads so an invalid
server response is not silently presented as an empty list. DTO mapping retains
custom validation for tokens and nullable destination fields.

## Android builds and signing

Debug builds do not require release credentials:

```sh
flutter build apk --debug --no-pub
```

Release builds require a dedicated upload/release keystore. They never fall
back to the Android debug key. If this application has already been published,
use its existing upload key and signing process.

1. Copy `android/key.properties.example` to `android/key.properties`.
2. Set `storeFile`, `storePassword`, `keyAlias` and `keyPassword` for your key.
   `storeFile` is absolute or relative to the `android` directory.
3. Build using:

```sh
flutter build appbundle --release --no-pub
# Or for a locally installable APK:
flutter build apk --release --no-pub
```

For a new app without a key, create one in a secure location outside the repo;
the command prompts for credentials and certificate information:

```sh
keytool -genkeypair -v -keystore /secure/path/ladoguide-upload.jks -keyalg RSA -keysize 3072 -validity 10000 -alias upload
```

Back up this key and its credentials securely. The actual keystore and
`key.properties` are ignored by Git. A release build without complete signing
configuration fails with an actionable error.

CI can supply `ANDROID_KEYSTORE_PATH`, `ANDROID_KEYSTORE_PASSWORD`,
`ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD` instead of a properties file.
Environment values take precedence. The normal CI workflow runs analyze,
regression tests and a debug APK build; a store release requires private signing
credentials in a separate release environment.

After building a release, verify the final artifact using your SDK build tools:

```sh
aapt dump permissions build/app/outputs/flutter-apk/app-release.apk
apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk
```

The permissions must include `android.permission.INTERNET`. Check the signer
against your intended upload/release certificate. See the official
[Flutter networking](https://docs.flutter.dev/data-and-backend/networking) and
[Android signing](https://developer.android.com/studio/publish/app-signing) guides.

## Verification

The regression suite covers concurrent 401 recovery, failed refresh/replay,
local logout, malformed tokens, credential form handling, redacted logs,
destination mapping, Home retry/refresh and guest/member UI with safe insets.
Real device QA, production API contract checks and iOS signing/build verification
are still required before publishing.

`REPOSITORY_REVIEW.md` records the initial review and the follow-up fixes. The
other API and Activepieces documents are backend integration references;
`FRONTEND_ARCHITECTURE.md` describes the web frontend, not this Flutter app.
