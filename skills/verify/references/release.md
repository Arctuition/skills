# After a release

Production checks are read-only. If the change can only be proven by a write, ask the user who should do it and on which account.

1. **Confirm the version.** Check that the running commit contains the change and that nothing is in flight ([environments.md](environments.md), `environment=prod`). A green merge is not a release: a backend PR ships on merge only when its first checkbox was ticked, and each arcsite_web app has its own production job (`arcsite-deploy-prod-web`, `-h5`, `-enterprise`, `-node-server`, and so on).
2. **Check the entry pages.** After a web or H5 release, run this from arcsite_web. It is anonymous, sends only GET and HEAD, and prints the live build ids:

   ```bash
   node e2e/production/smoke.mjs
   ```

   Jenkins `arcsite-web-prod-smoke` runs the same script after each production web or H5 deploy, so its last result is enough when the bundled browser is missing.

3. **Exercise the changed path** in production without writing, or find real traffic using it in the logs.
4. **Read the logs since the release.** Look for new 500s and for the changed endpoint's business failure codes, grouped by `image_name`. Several releases can ship within an hour, so count every version that contains the change. Compare with the same hours of an earlier weekday: customers are mostly in the US, so the hours after a daytime release in Asia are quiet and prove little.
5. **Check Sentry** for issues first seen after the release, in the project of the app that shipped.
6. **Allow for old clients.** Open tabs keep the previous bundle and installed Apps lag for months. Errors from them after a release are a compatibility problem, not noise.

If traffic has not reached the change yet, say so and name when to look again, instead of reporting it as healthy.
