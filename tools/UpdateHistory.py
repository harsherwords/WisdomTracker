"""Import buffs the player dispelled from hostile mobs in WoW: Forever. Python 3.9+."""
import argparse
import csv
import json
import os
import re
from datetime import datetime
from pathlib import Path

DEFAULT_ADDON = (Path(os.environ.get("ProgramFiles(x86)", r"C:\Program Files (x86)"))
                 / "World of Warcraft" / "_forever_" / "Interface" / "AddOns" / "WisdomTracker")
EVENTS = {b"ZONE_CHANGE", b"COMBAT_LOG_VERSION", b"SPELL_DISPEL"}
AFFILIATION_MINE = 0x01
AFFILIATION_GROUP = 0x07  # Self, party, or raid
REACTION_HOSTILE = 0x40


def dispels(lines):
    zone, map_id = "Unknown zone", 0
    for line in lines:
        _, _, payload = line.partition(b"  ")
        if payload.partition(b",")[0] not in EVENTS:
            continue
        try:
            row = next(csv.reader([payload.decode("utf-8").rstrip()], strict=True))
            event = row[0]
            if event in ("ZONE_CHANGE", "COMBAT_LOG_VERSION"):
                zone, map_id = "Unknown zone", 0
                if event == "ZONE_CHANGE" and row[2]:
                    zone, map_id = row[2], int(row[1])
                continue

            # COMBATLOG_OBJECT_AFFILIATION_MINE also includes pets. Require a player.
            if not row[1].startswith("Player-") or not (int(row[3], 16) & AFFILIATION_MINE):
                continue
            # The enemy nameplate filter shows helpful auras on the dispel target.
            # A debuff on a friendly target does not qualify even if a mob cast it.
            if row[15] != "BUFF" or not row[5].startswith(("Creature-", "Vehicle-")):
                continue
            flags = int(row[7], 16)
            if not (flags & REACTION_HOSTILE) or flags & AFFILIATION_GROUP:
                continue
            mob, spell_id, spell = row[6], int(row[12]), row[13]
            if mob and mob != "nil" and spell_id > 0 and spell:
                yield row[1], zone, mob, spell_id, spell, "BUFF", map_id
        except (ValueError, IndexError, csv.Error):
            # The game can be partway through writing the last line.
            continue


def lua_value(value):
    if isinstance(value, int):
        return str(value)
    # The input is log text, never executable Lua. Quote strings and remove
    # control characters and WoW formatting escapes from display names.
    return json.dumps(re.sub(r"[\x00-\x1f|]", "", value), ensure_ascii=False)


def update(addon):
    logs_dir = addon.parents[2] / "Logs"
    output = addon / "DispelData.lua"
    logs = sorted(logs_dir.glob("WoWCombatLog*.txt"), key=lambda p: p.stat().st_mtime)
    if not logs:
        print("No combat logs found. Use /combatlog in game to start recording.")
        return
    entries = {}
    count = 0
    for path in logs:
        with path.open("rb") as lines:
            for record in dispels(lines):
                guid, zone, mob, spell_id, spell, kind, map_id = record
                entries[guid, zone, mob, spell, kind] = record
                count += 1
    temp = output.with_suffix(".lua.tmp")
    with temp.open("w", encoding="utf-8", newline="\n") as out:
        out.write("-- Generated locally by UpdateHistory.py. Do not distribute.\n")
        out.write("local _, addon = ...\n")
        out.write('addon.importTime = "' + datetime.now().strftime("%Y-%m-%d %H:%M") + '"\n')
        out.write("addon.dispelImport = {\n")
        for values in sorted(entries.values()):
            out.write("    {" + ", ".join(map(lua_value, values)) + "},\n")
        out.write("}\n")
    temp.replace(output)
    print(f"Read {len(logs)} logs and found {count} personal offensive dispels on hostile mobs.")
    print("Use /reload in WoW, then /wt dispells.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("addon", nargs="?", type=Path, default=DEFAULT_ADDON,
                        help="Installed WisdomTracker folder under Interface/AddOns")
    addon = parser.parse_args().addon.resolve()
    if (not (addon / "WisdomTracker.toc").is_file() or addon.parent.name.lower() != "addons"
            or addon.parent.parent.name.lower() != "interface"):
        parser.error(f"Expected the installed Interface/AddOns/WisdomTracker folder, got {addon}")
    update(addon)
