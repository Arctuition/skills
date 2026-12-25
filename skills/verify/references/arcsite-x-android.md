# arcsite_x Android emulator

Local machine only (macOS defaults for `ANDROID_HOME` and `sips`). Builds a debug APK directly in the main `arcsite_x` checkout (no worktree), runs it on an arm64 Android emulator against `testapi.arcsite.com`, and routes traffic through a local proxy that can inject network delay.

Helper scripts and patches live under `scripts/arcsite-x-android/` in this skill (referred to as `$S` below). Every path and tool location can be overridden with environment variables in `$S/common.sh` (`ARCX_MAIN`, `ANDROID_HOME`, `FLUTTER_ROOT`, `SDK_CMAKE_BIN`, `AVD`, `PROXY_PORT`, `ARCX_VERIFY_STATE`). Screenshots, proxy delay state, and backup patches are kept in `$ARCX_VERIFY_STATE` (default `~/.cache/arcsite-x-verify`).

## Steps

1. **Align revisions (dry run first):**

   ```bash
   "$S/sync.sh" -n [origin/develop] [<FLUTTER_REF>]
   "$S/sync.sh" [origin/develop] [<FLUTTER_REF>]
   ```

   - Fast-forwards the superproject when on `develop` (otherwise detaches), checks out the pinned `app_framework` commit, and detaches `arcsite_flutter` to `<FLUTTER_REF>` (an `origin/<branch>` or commit) or the pinned commit without moving local branches.
   - Removes and re-applies the two emulator EGL patches (`egl_no_msaa_fallback.patch`, `skia_canvas_no_msaa_fallback.patch`) around the switch.
   - Backs up build byproducts (`lib/generated_bindings.dart`, `pubspec.lock`, `scripts/pubspec.lock`) to `$ARCX_VERIFY_STATE/backups/` and resets them. Any other tracked local change stops the script before moving anything; ask the user before stashing or discarding it.
   - Prints the exact restore commands at the end. A warning that `<FLUTTER_REF>` is not based on the pinned commit means FFI bindings may not match `app_framework`.

2. **Build native C++ (`app_framework`):** run `"$S/build_native.sh"` in the background. First build takes about 17 min; incremental takes 1 to 2 min. Copies `libarcsite_app_fw.so` (~2.5 GB) into gitignored `arcsite_flutter/android/app/src/main/JniLibs/arm64-v8a/`. Keep `app_framework/build` (~9 GB) for incremental builds.

3. **Start proxy and emulator:** run `"$S/proxy.sh"` and `"$S/emulator.sh"` in the background, then wait with `"$S/wait_boot.sh"`. `emulator.sh` creates the `pixel_7` arm64 AVD on first use and exits immediately if it is already running. All emulator traffic goes through the proxy, so stopping `proxy.sh` cuts off emulator networking.

4. **Build, install, and launch APK:** run `"$S/build_apk.sh"` (first build ~2.5 min; Dart-only ~40 s). First launch takes ~1 min and may show an ANR dialog; tap Wait.

5. **Drive and observe:**
   - **Screenshot:** `"$S/shot.sh" <NAME>` writes a downscaled PNG and prints its path.
   - **Controls:** `"$S/ui.sh"` prints labeled/editable nodes and bounds; drive them with `adb shell input tap/text/keyevent`.
   - **Requests:** clear with `adb logcat -c`, then run `"$S/requests.sh" [<PATH_FRAGMENT>]` to inspect `[Network] Request URL`, status codes, and retries. Cross-check server-side in Graylog (`source:arc-test`).
   - **Slow network:** `"$S/delay.sh" 4` delays API calls by ~8 s without triggering the 5 s connect timeout; reset with `"$S/delay.sh" 0`.

6. **Before/after comparison:** run `"$S/sync.sh" origin/develop <BEFORE_COMMIT>` and `"$S/build_apk.sh"`. If `app_framework` did not change, native C++ does not need a rebuild. Switch back afterward.

## Gotchas

- **`FLUTTER_ROOT` must be set** (defaults to `~/fvm/versions/3.35.5`), or CMake cannot find `dart_api_dl.c`.
- **CMake and NDK:** `build_native.sh` prepends Android SDK CMake 3.22.1 ahead of system CMake 4.x and reads `ndkVersion` from `arcsite_flutter/android/app/build.gradle`.
- **macOS bash 3.2:** keep helper scripts free of bash 4 features (`mapfile`, associative arrays).
- **EGL 4x MSAA patches:** without `egl_no_msaa_fallback.patch`, the app hits an assertion in `egl_context_helper.cc::ChooseConfig` at startup (the emulator has no 4x MSAA config). Without `skia_canvas_no_msaa_fallback.patch`, `ViewerWrapper.java` hits the same failure when opening the canvas.
- **Launching:** `adb shell monkey -c LAUNCHER` misses the entry activity; `build_apk.sh` starts `com.arcsite.app.android/.FirstActivity` directly.
- **Slow proxy design:** the emulator's built-in `-netdelay` does not affect this Wi-Fi image, so `emulator.sh` uses `-http-proxy` with `slow_proxy.py`. Because the emulator passes resolved IPs (including fake-IP ranges such as `198.18.x.x`), `slow_proxy.py` resolves `ARCX_SLOW_HOSTS` per tunnel. The app HTTP client (`app_framework/http/client/impl/hv/http_client_hv.cc`) has a 5 s connect timeout and retries 3 times at 1 s intervals with the original request body (`send_time` unchanged), so the proxy lets TLS ClientHello through undelayed and slows subsequent chunks.
- **Debug builds (`-e debug`)** prompt "Select server" before email lookup or sign-in; pick Test.
- **`adb shell input text` is slow:** when editing a field, jump to the end (`keyevent 123`) and backspace (`keyevent 67`).
- **Do not submit sign-up against test:** it creates a real account.

## Cleanup

- Stop the background proxy and emulator (`adb emu kill`).
- Keep `app_framework/build` for faster incremental rebuilds.
- Restore the main `arcsite_x` checkout with the commands printed at the end of `sync.sh`; backed-up build byproducts remain under `$ARCX_VERIFY_STATE/backups/`.
