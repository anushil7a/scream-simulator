# Isolated development tools on Sameer-PC

## Approved follow-up installations

All four packages live under the enclosing workspace's `work/toolchain` directory, outside Rojo's deployment tree.

- **pre-commit 4.7.0** uses a dedicated Python 3.12 environment. To reproduce, create a virtual environment and run its `python -m pip install --only-binary=:all: pre-commit==4.7.0`. Validate the checked-in configuration with `pre-commit validate-config`. A Git conditional include selects the hook directory only for the audited linked worktree. The local hook runs `git diff --cached --check`; it fetches no third-party hooks. A disposable repository accepted clean input and rejected staged trailing whitespace.
- **SOPS 3.13.3** uses the official Windows amd64 binary. Verify the release asset SHA-256 `a4a9a398858fe8b2ef72d9686d930bf7c5cece9be74ad83ac3b53cfdd70e6b1c` before execution. A synthetic JSON document encrypted to an ephemeral age recipient and decrypted exactly. An unrelated key failed. Team recipients and backup custody must be defined before encrypting real project secrets.
- **ProfileStore 1.0.3** uses upstream commit `45c9847cbcf1fc260369c50eb335aba7c35aecdd`. Build from its checkout with `rojo build default.project.json -o ../ProfileStore.rbxm`. Luau compilation and Rojo packaging passed. The resulting model is for isolated evaluation; the game's existing lease protocol continues to own player data. Runtime save/load and migration remain untested.
- **Stable Fast 3D** ran locally at source commit `ff21fc491b4dc5314bf6734c7c0dabd86b5f5bb2` with model revision `f0c9a8ffd62cb1bbc8a7a53c9f87a0be1b6be778`. The weights matched the published SHA-256 `a3416e1cf654e7d4f5e75f116cec2c3f0a14501a77d30c2f6068bbda178de388`. The isolated Python 3.11 environment uses PyTorch 2.8.0+cu128, torchvision 0.23.0, CUDA 12.8 and the two compiled upstream extensions. With cached DINOv2 and CLIP encoders, offline GPU inference on the upstream transparent chair image produced a 693,400-byte GLB with 20,020 triangles and two textures. The local fixture `work/toolchain/sf3d-smoke.py` checks GLB framing and reloads the mesh. Background removal, Roblox import and mobile performance require separate checks.

Reviewed December 1, 2026 on Windows x64. The shell resolved neither executable before installation. A filename scan covered accessible files under Documents/Codex, standard user tool roots, local Programs, Codex, Pinokio, Program Files and Chocolatey. The project uses Rojo and the Luau CLI already.

## Lune 0.11.2 · operational

Sol can run trusted offline fixtures for Roblox datatypes or model serialization. Astra reviews fixture assumptions and retains Studio for engine physics, replication, streaming, rendering, audio and device checks. Lune scripts can access files, processes and the network with the caller's permissions. Use authored fixture code in the project sandbox.

