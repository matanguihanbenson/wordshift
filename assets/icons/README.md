# WordShift — icon pack (redone 5 Dec 2026)

Twenty icons in the flat vector casual-game style of the reference sheet
(`wordshift-style-reference-level-map.png` and the casual-game-icons sheet):
flat solid colours, no gradients, no gloss, no shadows, thick black outlines,
thin white sticker border. **Transparent PNG, 1600×1600, no background** — the
generator cannot output transparency, so the backgrounds were stripped by hand
after generation. The glossy v1 tiles are superseded and are not in this pack.

## Files

| File | Icon | Used for |
|---|---|---|
| `daily-reward-gift.png` | Red gift box, gold ribbon | Daily Reward button |
| `spin-wheel.png` | Colourful prize wheel | Spin Wheel button |
| `daily-quest-calendar.png` | Calendar page, green check | Daily Quest button |
| `shop-storefront.png` | Storefront, striped awning | Shop tab |
| `home-house.png` | Little house | Home tab |
| `leaderboard-podium.png` | Gold trophy on a podium | Leaderboard tab |
| `settings-gear.png` | Blue gear | Settings button (top bar) |
| `gold-coin.png` | Gold coin with a star | Score pill (top bar) |
| `lock-padlock.png` | Blue padlock | Locked level node |
| `profile-user.png` | Friendly player character | Profile tab |
| `star.png` | Gold star | Rewards, favourites |
| `heart.png` | Red heart | Lives |
| `medal-ribbon.png` | Gold medal on a red ribbon | Achievements |
| `crown.png` | Gold crown | Winner, first place |
| `check-circle.png` | Green circle, white check | Correct move |
| `cross-x.png` | Red circle, white X | Wrong move |
| `lightbulb-hint.png` | Yellow lightbulb | Hint button |
| `undo-arrow.png` | Blue curved arrow | Undo button |
| `play-button.png` | Green circle, white play triangle | Play / start |
| `flame-streak.png` | Orange flame | Streak |

## Where they go

The icons live in the repo as `assets/icons/`. Each icon file is listed one by
one under `assets:` in `pubspec.yaml`, not the whole folder, so only the icons
are bundled — this README and any other file in the folder are never shipped
(D-077). The old contact sheet was removed for the same reason.

## How the agent must use them

- The icons are transparent cut-outs. Use them as-is with
  `Image.asset('assets/icons/<name>.png')`, scaled proportionally, placed
  directly on any background — the screen gradient, a card, a button. Never
  put a tile, a circle, or any background behind them, never clip them, never
  recolour or redraw them.
- `settings-gear.png` and `gold-coin.png` are for the top bar defined in the
  visual style spec (§4.1). `leaderboard-podium.png`, `home-house.png`, and
  `profile-user.png` are the bottom-navigation tabs (order per D-037:
  Leaderboard — Home — Profile) for the progression shell, which does not
  exist yet in the MVP. `check-circle.png`, `cross-x.png`,
  `lightbulb-hint.png`, `undo-arrow.png`, `play-button.png`, `star.png`,
  `heart.png`, `medal-ribbon.png`, `crown.png`, and `flame-streak.png` are
  gameplay and reward icons for the game and profile screens. The other five
  (`daily-reward-gift.png`, `spin-wheel.png`, `daily-quest-calendar.png`,
  `shop-storefront.png`, `lock-padlock.png`) are for screens that do not exist
  yet in the MVP (level map, Daily Reward, Spin Wheel, Daily Quest, Shop) —
  the files being here does **not** mean those features are built. Do not wire
  any of them into a screen until the spec for that screen lands.

## Style sources

- Visual style spec: `wordshift-visual-style-spec.md` (§3 tokens, §4 components)
- Original reference: `wordshift-style-reference-level-map.png`
- Sample screens: `wordshift-ui-samples/` (with its own README)
