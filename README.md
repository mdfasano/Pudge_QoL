# Pudge QoL

Quality-of-life tweaks for World of Warcraft, one feature per file. Each feature can be toggled from the Pudge QoL options panel.

## Publishing a new version

Releases are built automatically. Pushing a tag to GitHub runs the **Release AddOn** workflow (`.github/workflows/release.yml`), which uses BigWigsMods/packager to build the addon zip and create a GitHub release. WowUp reads that release, so you don't upload anything by hand.

### 1. Make sure `main` is up to date

```
git checkout main
git pull
```

Confirm the change you want to release is merged into `main`.

### 2. Pick the next version number

List the existing tags, newest first:

```
git tag --sort=-v:refname | head -5
```

Use the next number in the sequence (for example, if the latest is `v1.18`, the next is `v1.19`). Use a bigger jump for bigger changes if you like. Don't edit the version in the `.toc` files. The packager fills it in from the tag.

### 3. Create the tag

Lightweight tag (simplest, no author email is recorded):

```
git tag v1.19
```

Or an annotated tag. This records your git identity, so `user.email` must be GitHub's no-reply address, or GitHub will reject the push with `GH007`:

```
git tag -a v1.19 -m "v1.19"
```

### 4. Push the tag

```
git push origin v1.19
```

Pushing only the tag publishes the release. Pushing `main` alone does not.

### 5. Check the release

1. Open the repo's **Actions** tab and wait for **Release AddOn** to finish with a green check.
2. Open the **Releases** page. The new release should contain `Pudge_QoL-v1.19-forever.zip` and `release.json`.
3. In WowUp, the addon should show the new version after its next refresh.

## Troubleshooting

- **`tag 'vX.Y' already exists`**: pick a new version number. Published tags shouldn't be reused. If you made the tag by mistake and haven't pushed it, delete it locally with `git tag -d vX.Y`.
- **Tag pushed but no release appeared**: check the Actions tab for a failed run. A failed run usually shows the reason in its log.
- **Wrong zip name or contents**: check `.pkgmeta`. Files listed under `ignore` are left out of the zip.

## Notes

- The release is only as good as what's on `main` at the time you tag it. Test changes in-game before tagging.
- Never move or re-push an existing tag. Players who already downloaded it would get a different build under the same version.
