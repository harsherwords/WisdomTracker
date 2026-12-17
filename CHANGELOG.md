# Changelog

## 1.10

- Open `/wt dispells` and check **Highlight Dispel** beside a buff to give it a gold border in the library and on enemy nameplates.
- Use `/wt dispel on` to show the icons. Unchecked buffs keep their usual appearance.
- Each character saves its own selections by spell ID. Checking Renew in Scholomance also highlights that spell in Blackrock Depths and Stratholme.

## 1.9.2

- Open the Offensive Dispel Library with `/wt dispells`. This replaces the previous history command. The `/wt dispel on` and `/wt dispel off` controls still toggle nameplate icons.
- Include 29 observed entries across five dungeons. The library is not exhaustive. It works on a fresh install without combat logs or external tools.
- Keep the optional Windows launcher and Python importer in the repository. The addon ZIP contains only Lua files and the addon manifest.

## 1.9.1

- Fix color codes appearing in tab names and counts.

## 1.9

- Add dungeon and raid tabs, instance counts, and search by instance, spell, spell ID or mob.

## 1.8.1

- Limit personal imports to buffs you dispelled from hostile mobs.

## 1.8

- Add a searchable dispel window with spell tooltips and a combined mob list for each buff in an instance.

## 1.7

- Mark your own judgements with a gold border when playing a paladin. Other paladins' icons stay plain.
- Show both icons when the same judgement is active from you and another paladin. Each judgement toggle controls both sources.

## 1.6

- Track all four ranks of Judgement of Light by default. Use `/wt light off` or `/wt light on` to change the setting per character.
- Include your own casts of Wisdom, Crusader, and Light.

## 1.5

- Add optional tracking for dispellable enemy buffs above the right edge of the health bar. Use `/wt dispel on` to enable it or `/wt dispel off` to restore the default.
- Release aura displays when a nameplate disappears so the client can reuse the plate.

## 1.4.1

- Move left-side Judgement icons farther left when an enemy gains a raid marker, such as a skull. Return the icons to their usual position when the marker is cleared.

## 1.4

- Anchor judgement icons beside the health bar instead of above the nameplate.
- Add saved left/right positioning through `/wt position left` and `/wt position right`.

## 1.3

- Add Judgement of the Crusader and its catalogued ranks.
- Add independent Wisdom and Crusader toggles, saved per character.
- Add the `/wt` command alias.

## 1.2

- Replace direct aura scans with client-managed native AuraContainers.
- Exclude self-casts and handle nameplate removal and reuse.
- Add `/wisdomtracker` diagnostics.

## 1.1

- Original Wisdom-only aura-scanning implementation.
