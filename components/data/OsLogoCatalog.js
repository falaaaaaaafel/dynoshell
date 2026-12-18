.pragma library

// Operating-system logos selectable in Settings > General.
//
// Every logo lives in assets/os-logos/<id>.svg and is self-contained
// (no external references), so the catalog never depends on a system
// icon theme. See assets/os-logos/NOTICE.md for provenance and trademarks.
//
// To add a logo: drop <id>.svg into assets/os-logos/ and add one row here.
// scripts/validate-static.py fails if a row has no matching file.

var DEFAULT_ID = "cachyos"

// [id, display label]
var rows = [
    ["cachyos", "CachyOS"],
    ["ubuntu", "Ubuntu"],
    ["alpine", "Alpine Linux"],
    ["android", "Android"],
    ["apple", "Apple macOS"],
    ["antergos", "Antergos"],
    ["arch", "Arch Linux"],
    ["artix", "Artix Linux"],
    ["chakra", "Chakra"],
    ["debian", "Debian"],
    ["deepin", "Deepin"],
    ["devuan", "Devuan"],
    ["elementary", "elementary OS"],
    ["endeavouros", "EndeavourOS"],
    ["fedora", "Fedora"],
    ["freebsd", "FreeBSD"],
    ["gentoo", "Gentoo"],
    ["kali-linux", "Kali Linux"],
    ["kaos", "KaOS"],
    ["korora", "Korora"],
    ["kubuntu", "Kubuntu"],
    ["linux-lite", "Linux Lite"],
    ["linux-mint", "Linux Mint"],
    ["lubuntu", "Lubuntu"],
    ["mageia", "Mageia"],
    ["manjaro", "Manjaro"],
    ["mx", "MX Linux"],
    ["neon", "KDE neon"],
    ["nixos", "NixOS"],
    ["opensuse", "openSUSE"],
    ["parrot", "Parrot OS"],
    ["pop-os", "Pop!_OS"],
    ["puppy-linux", "Puppy Linux"],
    ["qubes", "Qubes OS"],
    ["raspbian", "Raspbian"],
    ["rhel", "Red Hat Enterprise Linux"],
    ["solus", "Solus"],
    ["steamos", "SteamOS"],
    ["ubuntu-budgie", "Ubuntu Budgie"],
    ["ubuntu-mate", "Ubuntu MATE"],
    ["ubuntu-studio", "Ubuntu Studio"],
    ["vanilla-os", "Vanilla OS"],
    ["void", "Void Linux"],
    ["windows", "Microsoft Windows"],
    ["zorin", "Zorin OS"]
]

var entries = rows.map(function (row) {
    return {
        id: row[0],
        label: row[1],
        source: "assets/os-logos/" + row[0] + ".svg"
    }
})

function getById(id) {
    for (var i = 0; i < entries.length; ++i) {
        if (entries[i].id === id)
            return entries[i]
    }

    return null
}

// Path (relative to the project root) of the logo for `id`,
// falling back to the default logo for unknown ids.
function sourceFor(id) {
    var entry = getById(String(id)) || getById(DEFAULT_ID)

    return entry.source
}