GitHub identified owner `lune-org`, 1,004 stars, a non-archived repository and release v0.11.2 dated November 30, 2026. The release uses the Windows x86_64 MSVC target. Its publisher workflow builds with Cargo's locked manifest and calls a ZIP script that stages the resulting executable. The pinned ZIP contained only `lune.exe`. MPL-2.0 license text is installed alongside it. The download SHA-256 matched GitHub's release-asset digest. This establishes publisher artifact integrity; an independent signature or reproducible build was not verified. [Release](https://github.com/lune-org/lune/releases/tag/v0.11.2) · [Build](https://github.com/lune-org/lune/blob/v0.11.2/.github/workflows/release.yaml) · [Packaging script](https://github.com/lune-org/lune/blob/v0.11.2/scripts/zip-release.sh) · [License](https://github.com/lune-org/lune/blob/v0.11.2/LICENSE.txt)

The public repository advisory feed and the direct OSV package/version query returned no records. An OSV batch query for 393 tagged Cargo.lock registry entries returned unmaintained-crate notices for chrono and stdweb, and a private-cookie nonce advisory involving POSIX fork. The tested Windows datatype and serialization uses do not exercise private cookies or fork. No exploitability analysis of the binary or non-registry sources was performed. [chrono](https://osv.dev/vulnerability/RUSTSEC-2026-0543) · [cookie](https://osv.dev/vulnerability/RUSTSEC-2026-0594) · [stdweb](https://osv.dev/vulnerability/RUSTSEC-2020-0056)

Install location is `<Codex workspace>/work/toolchain/lune/0.11.2`. The standalone binary reported `lune 0.11.2`. The local smoke script transformed a forward beam vector, recovered its original coordinate, checked its projected X numerically and round-tripped a Folder through Roblox binary-model serialization. The positive case exited 0. Substituting the unrotated X expectation failed with the expected message and exit 1. Neither operation used Roblox services.

### Verify or reproduce

Run from the game checkout in PowerShell 7. Its enclosing Codex workspace is three directories above it in the audited layout. The existing installation needs only the verification commands. To reproduce elsewhere, use a new tool directory.

```powershell
$dir = Join-Path (Resolve-Path '../../..') 'work/toolchain/lune/0.11.2'
$asset = 'lune-0.11.2-windows-x86_64.zip'
$zipHash = '6d57c0becb358e5865abc60a5b8c442f4a48e3882439c6e7c39f24216b623790'
$exeHash = '78e4ad166e37f7997954403b0f84e521fa8bc2f20c3823e5f4c2ba67ce942a18'
if (!(Test-Path $dir)) {
    $ErrorActionPreference = 'Stop'
    New-Item -ItemType Directory -Path $dir | Out-Null
    $zip = Join-Path $dir $asset
    Invoke-WebRequest "https://github.com/lune-org/lune/releases/download/v0.11.2/$asset" -OutFile $zip
    if ((Get-FileHash $zip).Hash -ne $zipHash) { throw 'ZIP digest mismatch' }
    $archive = [IO.Compression.ZipFile]::OpenRead($zip)
    try {
        if ($archive.Entries.Count -ne 1 -or $archive.Entries[0].FullName -cne 'lune.exe') { throw 'Unexpected ZIP contents' }
        [IO.Compression.ZipFileExtensions]::ExtractToFile($archive.Entries[0], (Join-Path $dir 'lune.exe'), $false)
    } finally { $archive.Dispose() }
    Invoke-WebRequest 'https://raw.githubusercontent.com/lune-org/lune/v0.11.2/LICENSE.txt' -OutFile (Join-Path $dir 'LICENSE.txt')
}
$exe = Join-Path $dir 'lune.exe'
if ((Get-FileHash $exe).Hash -ne $exeHash) { throw 'Executable digest mismatch' }
& $exe --version
# The negative run must exit 1 with the beam projection assertion.
& $exe run ./tools/lune_datatypes_smoke.luau
& $exe run ./tools/lune_datatypes_smoke.luau negative
```

## Gitleaks 8.30.1 · deferred

GitHub identified owner `gitleaks`, 31,469 stars, MIT licensing, last repository push November 25, 2026, and latest release v8.30.1 dated March 21, 2026. Windows x64 is a published binary target. The tagged GoReleaser recipe builds the Go entry point and emits Windows ZIPs. Its Docker publishing workflow uses CI registry credentials. Neither workflow ran locally. Published ZIP SHA-256 is `d29144deff3a68aa93ced33dddf84b7fdc26070add4aa0f4513094c8332afc4e`. No Gitleaks binary was installed or tested. [Release](https://github.com/gitleaks/gitleaks/releases/tag/v8.30.1) · [Packaging](https://github.com/gitleaks/gitleaks/blob/v8.30.1/.goreleaser.yml) · [License](https://github.com/gitleaks/gitleaks/blob/v8.30.1/LICENSE)

The public repository advisory feed and direct OSV queries for the release returned no records. OSV found affected versions among 74 go.mod entries, including Brotli, klauspost/compress, rardecode, xz, x/crypto, x/sys and x/text. Known issues include excessive memory consumption for malformed compressed data. A manifest match does not establish reachability from the compiled Windows executable or default Git scan. Archive scanning would be particularly relevant to this project's contributed asset packs. Defer installing this version for that purpose. Reassess a patched release or separately review an explicit plaintext-only scan profile. Positive and negative fixture scans are required before recording an installation as operational. [Brotli finding](https://osv.dev/vulnerability/GO-2026-6888) · [RAR finding](https://osv.dev/vulnerability/GHSA-rwvp-r38j-9rgg) · [XZ finding](https://osv.dev/vulnerability/GHSA-jc7w-c686-c4v9) · [Tagged dependency manifest](https://github.com/gitleaks/gitleaks/blob/v8.30.1/go.mod)
