---
name: capture-cat-release
description: Build and install CaptureCat locally or prepare, commit, push, notarize, publish and audit a stable macOS GitHub Release with a signed Sparkle appcast. Use for CaptureCat release tasks, including 发版 and 更新 Sparkle. Exclude routine screenshot feature development.
---

# CaptureCat release

Work from the CaptureCat repo root. Set `S=.codex/skills/capture-cat-release/scripts`. Honor explicit limits. An install request ends after local verification. Preparation ends before push or publication. An audit is read-only. A full release includes the release commit, push, tag, GitHub Release, live appcast and download checks, and ends by replacing the local /Applications/CaptureCat.app with the released build.

## Inspect and prepare

- Inspect git status, staged and unstaged changes, branch, remote names and recent tags. Preserve unrelated work. Check README, LICENSE and the bundled Capso use grant before external distribution. Resolve unclear distribution rights before publishing.
- For publication, verify origin owner, visibility, write access and intended distribution audience. If absent, connect the user-designated repository or create one only with authorization for that owner and visibility. Never publish private sources by default. Fetch tags, reconcile main without force, inspect existing drafts and releases. Reuse the correct draft when resuming. Never replace published bytes or move a public tag.
- Check Developer ID team Q9MD524YL5, a working notarytool Keychain profile, GitHub authentication and Sparkle signing key availability before publishing. Never log or commit credentials. Do not use another app's private signing key.
- For release, compare project.yml with the latest stable tag, appcast and built plist. Use the requested newer numeric version or keep a newer project version, otherwise bump patch. Increase CURRENT_PROJECT_VERSION beyond every shipped build. Preserve com.marcusfei.InspectShooter, macOS 26+, hardened runtime and CaptureCat.icon. Write concise user-facing bullets from the actual diff in docs/releases/<version>.md. Explain manual installation for users migrating from builds without Sparkle.

## First Sparkle release

Inspect actual configuration before making changes. If missing, integrate the stable Sparkle 2 package via XcodeGen following [Sparkle setup](https://sparkle-project.org/documentation/). Retain SPUStandardUpdaterController in AppCore and wire Check for Updates into the menu. Keep Tools/test.sh's standalone swiftc integration harness working by isolating updater imports and calls under #if !INTEGRATION_TEST. Verify the actual Release build includes the framework and working menu.

Use the matched Sparkle distribution tools. Set up a dedicated Keychain account with generate_keys on first use only. Inspect tool help for account flags. Preserve the existing key on subsequent releases. Set SUPublicEDKey and SUFeedURL in the generated Info.plist through project.yml. Use a stable HTTPS endpoint accessible to installed clients. For a new public GitHub distribution default to https://github.com/OWNER/REPO/releases/latest/download/appcast.xml with appcast.xml attached to each stable release. Preserve any existing live endpoint. A private GitHub asset requires an authorized distribution mechanism. Never embed a GitHub token.

## Build and install

Run `xcodegen generate`, inspect generated changes, then `bash Tools/test.sh`. Check all four harnesses. Review git diff --check. For release, explicitly stage the reviewed files including notes, generated project and lockfile where applicable. Review the staged diff, commit and record HEAD. Build the exact committed tree with no unrelated build inputs. For local installation build the current workspace without committing or bumping.

```bash
set -euo pipefail
S=.codex/skills/capture-cat-release/scripts
DD=$(mktemp -d)
xcodebuild -project CaptureCat.xcodeproj -scheme CaptureCat -configuration Release \
  -destination 'generic/platform=macOS' -derivedDataPath "$DD" ARCHS=arm64 build
APP="$DD/Build/Products/Release/CaptureCat.app"
bash "$S/check-app.sh" "$APP"
```

Compare version and build with project.yml and inspect lipo -archs. For local installation stage with ditto, gracefully quit the installed CaptureCat, move the old bundle to a unique backup under build/, then replace /Applications/CaptureCat.app. Restore the backup on failure. Open the exact path, rerun check-app.sh, compare bundle contents and verify the running executable path. Preserve preferences and TCC. Report which manual checks were performed.

## Sign, package and publish

CaptureCat supports Apple silicon only. Before notarization, run `bash "$S/sign-release.sh" "$APP" "$IDENTITY"` with the Developer ID Application identity hash for Q9MD524YL5. This removes Intel slices from embedded Sparkle helpers and signs the distribution build. Use the dedicated Sparkle account `CaptureCat` and verify the appcast hardware requirement is arm64 on macOS 26.

1. Zip the signed app with ditto -c -k --keepParent. Submit via xcrun notarytool submit with --keychain-profile and --wait. Require Accepted, staple the app and run `bash "$S/check-app.sh" "$APP" --publish`. Check embedded feed and key against the prior trusted build. Verify no unintended project changes.
2. Stage the stapled app with ditto and an Applications symlink in an empty folder. Use hdiutil create -srcfolder with APFS and UDZO to produce CaptureCat-<version>.dmg. Sign with the same Developer ID Application identity and timestamp. Notarize, require Accepted, staple and validate the DMG. Mount read-only, repeat app checks, then detach. Record SHA-256. Never change the DMG after signing it for Sparkle.
3. Follow [Sparkle publishing](https://sparkle-project.org/documentation/publishing/). Use generate_appcast with the dedicated key account and --download-url-prefix pointing to the immutable tag download directory. Include the final DMG and corresponding release notes. Keep prior supported items and URLs, validate minimum OS and ensure all referenced notes and deltas are uploaded or inline. Preserve signed-feed requirements when enabled. Validate before upload with the audit command below.
4. Verify main still fast-forwards, push the release commit and check remote SHA. Create an annotated v<version> tag on that SHA and push that exact tag. If existing, verify the peeled commit. Use gh release create with --verify-tag --draft --notes-file and attach the DMG, appcast.xml and referenced assets. Verify draft notes, asset names and downloaded hashes. For a latest-download feed, publishing switches the feed immediately. Publish the verified draft with gh release edit --draft=false --latest. For separate hosting deploy the feed only after verifying live package URLs.
5. Fetch the embedded SUFeedURL and the expected release DMG unauthenticated for public distribution with curl -fLsS --proto '=https'. Compare downloaded SHA-256 to the local final file. Run the following against both staged and live artifacts, using the trusted local app and canonical pre-redirect asset URL.

```bash
python3 "$S/audit-feed.py" "$APP" "$FEED_FILE" "$DMG_FILE" "$ASSET_URL"
```

Verify tag SHA, latest stable status, exact notes and live assets. Test Check for Updates from a prior compatible installation in isolation when available. Distinguish feed validation from an actual upgrade. On failure identify the last verified step and resume safely.

6. Finish every full release by installing the exact stapled app that went into the DMG over /Applications/CaptureCat.app, following the local installation steps under Build and install. Do this without asking. Skip it only when the user says so. If the session cannot launch apps, complete the replacement and give the user the exact open command.

Report version/build, commit, tag, release and feed links, checksum, notarization, the locally installed version and remaining gaps.
