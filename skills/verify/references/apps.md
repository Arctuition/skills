# Apps

Local machine only. App work needs long first builds, so confirm that the change cannot be settled in a unit test or a backend log first.

## arcsite_x (Flutter and C++)

- **Android:** follow [arcsite-x-android.md](arcsite-x-android.md). Use a connected device, not an emulator. Its helper scripts own version alignment and the build.
- **Otherwise:** follow `CLAUDE.md` in arcsite_x. `ar-run.sh` builds and runs, and builds made with `-m` can be driven through the `app_agent_mcp` server.

## arcsite_ios

The app project is the `arctuition` submodule. Its nested submodules often carry local build fixes: do not reset them, and put both back on their original commits afterward.

- **Build:** scheme `ArcSite` in `Arctuition.xcodeproj`. Some prebuilt libraries have no arm64 simulator slice, so build for x86_64:

  ```bash
  xcodebuild -project Arctuition.xcodeproj -scheme ArcSite -configuration Debug \
    -destination 'generic/platform=iOS Simulator' ARCHS=x86_64 ONLY_ACTIVE_ARCH=NO build
  ```

- **Simulator:** use an iOS 18.5 runtime. Newer runtimes refuse x86_64 apps. Prefer an iPad, where most customers work.
- **Server:** choose it in the sign-in screen's server picker, or launch with it:

  ```bash
  xcrun simctl launch <UDID> com.arctuition.arcsite -ARServerURLKey https://testapi.arcsite.com/api/
  ```

- **Rosetta quirks:** wait for the welcome screen to settle before tapping, or the app can crash. If the screen stops responding after sign-in, terminate and relaunch; the session is kept. Type one field at a time and look at the screen between fields.
- **App data:** read the local database instead of counting on screen. `xcrun simctl get_app_container <UDID> com.arctuition.arcsite data` gives the container; the database is `Documents/<user hash>/ARDatabase.db`, with each record in a JSON `data` column.

## On either app

- Do not submit the sign-up form against test: it creates a real account.
- Match App behavior to the server through the request log ([environments.md](environments.md)). The App retries, so count requests, not taps.
- A backend change must still serve App versions already installed. Check the oldest payload shape in use, not just the current build.
