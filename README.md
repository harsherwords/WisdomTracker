# WisdomTracker

WisdomTracker shows Judgement of Wisdom, Judgement of the Crusader, and Judgement of Light beside enemy health bars in **WoW: Forever**.

**Playing a paladin?** A **gold border** marks your own judgements. Plain icons show judgements from other paladins, including players outside your party. If the same judgement is active from both sources, you can see both icons. Other classes see one icon per judgement type.

Choose which enemy buffs get a gold border with [Highlight Dispel](#highlight-a-dispel).

[Download the latest release](https://github.com/harsherwords/WisdomTracker/releases/latest) | [Changelog](CHANGELOG.md)

## Installation

1. Download the `WisdomTracker-1.10.zip` asset from the release page and extract it into `_forever_/Interface/AddOns/`.
2. Check that the file path ends in `Interface/AddOns/WisdomTracker/WisdomTracker.toc`. If you downloaded the source code, copy just the inner `WisdomTracker` folder.
3. Enable Wisdom Tracker in the AddOns list and turn on enemy nameplates.
4. Run `/reload` after updating. If the addon is missing from the list after a first install, restart the game.

## Commands

Type `/wt` or `/wisdomtracker` to see your settings, the number of active nameplates, and any errors. Change settings outside combat. Each character keeps its own settings.

| Tracking | Enable | Disable | Default |
| --- | --- | --- | --- |
| Judgement of Wisdom | `/wt wisdom on` | `/wt wisdom off` | On |
| Judgement of the Crusader | `/wt crusader on` | `/wt crusader off` | On |
| Judgement of Light | `/wt light on` | `/wt light off` | On |
| Dispellable enemy buffs | `/wt dispel on` | `/wt dispel off` | Off |

Each judgement toggle applies to both your casts and other paladins' casts. Use `/wt position right` to move judgement icons to the right of the health bar or `/wt position left` to restore the default. Left-side icons move aside for raid markers. If a setting fails to apply immediately, run `/reload` to load the saved value.

Dispellable buffs appear above the right edge of the health bar, up to four per row. They stay there when you move the judgement icons. A buff may appear even if nobody in your group can dispel it.

## Offensive Dispel Library

Type `/wt dispells` to open **All instances**. The library includes 29 observed entries across five dungeons. Search by instance, mob, spell name, or spell ID. Hover over a row to see the spell tooltip and the full list of mobs.

![The default All instances view with 29 entries, a search box, and an unchecked Highlight Dispel column](docs/images/offensive-dispel-library.png)

The library is not exhaustive. A zero means no observations match that instance or search. You can browse the library even when nameplate tracking is off.

### Highlight a dispel

1. Outside combat, type `/wt dispel on` to show dispellable buffs on enemy nameplates.
2. Open `/wt dispells` and choose **Dungeons** or **Raids**, then select an instance.
3. Check **Highlight Dispel** beside a buff. Its icon gets a gold border in the library and on enemy nameplates. Uncheck it to remove the border.

![Scholomance selected with Highlight Dispel checked for Renew, a gold border around its icon, and the tooltip for spell ID 8362](docs/images/scholomance-highlight.png)

Here, **Renew** is checked for Dark Shade in Scholomance. The same spell ID (`8362`) also appears in Blackrock Depths and Stratholme, so one check highlights it in all three. Each character saves its own selections. Turning off nameplate icons with `/wt dispel off` preserves those selections.

### Optional personal imports

The release ZIP contains only addon files. For additional observations, the [repository tools](tools/) include a Windows launcher and a Python 3.9+ importer. They read local combat logs from `_forever_/Logs` and keep successful offensive dispels by your character against hostile mobs. Friendly cleanses, other players' casts, and pet casts are excluded.

1. With combat logging enabled in WoW, record a run.
2. From a Git checkout, run `tools/Update History.cmd` for the default Windows installation. For a custom install, run `python tools/UpdateHistory.py "D:/Games/World of Warcraft/_forever_/Interface/AddOns/WisdomTracker"` with your own path.
3. Run `/reload` and open `/wt dispells`. Repeat imports add new observations without duplicating existing entries.

The importer writes character identifiers and an import time to the installed `DispelData.lua`. Keep that file private. The addon saves imported observations per character and combines them with the built-in library when you open it.

## Examples

Judgement of the Crusader beside an enemy health bar

![Judgement of the Crusader icon beside Ironaya's nameplate](docs/images/crusader.png)

Judgement of Wisdom on multiple enemies

![Judgement of Wisdom icons beside two affected enemy nameplates](docs/images/multi-wisdom.png)

## Tracked spell IDs

The client handles filtering and icon visibility through native AuraContainers. WisdomTracker does not scan protected aura data.

| Spell family | IDs |
| --- | --- |
| Judgement of Wisdom | 20186, 20354, 20355 |
| Judgement of the Crusader | 21183, 20188, 20300, 20301, 20302, 20303, 20304, 20305 |
| Judgement of Light | 20185, 20344, 20345, 20346 |

## Repository layout

```text
WisdomTracker/
  WisdomTracker.lua
  WisdomTracker.toc
  DispelLibrary.lua
  DispelData.lua
  History.lua
tools/
  Update History.cmd
  UpdateHistory.py
docs/images/
README.md
CHANGELOG.md
.gitignore
.gitattributes
.editorconfig
```

The installed game copy and this repository are separate folders. Copy changed addon files into the installation to test them. Preserve the installed `DispelData.lua` if you have local imports.

Build the download from a clean release commit with `git archive --format=zip --output=WisdomTracker-1.10.zip HEAD WisdomTracker`. Only the inner addon folder belongs in the ZIP.

## Manual verification

- As a paladin, apply each judgement and check for a gold border. Have another paladin apply a judgement and check for a plain icon. Refresh each debuff and let it expire.
- As another class, check that each active judgement type appears only once.
- Toggle each judgement independently. Check that the other two remain visible and that disabling a judgement hides both sources.
- Turn on dispel tracking and check an enemy with a dispellable buff. Switch judgement positions and confirm the buff stays above the right edge.
- Add and remove a raid marker with icons on the left. Check the spacing again when the nameplate disappears and returns.
- Open `/wt dispells`, search for Frost Armor, select a dungeon, and hover a result to check its mob list.
- Check Renew in Scholomance and confirm that the same spell is checked in Stratholme. Verify that only selected buffs have a gold border on enemy nameplates.
- Reload and confirm the settings persist. Check `/wt` for errors.

## Credits

The native AuraContainer approach and judgement rank catalog were informed by ClassicNameplatesPlus 1.0.14 by Wurmschwanz. Source attribution is retained in the addon.
