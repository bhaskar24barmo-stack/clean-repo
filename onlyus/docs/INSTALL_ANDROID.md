# Installing ONLYUS on Android

ONLYUS releases are distributed as APK files from the official [GitHub Releases page](https://github.com/bhaskar24barmo-stack/clean-repo/releases). Download the APK and its `.sha256` checksum from the same release. Verify the checksum before installing when possible:

```bash
sha256sum -c ONLYUS-v2.0.0.apk.sha256
```

## Install or update

1. Download `ONLYUS-v2.0.0.apk` from the official release page.
2. Open the downloaded APK. If Android asks, allow the browser or Files app to install unknown apps, then return and tap **Install**.
3. If Android reports a signature conflict, do not uninstall the existing app until you have confirmed that you have a compatible signed update and backed up any needed local-only data. An update must be signed with the same Android signing key as the installed build.
4. Google Play Protect may display an unknown-source warning because the APK is distributed directly rather than through Google Play. Only install a build downloaded from the official release page, and review its checksum.

## Sign in and connect with a partner

1. Open ONLYUS and create an account, or sign in to an existing account.
2. If email verification is enabled, follow the verification link and return to the app.
3. Create a private couple space and share the one-time invite link or code with your partner, or enter the code they share with you.
4. Each couple space is limited to two accounts. Keep invite links private; they expire after seven days and can be replaced from the waiting screen.

## Notifications and calls

Allow notifications when prompted. For more reliable background notifications and incoming calls, review your phone’s battery-optimization settings for ONLYUS. Call quality and push notifications depend on the deployment’s configured services.

## Building a release APK

The repository’s `Android APK Release` GitHub Actions workflow builds a signed APK when a `v*` tag is pushed. Configure the required repository Actions secrets before tagging a release: `ONLYUS_KEYSTORE_BASE64`, `ONLYUS_KEYSTORE_PASSWORD`, `ONLYUS_KEY_ALIAS`, `ONLYUS_KEY_PASSWORD`, `VITE_SUPABASE_URL`, and `VITE_SUPABASE_ANON_KEY`. To update an already-installed app, the keystore must be the same signing key used by that installed APK. Optional integrations may require `GOOGLE_SERVICES_JSON_BASE64`, `VITE_VAPID_PUBLIC_KEY`, `VITE_LIVEKIT_URL`, or other provider configuration. Never commit signing material or privileged service-role credentials.
