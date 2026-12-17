# Content inventory - industrialforegoingsouls

Everything the package registers, by family. The code is `src/lib.rs` (glue) and
`src/runtime.rs` (pure rules); the content is carried under `assets/` and `data/`
(60 files, regenerated from the jar by `tools/assemble_content.py --check`).

## Blocks (`data/industrialforegoingsouls/horizon/block/`)

| Block | Role |
|---|---|
| `industrialforegoingsouls:soul_laser_base` | the soul source: a block entity with a 20-tick bar, a 1,350 tank, one catalyst slot and two augment slots, and a menu type of its own |
| `industrialforegoingsouls:soul_network_pipe` | the network: 4 souls a pipe, six joined sides, waterloggable, a client particle along each axis joined at both ends |
| `industrialforegoingsouls:soul_surge` | the sink: spends a soul on 300 accelerated ticks of the block it faces, `enabled` and five connection booleans written by its tick |

## Menu (`data/industrialforegoingsouls/horizon/menu/`)

- `soul_laser_base`: 3 slots (the catalyst at 300, Titanium's two augment slots at 301/302)
  and 3 data slots (`[souls, progress, bar]`).

## Creative tab (`data/industrialforegoingsouls/horizon/creative_tab/`)

- `souls`: this mod's three block items.

## Recipes (`data/industrialforegoingsouls/recipe/`, 4)

- the three shaped recipes (`soul_laser_base`, `soul_network_pipe`, `soul_surge`) over
  `#c:plastics`, `#c:gears/diamond`, `#industrialforegoing:machine_frame/advanced` and
  `#c:stones`.
- `laser_drill_ore/echo_shard`: the parent's recipe type, resolved only in `minecraft:deep_dark`
  at depth 0.

## Loot tables (`data/industrialforegoingsouls/loot_table/blocks/`, 3)

One per block, each dropping itself.

## Tags

- `industrialforegoingsouls:cant_accelerate` and `c:tick_acceleration_disallowed`: the surge.
- `industrialforegoingsouls:soul_connects`: the pipe's shape joins this tag (pipe, surge, laser
  base).
- `minecraft:mineable/pickaxe`: the three blocks.
- `c:stones`: declared by this port (26.3 ships no `c:` item tags), the 12 vanilla natural
  stones the recipes match.
- `industrialforegoingsouls:deep_dark` (biome): `minecraft:deep_dark`, for the ore recipe.

## Advancements (`data/industrialforegoingsouls/advancement/`, 4)

The jar's recipe advancements and the `laser_drill_ore/echo_shard` one, `neoforge:conditions`
dropped.

## Assets (`assets/industrialforegoingsouls/`)

- `blockstates/`: the three blocks (the pipe's multipart joins, the surge's `enabled` x
  `facing` multipart with the connection arms).
- `models/block`, `models/item`: the jar's models (`soul_pipe`, its side and side-to-pipe
  arms, the surge's off and top-connection models).
- `textures/block`: the jar's 16 textures (the two animated ones with their `.mcmeta`).
- `items/`: the three item definitions.
- `lang/en_us.json`: the screen's four labels and the mod's names.

## Config

`config/industrialforegoingsouls/config.json`: the jar's twelve Titanium settings
(`soul_storage_amount` 1350, `max_progress` 20, `kill_warden` false,
`damage_per_operation` 4, `souls_per_operation` 2, `soul_time` 300,
`acceleration_tick` 4, `entities_acceleration_tick` 4, `block_acceleration_tick` 4,
`random_tick_acceleration_chance` 0.03, `soul_amount_per_pipe` 4,
`soul_pipes_particles` 0.1), the jar's ranges clamped.
