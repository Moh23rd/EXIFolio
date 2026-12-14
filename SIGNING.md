# Release signing

Android accepts an update only when the new APK has the same application ID
and is signed with the same key. The Frames release key is stable, so a new
APK installs over an old one.

The key is not in this repository.

## The key files

- `android/signing/frames-release.p12`: the private key and its certificate.
- `android/key.properties`: the passwords and the path to the key.
- `android/signing/github-secrets.txt`: the values for the GitHub secrets.

All three are ignored by Git. Keep two backups in different safe places. If
you lose the key or its passwords, you cannot sign an update. A new key needs
a new install.

The alias is `frames`. The key is RSA 2048 and valid for 10,000 days.

The `storeFile` value in `android/key.properties` is relative to `android/app`.
It is `../signing/frames-release.p12`. Keep the key at
`android/signing/frames-release.p12`.

## Make the key (one time)

Run:

```sh
bash tool/create_signing_key.sh
```

The script stops if a key already exists. It does not print the passwords.

## Add the GitHub secrets

Open the repository on GitHub. Go to **Settings → Secrets and variables →
Actions**, then add these repository secrets:

- `KEYSTORE_BASE64`: the base64 text of the keystore.
- `KEYSTORE_PASSWORD`: the password from `android/key.properties`.
- `KEY_ALIAS`: `frames`.
- `KEY_PASSWORD`: the same key password.

Use the values in `android/signing/github-secrets.txt`. The CI writes
`android/key.properties` from these secrets and signs the APK.

If the secrets are missing, the build stops with a clear message.

## Build locally

Copy the key and `android/key.properties` to the same paths on your machine.
The `storeFile` line is relative to `android/app`, so it finds the key. If your
file has an absolute path, replace it with `../signing/frames-release.p12`.
Then run:

```sh
flutter build apk --release
```

The build uses the release key when `android/key.properties` exists. Without
the file, the build uses the debug key, so a local test build still works.

## Updates

- Keep the application ID `app.exifframe`.
- The CI uses the GitHub run number as the Android version code, so each
  release gets a higher code than the one before it. The `+N` in
  `pubspec.yaml` is the local build number; the two can differ.
- The first APK with the release key needs one uninstall of an old
  debug-signed APK. After that, new APKs install over the old app.
