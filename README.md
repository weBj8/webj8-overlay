# webj8-overlay
webj8 gentoo overlay

## Ely applications

| Package | Release source | Live source | Upstream binary |
| --- | --- | --- | --- |
| `x11-terms/elyterminal` | `0.2.6` | `9999` | `elyterminal-bin-0.2.6` |
| `app-office/ely-{doc,mail,mark,pdf,show,table,tree}` | `0.1.17` | `9999` | `ely-<app>-bin-0.1.17` |

Release packages are keyworded `~amd64`; live packages require an explicit
`**` keyword acceptance. Source and binary variants of the same app conflict.
The binary packages require glibc (Office >= 2.28, Terminal >= 2.35), not musl.

Source builds compile the native engines too: Doc/Table/Show depend on the
version-matched `app-office/ely-office-lok`, a private, patched, headless
LibreOfficeKit. It coexists with ordinary LibreOffice. PDF/Mark build the patched
MuPDF worker; PDF includes upstream's English and Simplified/Traditional Chinese
OCR data. Tree/Mark use system Git and Git LFS. Unreleased ElyAgent is not packaged.

Allow substantial build space for LibreOffice and Rust; avoid a small RAM-backed
`PORTAGE_TMPDIR`. A Vulkan-capable graphics driver is needed to run the GUIs.

To check a package without merging it into the running system:

```sh
ebuild path/to/package-version.ebuild manifest
ebuild path/to/package-version.ebuild clean install
pkgcheck scan category/package
```

For non-root staging, set `PORTAGE_INST_UID=$(id -u)` and
`PORTAGE_INST_GID=$(id -g)`. Live builds also need a writable `EGIT3_STORE_DIR`.
