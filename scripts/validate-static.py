#!/usr/bin/env python3
"""Dependency-free static checks for the Morph Shell source tree.

This is not a replacement for qmllint or a Quickshell runtime test.
"""
from __future__ import annotations

import re
import shutil
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
errors: list[str] = []
warnings: list[str] = []

def strip_comments_and_strings(source: str) -> str:
    pattern = re.compile(
        r"""//[^\n]*|/\*[\s\S]*?\*/|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'"""
    )

    return pattern.sub(
        lambda match: "".join(
            "\n" if char == "\n" else " "
            for char in match.group()
        ),
        source,
    )

qml_files = sorted(ROOT.rglob('*.qml'))
js_files = sorted(ROOT.rglob('*.js'))
svg_files = sorted((ROOT / 'assets').rglob('*.svg'))

# 1. Validate relative QML imports.
for path in qml_files:
    text = path.read_text(encoding='utf-8', errors='replace')
    for match in re.finditer(r'^\s*import\s+["\']([^"\']+)["\'](?:\s+as\s+\w+)?', text, re.M):
        target = (path.parent / match.group(1)).resolve()
        if not target.exists():
            errors.append(f'{path.relative_to(ROOT)}: missing relative import {match.group(1)}')

# 2. Validate SVG XML.
for path in svg_files:
    try:
        ET.parse(path)
    except ET.ParseError as exc:
        errors.append(f'{path.relative_to(ROOT)}: invalid SVG XML: {exc}')

# 3. Check duplicate QML ids within each component.
for path in qml_files:
    text = path.read_text(encoding='utf-8', errors='replace')
    ids = re.findall(r'\bid\s*:\s*([A-Za-z_]\w*)', text)
    seen: set[str] = set()
    duplicates: set[str] = set()
    for item in ids:
        if item in seen:
            duplicates.add(item)
        seen.add(item)
    if duplicates:
        errors.append(f'{path.relative_to(ROOT)}: duplicate ids: {", ".join(sorted(duplicates))}')

# 4. Check duplicate IslandSettings property/function declarations.
settings_path = ROOT / 'IslandSettings.qml'
settings_text = settings_path.read_text(encoding='utf-8', errors='replace')
setting_names = re.findall(
    r'^\s*(?:readonly\s+)?property\s+\w+\s+([A-Za-z_]\w*)\s*:',
    settings_text,
    re.M,
)
function_names = re.findall(r'^\s*function\s+([A-Za-z_]\w*)\s*\(', settings_text, re.M)
for label, names in [('property', setting_names), ('function', function_names)]:
    seen: set[str] = set()
    duplicates: set[str] = set()
    for item in names:
        if item in seen:
            duplicates.add(item)
        seen.add(item)
    if duplicates:
        errors.append(f'IslandSettings.qml: duplicate {label}s: {", ".join(sorted(duplicates))}')

# 5. Verify settings member references against declarations.
known_settings = set(setting_names) | set(function_names)

for path in qml_files:
    raw_text = path.read_text(
        encoding="utf-8",
        errors="replace"
    )

    code = strip_comments_and_strings(raw_text)

    for match in re.finditer(
        r'\b(?:root\.|controller\.)?settings\.([A-Za-z_]\w*)',
        code
    ):
        member = match.group(1)

        if member not in known_settings:
            errors.append(
                f'{path.relative_to(ROOT)}: '
                f'unknown settings member {member}'
            )

# 6. Verify explicitly referenced static SVG paths.
for path in qml_files:
    text = path.read_text(encoding='utf-8', errors='replace')
    for match in re.finditer(r'Qt\.resolvedUrl\(\s*["\']([^"\']+\.svg)["\']\s*\)', text):
        target = (path.parent / match.group(1)).resolve()
        if not target.exists():
            errors.append(f'{path.relative_to(ROOT)}: missing SVG {match.group(1)}')

# 7. Ensure each dark icon has a light-appearance counterpart.
icon_root = ROOT / 'assets' / 'icons'
light_root = icon_root / 'light'

if light_root.exists():

    dark_icons = {
        p.relative_to(icon_root).as_posix()
        for p in icon_root.rglob('*.svg')
        if 'light' not in p.relative_to(icon_root).parts
    }

    light_icons = {
        p.relative_to(light_root).as_posix()
        for p in light_root.rglob('*.svg')
    }

    for missing in sorted(dark_icons - light_icons):

        # Settings SVGs are monochrome and tinted by AdaptiveIcon.
        if missing.startswith("settings/"):
            continue

        errors.append(
            f'assets/icons/{missing}: missing light variant'
        )

    for extra in sorted(light_icons - dark_icons):
        warnings.append(
            f'assets/icons/light/{extra}: no matching dark asset'
        )

