.pragma library

// Official assets with identifiable sources.
var officialEntries = [
    {
        id: "cachyos",
        label: "CachyOS",
        family: "Linux",
        source: "assets/os-logos/cachyos.svg",
        sourceKind: "CachyOS official artwork"
    },
    {
        id: "ubuntu",
        label: "Ubuntu",
        family: "Linux",
        source: "assets/os-logos/ubuntu.svg",
        sourceKind: "Canonical brand asset"
    }
]

// Existing artwork from the MacTahoe Icon Theme.
// These are theme artwork, not claims of official master logos.
var themeEntries = [
    ["alpine", "Alpine Linux", "Linux", ""],
    ["android", "Android", "Mobile", ""],
    ["antergos", "Antergos", "Linux", "Legacy"],
    ["arch", "Arch Linux", "Linux", ""],
    ["artix", "Artix Linux", "Linux", ""],
    ["chakra", "Chakra", "Linux", "Legacy"],
    ["debian", "Debian", "Linux", ""],
    ["deepin", "Deepin", "Linux", ""],
    ["devuan", "Devuan", "Linux", ""],
    ["elementary", "elementary OS", "Linux", ""],
    ["endeavouros", "EndeavourOS", "Linux", ""],
    ["fedora", "Fedora", "Linux", ""],
    ["freebsd", "FreeBSD", "BSD", ""],
    ["gentoo", "Gentoo", "Linux", ""],
    ["kali-linux", "Kali Linux", "Linux", ""],
    ["kaos", "KaOS", "Linux", ""],
    ["korora", "Korora", "Linux", "Legacy"],
    ["kubuntu", "Kubuntu", "Ubuntu flavour", ""],
    ["linux-lite", "Linux Lite", "Linux", ""],
    ["linux-mint", "Linux Mint", "Linux", ""],
    ["lubuntu", "Lubuntu", "Ubuntu flavour", ""],
    ["mageia", "Mageia", "Linux", ""],
    ["manjaro", "Manjaro", "Linux", ""],
    ["mx", "MX Linux", "Linux", ""],
    ["neon", "KDE neon", "Linux", ""],
    ["nixos", "NixOS", "Linux", ""],
    ["opensuse", "openSUSE", "Linux", ""],
    ["parrot", "Parrot OS", "Linux", ""],
    ["pop-os", "Pop!_OS", "Linux", ""],
    ["puppy-linux", "Puppy Linux", "Linux", ""],
    ["qubes", "Qubes OS", "Linux", ""],
    ["raspbian", "Raspbian", "Linux", "Legacy branding"],
    ["rhel", "Red Hat Enterprise Linux", "Linux", ""],
    ["solus", "Solus", "Linux", ""],
    ["steamos", "SteamOS", "Linux", ""],
    ["ubuntu-budgie", "Ubuntu Budgie", "Ubuntu flavour", ""],
    ["ubuntu-mate", "Ubuntu MATE", "Ubuntu flavour", ""],
    ["ubuntu-studio", "Ubuntu Studio", "Ubuntu flavour", ""],
    ["vanilla-os", "Vanilla OS", "Linux", ""],
    ["void", "Void Linux", "Linux", ""],
    ["zorin", "Zorin OS", "Linux", ""]
]

var entries = officialEntries.slice()

for (var i = 0; i < themeEntries.length; ++i) {
    var item = themeEntries[i]

    entries.push({
        id: item[0],
        label: item[1],
        family: item[2],
        status: item[3],
        source:
            "MacTahoe-icon-theme/src/apps/scalable/"
            + "distributor-logo-"
            + item[0]
            + ".svg",
        sourceKind: "MacTahoe icon theme"
    })
}

function getById(id) {
    for (var i = 0; i < entries.length; ++i) {
        if (entries[i].id === id)
            return entries[i]
    }

    return null
}