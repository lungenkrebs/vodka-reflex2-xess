# Corresponding source (GPL-3.0-or-later)

The `vodka.exe` asset in the GitHub release is a build of:

- **Upstream:** VODKA v0.7.0, commit `ad61e45734ef790fe2de3f16e425eb566e48fc2d`
  - https://github.com/skuza-oss/vodka (mirror: https://git.gtahub.st/skuza/vodka)
  - tag `v0.7.0`
- **Patch:** [`patch/vodka-0.7.0-xess-framewarp.patch`](patch/vodka-0.7.0-xess-framewarp.patch)
  (3 files, 31 insertions, 8 deletions)

## Build

Toolchain: Rust 1.98.1 (`rust-toolchain.toml` of the upstream checkout), MSVC x64, Windows SDK,
DirectX Shader Compiler (DXC) available in `PATH` or via the `DXC` environment variable.

```powershell
git clone --depth 1 --branch v0.7.0 https://github.com/skuza-oss/vodka vodka-src
cd vodka-src
git apply ..\patch\vodka-0.7.0-xess-framewarp.patch

$env:VODKA_BUILD_ID = 'ad61e45734ef-<yyyyMMddHHmmss>'
$env:RUSTFLAGS = '-C target-cpu=x86-64-v3'
$env:CARGO_PROFILE_RELEASE_LTO = 'fat'
$env:CARGO_PROFILE_RELEASE_CODEGEN_UNITS = '1'
$env:CARGO_PROFILE_RELEASE_DEBUG = '0'
$env:CARGO_PROFILE_RELEASE_STRIP = 'symbols'
cargo build --release -p larp
```

The binary is `target\release\vodka.exe`. It uses the `shader-replace`, `dlss`, `fsr`,
`streamline` and `D3D12` folders of the installed VODKA 0.7.0 package (same upstream version).

The patch is released under GPL-3.0-or-later, like VODKA. Third-party components keep their
upstream licenses; see the upstream `LICENSE` and `CREDITS`/`README`.
