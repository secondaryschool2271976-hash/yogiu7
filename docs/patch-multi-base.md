# Multi-base patch delivery, smallest backward-compatible design (proposal, 2026-12-18)

Android only. Nothing here changes the PC route, the live feed, or any build/release workflow in
production; the publisher hunk below is a proposal, not an applied change.

## The constraint

The client holds one manifest URL (`autoload/patch_fetch.gd:25` android, `:29` pc) and the publisher
copies each new manifest onto the same file name (`patch-release.yml`, "Publish to update-feed":
`cp "$manifest" "$RUNNER_TEMP/feed/patch_manifest.json"`). One file, one base. Publishing a patch
for a new base therefore replaces the manifest older clients depend on: patch 22 is served to base
97446913 today, and a 2.2.9 publish would make those clients refuse and lose it.

## The design: three changes, two of them additive

1. **A base-specific manifest name, added beside the old one.** `patch_manifest.json` becomes
   `patch_manifest-<base_apk_version>.json` by inserting the code before the extension. The same
   rule gives `patch_manifest_pc-<pc_version_code>.json` without a platform branch, and it cannot
   collide with the old name or with another build's name.

2. **The client asks for its own name first, and falls back only on a confirmed 404.**
   `_load_manifest` fetches the base-specific name; `route_for_status()` decides: `200`/`206` -> use
   it, `404` -> read the old name, anything else -> error, no fallback. A base-specific manifest
   that exists but is malformed is an error, never an absence. Validation after that point is
   unchanged: platform, base, `patch_url`, and the signature at mount.

3. **The installed patch counts only for the build it was made for.** `_read_installed_version`
   returns 0 when `current.json`'s `base_apk_version` is not this build's code. Without it, a client
   that updates the APK from base A to base B while holding patch 7 of A would refuse B's patch 3
   forever, because `want <= installed_version` compares numbers from two series.

## The publisher side (proposal, not applied)

```
-          cp "$manifest" "$RUNNER_TEMP/feed/patch_manifest.json"
+          base="${{ inputs.base_apk_version }}"
+          cp "$patch"    "$RUNNER_TEMP/feed/patch-${version}-${base}.pck"
+          cp "$manifest" "$RUNNER_TEMP/feed/patch_manifest-${base}.json"
+          if [ "$base" = "${{ inputs.legacy_base }}" ]; then
+            cp "$manifest" "$RUNNER_TEMP/feed/patch_manifest.json"
+          fi
```
plus a `legacy_base` input (default: the code patch 22 serves today, 97446913) and the `git add`
list updated to the two new names. The legacy file is therefore written only by a publish for the
legacy base, and a publish for any other base cannot touch it.

## Migration order

1. Client change lands in the next full build. Old clients are untouched: they only ask for the old
   name, and the old name keeps its bytes.
2. Publisher change lands.
3. First base-specific manifest is published for the new base; `patch_manifest.json` is not touched.
4. The legacy name is repointed only when a base is retired.

## What this does not solve

- One patch still targets one base; that is the format.
- A client on a retired base gets nothing, quietly, which is correct.
- Cached code is a content problem, not a routing one. Measured on 2.2.9 at `PatchBoot._init`:
  `SaveData` and `custom_effects_traps` are already cached by their `.gd` resource paths, so a patch
  carrying them mounts, verifies, and changes nothing, and the boot watchdog never sees it. The
  guard is a preload census taken per base, and a publish-time refusal when a changed `.gdc` is in
  that list. One sample instant is not evidence that a script is safe to patch: the census has to be
  re-measured for the base being patched, and a script absent from one census is only a candidate,
  not a clearance.

## Tests

`tests/patch_route_cell.tscn` (offline, headless) proves naming, the routing decision, per-base
installed state, and that the legacy URL string is unchanged. Measured 2026-12-18: 15 checks,
0 failed.

Not covered by the cell, and how each is covered instead:
- **old client compatibility** - structural: the old binary reads only the legacy name, which this
  migration never rewrites. D1 in the cell guards the string; the publisher rule guards the bytes.
  An end-to-end proof needs the previous build run against the new feed layout.
- **wrong-signature refusal** - mount time, unchanged here: the client installs, `PatchBoot` refuses
  with `signature_invalid`, and the base pack runs. The routing rule makes sure a wrongly signed
  base-specific manifest is never swapped for the legacy one.
- **routing over real HTTP** - needs a server and two manifests; measured in the rig, not in the
  cell.

## Two corrections from the first round of tests (2026-12-18)

**The signature is now checked before anything is replaced.** It used to be a mount-time check only,
so a manifest signed by the wrong key was downloaded and installed OVER a patch that was installed
and working, and the next boot refused to mount it: the player lost a good patch to a bad candidate.
Measured on the rig: patch 5 active, candidate 6 signed by another key -> "installed
patch_version=6", then "PATCHBOOT mounted=0 reason=signature_invalid" with the good patch already
gone. `_signature_ok()` in patch_fetch now runs before `manifest` is set, with the same signed
payload and the same public key the mount uses. After the change: the candidate is refused at fetch
("signature_invalid patch_version=6"), current.json keeps patch 5, and the next boot still mounts
patch 5.

**The base-specific name is Android only.** The first cut applied the rule on both platforms, which
made the PC client ask for a URL it never asked for before - a behaviour change with no benefit,
since no PC base-specific manifest exists. The rule is now gated on `_platform() == "android"`, and
the request log confirms the PC client makes exactly one call, to `patch_manifest_pc.json`.
