# Maximum Performance TinyCore Packages

TinyCore `.tcz` extensions compiled with aggressive optimization flags,
built by GitHub Actions inside the `docker-tinycore` image.
Currently built for **alderlake** only (add an arch to the matrix in
`.github/workflows/build.yaml` to build for more).

## Packages

| Package | Version | Notes |
|---|---|---|
| MicroPython | 1.29.0 | |
| OpenTTD | 16.0 | |
| Wine (Staging) | 12.0-rc3 | `-Ofast` broken, uses `-O3` |
| Wine (TKG) | master (12.0-rc2) | same as Wine |
| Wine (CachyOS) | 11.0_20261203 | same as Wine |
| LibreWolf | 162.0.1-1 (main) | |

Versions live at the top of each `scripts/<package>/build.sh`.
Wine-TKG and LibreWolf build their upstream `main`/`master`, so their
version is whatever was current when the workflow ran.

## Layout

- `scripts/common.sh` — everything shared: TinyCore release/kernel,
  fake `uname`, mirror, optimization flags, `.tcz` packaging, Wine build.
- `scripts/<package>/build.sh` — only that package's version, deps and build.
- `.github/workflows/build.yaml` — one matrix job per package.
  Artifacts are the `.tcz` plus a separate log artifact; the workflow
  never commits back to the repo, and a failed build fails the job
  (no empty artifacts).

## Cache

Every build compiles through sccache (C/C++/Rust) and reuses the
tce-load downloads, both persisted between runs with `actions/cache`
keyed by arch + package + build script hash. The first run of a
package is cold; rebuilds after small changes reuse most objects.

## Updating

- Package: bump `VERSION` in its `build.sh`.
- TinyCore: when the docker image moves to a new release, update
  `TC_RELEASE` and `TC_KERNEL` in `scripts/common.sh` together.
  `TC_KERNEL` must exist as `alsa-modules-<kernel>.tcz` in the mirror,
  otherwise `tce-load` aborts before installing anything.
  The scripts check the image's release and fail early on mismatch.

## Flags

`-Ofast -march=<arch> -fmerge-all-constants -fno-semantic-interposition
-ftree-vectorize -fipa-pta -funroll-loops -floop-nest-optimize`,
plus LTO where it works. These prioritize performance over portability
and standards compliance (`-Ofast` assumes no NaNs / signed overflow).
