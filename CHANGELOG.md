# Changelog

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
