# arcsite_x on an Android device

Local machine only (the scripts assume macOS). Verify on a connected test phone or tablet. Do not create or start an emulator: it is slow, has no 4x MSAA config, so the App aborts at startup, and tends to hang. If no device is connected, ask the user to connect one, and build while you wait.

Helper scripts live under `scripts/arcsite-x-android/` in this skill (`$S` below). They work in the main `arcsite_x` checkout, not a worktree. Override paths with `ARCX_MAIN`, `ANDROID_HOME`, `NDK_ROOT`, `FLUTTER_ROOT`, `SDK_CMAKE_BIN` and `ARCX_VERIFY_STATE` (default `~/.cache/arcsite-x-verify`: screenshots and byproduct backups). With several devices connected, set `ANDROID_SERIAL`.

## Steps

1. **Align revisions (dry run first):**

   ```bash
   "$S/sync.sh" -n origin/develop <FLUTTER_REF>
   "$S/sync.sh" origin/develop <FLUTTER_REF>
   ```

   - `<FLUTTER_REF>` is an `arcsite_flutter` branch or commit; leave it out to use the pinned commit. A warning that it is not based on the pinned commit means FFI bindings may not match `app_framework`.
   - The superproject, `app_framework`, `arcsite_flutter` and its submodules (`skia_canvas`, and the `blocks` and `sample_drawings` bundled in the App) are checked out detached at matching commits. No local branch moves.
   - Build byproducts (`lib/generated_bindings.dart`, `pubspec.lock`, `scripts/pubspec.lock`) are backed up and reset. Any other local change stops the script before anything moves; ask the user before stashing or discarding it.

2. **Build the APK:** run `"$S/build.sh"` in the background. It calls `ar-build.sh` for a debug build with the agent MCP driver (`-m`) and without Sentry (`-u`), and prints the APK path. The first C++ build takes about 17 min; keep `app_framework/build` (~9 GB) so later ones are incremental.

3. **Prepare the device:** the screen must stay on and unlocked. In arcsite_x, `scripts/agent_mcp/android-test-device.sh status` shows its state and `prepare` keeps it awake. If it is locked, ask the user to unlock it; never ask for the PIN.

4. **Install and drive:**
   - **With the `arcsite` MCP tools** (sessions opened in arcsite_x; the server needs `git submodule update --init app_agent_mcp` there): `app_launch` with `platform: "android"` and `appPath` set to the APK installs and starts it. Then use `ui_tree_snapshot`, `ui_click`, `ui_type`, the `canvas_*` tools, `app_screenshot` and `app_logs`. Details: *Android* in `app_agent_mcp/README.md`.
   - **Without them:** use adb.

     ```bash
     "$S/adb.sh" install -r <APK>
     "$S/adb.sh" shell am start -n com.arcsite.app.android/.FirstActivity
     "$S/ui.sh"            # labeled and editable nodes with their bounds
     "$S/adb.sh" shell input tap <X> <Y>
     "$S/shot.sh" <NAME>   # saves a downscaled PNG and prints its path
     ```

5. **Count API requests:** clear with `"$S/adb.sh" logcat -c`, act, then run `"$S/requests.sh" <PATH_FRAGMENT>` for the App's request URLs, status codes and retries. Cross-check in Graylog (`source:arc-test`).

6. **Compare before and after:** sync `arcsite_flutter` to the commit before the change, build, install and repeat the same steps, then sync back. C++ is rebuilt only if `app_framework` changed.

## Gotchas

- **The device holds real App data.** Installing with `-r` keeps the login and drawings. If the install is refused because of another signature (the Play Store build) or a higher version code, the only way on is to uninstall, which deletes that data: ask the user first.
- **Wireless debugging:** pair and connect with the SDK's adb (`"$ANDROID_HOME/platform-tools/adb" pair`). A device paired by another adb fails with `CERTIFICATE_UNKNOWN`. The user types the pairing code.
- **Debug builds** ask to "Select server" before email lookup or sign-in; pick Test.
- **Launching:** `adb shell monkey -c LAUNCHER` misses the entry activity; use the `am start` command above.
- **Slow typing:** `input text` is slow. To edit a field, jump to the end (`keyevent 123`) and backspace (`keyevent 67`).
- **Slow network:** `DebugSettingProxyEnabled` in the App's Debug Settings sends API calls through a proxy on `127.0.0.1` (port 8888 by default, read at startup). Run `"$S/adb.sh" reverse tcp:8888 tcp:8888`, turn the setting on, relaunch, and throttle in Charles or Proxyman on the Mac. The API client has a 5 s connect timeout and retries 3 times with the original request body.
- **macOS bash 3.2:** keep the helper scripts free of bash 4 features (`mapfile`, associative arrays).

## Cleanup

- Turn the proxy setting off and remove its `adb reverse` mapping if you used it.
- Run `android-test-device.sh restore` if you ran `prepare`.
- Put the checkout back with `"$S/sync.sh" --restore`. It returns every repo to the branch or commit it was on before the first sync, however many syncs you ran. Byproduct backups stay in `$ARCX_VERIFY_STATE/backups/`.
