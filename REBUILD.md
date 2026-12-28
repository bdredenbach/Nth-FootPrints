# Rebuild Nth-FootPrints

This Android debug build procedure uses the [December 28, 2026 snapshot](https://github.com/bdredenbach/Nth-FootPrints/tree/8a7a1e5fb60020be1fddad3c6e7e1ba09b8af102) of `main`. The original source commit is `8a7a1e5fb60020be1fddad3c6e7e1ba09b8af102`. The recovery branch keeps that commit as its parent. The script checks the committed tree and required files, then exports that exact revision when requested. It ignores local source edits.

## Recover on a new machine

Use a full Git clone, Bash and tar on Linux or WSL. Use a new path for each build. Install the matching tools in the same environment as the shell.

Node 24 with npm, Java 21, Python 3, Android platform 36 and Build Tools 36.0.0. Provide several GiB of free space for the large-file regression. Set a numeric GITHUB_RUN_NUMBER to override local debug version code 1. Set ANDROID_HOME and put the SDK command-line tools and Build Tools on PATH. Install the matching platform packages and accept their licenses. Gradle needs access to the configured repositories or a complete dependency cache.

```bash
git clone --branch recovery/rebuild-20261228 https://github.com/bdredenbach/Nth-FootPrints.git
cd Nth-FootPrints
bash rebuild.sh check
bash rebuild.sh build ../Nth-FootPrints-restored
```

The check is read-only. The build creates a new source export and leaves it for inspection, including after a failure. It never replaces an existing directory. A passing source check only establishes Git object integrity and required file presence. Check the actual result of a new build before treating the snapshot as tested.

## Verify the result

Find the test package at `android/app/build/outputs/apk/debug/app-debug.apk` inside the export. A debug key may differ between machines. Preserve the original signing or upload key and its unlock information in separate protected backups. Compare certificates before installing over an existing app. Never commit credentials or user data.

The local procedure mirrors the pinned android-apk.yml steps that prepare the web bundle, generate the Capacitor 8 native project, inject the widget, set the version, add permissions and compile 0.11.0. Use dist/ for a web-only recovery. The journal and its photos are device data. Follow docs/PHONE-RESCUE.md before replacing a working installation. npm has no committed transitive lockfile here. Keep a tested dependency cache.

## Keep an independent copy

From the full clone, create a new bundle outside the repository and verify it. Store it on an independent protected drive. Git bundles omit untracked files, service data, LFS object content and release attachments. Keep those separately if needed.

```bash
git bundle create ../Nth-FootPrints-20261228.bundle --branches --tags --remotes
git bundle verify ../Nth-FootPrints-20261228.bundle
```

The recovery revision is fixed. After new work, back up the updated branches and repeat the clean build against a newly reviewed revision.
