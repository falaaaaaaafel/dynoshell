# Operating-system logos

Each `<id>.svg` in this directory is selectable in **Settings → General**
and listed in `components/data/OsLogoCatalog.js`.

## Provenance

| Files | Source |
|---|---|
| `cachyos.svg`, `ubuntu.svg` | Artwork supplied with the original project (CachyOS and Canonical branding). |
| `apple.svg`, `windows.svg` | Drawn for this project (simple vector tiles in the same style); they are project works under the project licence. They depict the Apple and Microsoft marks only to identify the operating system. |
| All other files | Copied unchanged from `src/apps/scalable/distributor-logo-<id>.svg` of the [MacTahoe icon theme](https://github.com/vinceliuice/MacTahoe-icon-theme) by vinceliuice. The theme itself is no longer vendored in this repository. |

The MacTahoe files are theme artwork, not official master logos. The upstream
repository's `COPYING` file is the GNU General Public License v3 (checked
2026-12-18). Keep that in mind before redistributing these files separately from
this project.

## Trademarks

Every logo is the property of its respective owner and is used here only to
identify the operating system the user runs. Their inclusion does not imply
endorsement.

## System icon theme (separate concern)

`shell.qml` declares `//@ pragma IconTheme MacTahoe-blue`. That line asks the
shell to resolve *application and tray icons* from an icon theme named
`MacTahoe-blue` **installed on the system**. It has nothing to do with the files
in this directory, and the shell still starts (with the default icon theme) if
that theme is not installed.
