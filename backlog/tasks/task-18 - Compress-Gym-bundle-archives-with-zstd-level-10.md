---
id: TASK-18
title: Compress Gym bundle archives with zstd level 10
status: Done
assignee: []
created_date: '2026-12-18T15:45:15Z'
updated_date: '2026-12-18T16:12:59Z'
labels:
  - nix
  - docker
milestone: m-1
dependencies: []
references:
  - vms/gym/default.nix
  - vms/gym/manifest.py
  - vms/gym/load.sh
  - vms/gym/service.nix
  - testing.md
modified_files:
  - vms/gym/default.nix
  - vms/gym/manifest.py
  - testing.md
type: enhancement
ordinal: 36000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Follow-up to TASK-17.

The opt-in Gym bundle stores seven linux/amd64 images as gzip archives (806934407 bytes total on 2026-12-18), gzip -1 for pulled images and dockerTools default gzip for the Nix-built stand-ins. Recompressing the retained archives with zstd level 10 is expected to shrink the bundle by roughly 200 MB with negligible guest decompression cost measured against the unpack-dominated load time.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Bundle archives use zstd level 10; total compressed bytes are measured against the 806934407-byte gzip baseline and the seven predicted image IDs in the bundle manifest are unchanged
- [x] #2 A fresh bundled QEMU x86-64 guest loads and verifies all seven images from the zstd archives into rootless Docker, skips unchanged images on reboot, and the offline deployment and PostgreSQL persistence checks in tests/gym-spike.py pass
- [x] #3 Dated implementation notes give reproduction commands, measured sizes and times, decisions and tradeoffs including alternatives rejected, and checks not run are recorded explicitly
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Change vms/gym/default.nix to emit <key>.tar.zst at zstd level 10 (pulled archives compressed directly; Nix-built archives gunzipped then compressed), generating the manifest from intermediate uncompressed tars so predicted image IDs are unchanged.
2. Update vms/gym/manifest.py for the intermediate tars and .tar.zst names in the manifest; keep load.sh loading via docker image load (guest Docker zstd support is the open risk, verified by the spike run).
3. Update living docs that name the old archives (testing.md wc glob).
4. Build gym-bundle, compare total bytes and manifest IDs against the retained gzip bundle, and host-load one zstd archive as a smoke check.
5. Rebuild qemu-image-gym and run tests/gym-spike.py --bundled on a fresh clone; record sizes, images-ready time, reboot skip, offline redeploy and persistence.
6. Run nix fmt, lychee offline and the all-systems flake check; record dated evidence in the task notes and complete the task.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
2026-12-18 — Bundle rebuilt with zstd level 10. nix build of gym-bundle took 51s wall on this host; archives total 598333537 bytes vs the 806934407-byte gzip bundle (-208600870, -25.9%): api 79761603, caddy 19871366, frontend 15035349, observe 142478571, pgadmin 138506847, postgres 127094521, verify 75585280. The generated manifest image IDs are byte-identical to the retained gzip bundle manifest (only archive suffixes differ), as expected because IDs derive from uncompressed layer digests. Host Docker 28.2.2 (overlay2) loads frontend.tar.zst and caddy.tar.zst directly and tags them correctly; its graphdriver image IDs differ from the predicted containerd IDs, so the guest run remains the ID authority. Guest (rootless Docker 29/containerd) zstd load support is still to be verified with tests/gym-spike.py --bundled.

2026-12-18 — zstd level 10 adoption, measured on this 8-thread KVM host. vms/gym/default.nix now stages uncompressed tars (copied for pulled images, gunzipped for the Nix-built ones), generates the manifest from them, then compresses each archive with zstd -10 (single-threaded by default, pkgs.zstd added to nativeBuildInputs); vms/gym/manifest.py globs *.tar and reports *.tar.zst archive names. load.sh/service.nix unchanged because the guest daemon loads .tar.zst directly (verified below); testing.md measurement glob updated to *.tar.zst. Level choice: recompressing a 1786512384-byte concatenation of the postgres+pgadmin+observe+api archives (671582900 bytes at gzip -1) with -T0 gave L3 553718462 bytes in 2.1 s, L7 512616088 in 13.3 s, L10 491758672 in 18.9 s, L13 488883845 in 54.6 s, L19 437844408 in 256.3 s, with decompression about 2 s at every level. L10 is the knee: L19 buys only about 54 MB more on that subset at 13x compress time. Rejected: gzip -9 (738882331 bytes for the full bundle, and only about 0% on the dockerTools-built images), a zstdcat pipe in load.sh (unneeded once direct load verified in the guest; avoids a guest zstd dependency) and thread-count variance in the Nix builder (single-threaded zstd keeps the bundle hash host-independent; L10 single-threaded took 44.9 s on the subset). Layer dedup between api/verify and image-variant swaps (for example postgres Alpine) remain possible but need a loader rewrite or re-qualification and were out of scope. Bundle build took 51 s wall; archives total 598333537 bytes vs 806934407 for gzip (-208600870, -25.9%): api 79761603, caddy 19871366, frontend 15035349, observe 142478571, pgadmin 138506847, postgres 127094521, verify 75585280. Generated manifest IDs are identical to the retained gzip bundle (archive suffixes aside), since IDs derive from uncompressed layer digests. qemu-image-gym rebuilt at 2348351488 bytes vs 2555772928 for the gzip bundle (-207421440), qemu-img check clean. Bundled spike run (trial .scratch/gym-7nt1_e6s, log .scratch/task18/spike-bundled-zstd10.log; fresh 4 vCPU/4096 MiB guest, loopback SSH only, network none builds, pull never): Initial images 0 with Verified loaded for all seven .tar.zst archives into rootless Docker 29/containerd and every image ID matching the manifest; images ready 326.7 s (task TASK-17 gzip bundled arm was 358.0 s, n=1 per arm and unpack-dominated, so no speed claim); initial Used 9564704768 Avail 10049429504, Docker root 4178755584 bytes (within 102400 bytes of the gzip run); first/second offline deployments 82.9/43.6 s served the changed source with the PostgreSQL retained row intact; reboot showed Initial images 9, Verified unchanged for all seven, ready in 24.0 s, Avail 9612300288 bytes (about 208.6 MB more than the gzip run at matched stages, the retained-archive saving). Host Docker 28.2.2 overlay2 also loads the .tar.zst archives directly, but its graphdriver IDs differ from containerd IDs, so the guest run is the ID authority. Validation: nix fmt clean, lychee --offline 0 errors, nix flake check --no-build --all-systems path:./vms passing including gym-bundle and qemu-image-gym evaluation. Not run for this change: the streamed control arm against zstd archives (the uncompressed tars inside are identical, so the control comparison is unchanged in substance), ARM64 (the bundle pins linux/amd64), system/rootful Docker, Windows/macOS/8 GB hosts, and the desktop editor steps.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Gym bundle archives now use zstd level 10 instead of gzip: 598333537 bytes vs 806934407 (-25.9%), manifest image IDs unchanged, and qemu-image-gym shrinks to 2348351488 bytes (-207421440). A fresh bundled guest verified all seven images loaded from .tar.zst into rootless Docker, skipped unchanged images on reboot, and passed the offline redeployment and PostgreSQL persistence checks (images ready 326.7 s initial, 24.0 s reboot). Level 10 was chosen from a measured size/time curve as the knee before level 19; dedup and variant swaps remain unevaluated follow-ups. Not tested here: streamed control arm with zstd archives, ARM64, system Docker, Windows/macOS/8 GB hosts, editor steps.
<!-- SECTION:FINAL_SUMMARY:END -->