# 8. Check popup viewport geometry: width-derived insets must never size height.
layer_path = ROOT / 'components' / 'island' / 'IslandPopupLayer.qml'
layer_text = layer_path.read_text(encoding='utf-8', errors='replace')
for popup in ('dashboard', 'spotlight', 'calendar', 'weather', 'power', 'input'):
    marker = f'id: {popup}Viewport'
    start = layer_text.find(marker)
    if start < 0:
        errors.append(f'IslandPopupLayer.qml: missing {popup}Viewport')
        continue
    next_item = layer_text.find('\n    // =================================', start)
    block = layer_text[start: next_item if next_item >= 0 else len(layer_text)]
    height_match = re.search(r'height\s*:\s*Math\.max\((.*?)\n\s*\)', block, re.S)
    if not height_match:
        errors.append(f'IslandPopupLayer.qml: cannot inspect {popup}Viewport height binding')
        continue
    height_binding = height_match.group(1)
    if f'{popup}PopupSideInset' not in height_binding:
        errors.append(f'IslandPopupLayer.qml: {popup}Viewport height must use vertical SideInset')
    if f'{popup}PopupHorizontalInset' in height_binding:
        errors.append(f'IslandPopupLayer.qml: {popup}Viewport height incorrectly uses HorizontalInset')

# 9. Keep process execution out of visual QML components.
for path in qml_files:
    if 'components' not in path.parts or 'services' in path.parts:
        continue
    text = path.read_text(encoding='utf-8', errors='replace')
    if re.search(r'\bProcess\s*\{|\.startDetached\s*\(|Quickshell\.execDetached\s*\(|\.execute\s*\(\s*\)', text):
        errors.append(f'{path.relative_to(ROOT)}: OS/process execution belongs in a service, not a visual component')

# 10. Validate dynamic icon helper calls against built-in dark/light assets.
icon_helper_roots = {
    'generalIconSource': ROOT / 'assets' / 'icons',
    'inputIconSource': ROOT / 'assets' / 'icons' / 'input',
    'controlCentreAssetIconSource': ROOT / 'assets' / 'icons' / 'control-centre',
}
for path in qml_files:
    text = path.read_text(encoding='utf-8', errors='replace')
    for helper, icon_root in icon_helper_roots.items():
        for match in re.finditer(rf'\b{helper}\(\s*[\"\']([^\"\']+)[\"\']\s*\)', text):
            icon_name = match.group(1)
            dark_asset = icon_root / f'{icon_name}.svg'
            relative_asset = dark_asset.relative_to(ROOT / 'assets' / 'icons')
            light_asset = ROOT / 'assets' / 'icons' / 'light' / relative_asset
            if not dark_asset.is_file():
                errors.append(f'{path.relative_to(ROOT)}: {helper}(\"{icon_name}\") has no dark SVG asset')
            if not light_asset.is_file():
                errors.append(f'{path.relative_to(ROOT)}: {helper}(\"{icon_name}\") has no light SVG asset')

# 11. Keep command output bounded while streaming.
command_service_path = ROOT / 'components' / 'services' / 'CommandManager.qml'
command_service_text = command_service_path.read_text(encoding='utf-8', errors='replace')
if 'SplitParser' not in command_service_text:
    errors.append('CommandManager.qml: command output should be consumed with SplitParser')
if 'maximumOutputLength' not in command_service_text or 'appendOutput' not in command_service_text:
    errors.append('CommandManager.qml: bounded output retention is missing')
if 'StdioCollector' in command_service_text:
    errors.append('CommandManager.qml: StdioCollector buffers the full command output; use SplitParser')

# 12. Ensure global command/application services are composed once.
shell_text = (ROOT / 'shell.qml').read_text(encoding='utf-8', errors='replace')
for component in ('CommandManager', 'ApplicationManager', 'SystemActionsManager'):
    count = len(re.findall(rf'\b{component}\s*\{{', shell_text))
    if count != 1:
        errors.append(f'shell.qml: expected exactly one {component}, found {count}')

# 13. Parse project JavaScript files with Node after removing QML library directives.
node = shutil.which('node')
if node:
    for path in js_files:
        text = path.read_text(encoding='utf-8', errors='replace')
        text = re.sub(r'^\s*\.(?:pragma|import)\b.*$', '', text, flags=re.M)
        with tempfile.NamedTemporaryFile('w', suffix='.js', encoding='utf-8', delete=False) as temp:
            temp.write(text)
            temp_path = Path(temp.name)
        try:
            result = subprocess.run([node, '--check', str(temp_path)], capture_output=True, text=True)
            if result.returncode != 0:
                errors.append(f'{path.relative_to(ROOT)}: JavaScript syntax error: {result.stderr.strip()}')
        finally:
            temp_path.unlink(missing_ok=True)
else:
    warnings.append('Node.js not found; JavaScript syntax checks skipped.')

print(f'Project: {ROOT}')
print(f'QML files: {len(qml_files)}')
print(f'JavaScript files: {len(js_files)}')
print(f'SVG assets: {len(svg_files)}')
print(f'IslandSettings properties: {len(setting_names)}')

if warnings:
    for warning in warnings:
        print(f'WARN: {warning}')

if errors:
    for error in errors:
        print(f'ERROR: {error}')
    print(f'Static validation failed: {len(errors)} issue(s).')
    sys.exit(1)

print('Static validation passed.')
print('Note: this does not parse or execute QML; run qmllint/qs on the target system.')
