# Wuber Reboot 0.1.0 prototype

Independent continuation by AluminumPowder. Modified 2026-12-31. GPL-3.0-only, without warranty. See LICENSE. The included NOTICE describes the original distribution. Its references to bundled libraries, media, fonts, optional components and tools refer to upstream.

This branch adapts [Wuber 4.2.0](https://github.com/WuberAddon/wuber/tree/f4aa6ca0ac08060a9aef9475abd73c8d6741bc67), copyright (c) 2026 Anita Lift, under GPL-3.0-only. The release uses new textures and a plain text title. The original logos, sounds, textures, companion programs, external services and deployment workflows are excluded.

| File | Original files under Wuber/ | Changes |
|---|---|---|
| Common.lua | Core/Base.lua 828–856, Core/Runtime.lua 214–298, 439–455, 463–481, 489–503, 524–544, 555–569, Net/Base.lua 419–471 and 518–525, Drive/Core.lua 949–953 | Adapted utilities, name handling, money, shards and framing. Reduced packet types and length. Removed shared caches tied to old modules. |
| Places.lua | Core/Places.lua 55–1682 and 2004–2061 | Standalone place catalog, nicknames, search, faction checks, location and map math. Removed module dependencies and service filtering. Optional taxi and localization data are absent. |
| MapMath.lua | UI/Map/Base.lua 176–207, 227–230 and 289–345 | Kept guarded Blizzard map helpers and coordinate conversion. Dropped ranking and styling. |
| Summons.lua, Map.lua, Window.lua, Start.lua | New implementation | Explicit private messaging, isolated offline demo, pin selection and UI. |
| Art/*.tga | New work | Original textures built by tests/art.py, GPL-3.0-only. |

[Corresponding source and tests](https://github.com/AluminumPowder/wuber-reboot/tree/prototype/native-summons). World of Warcraft and related names are Blizzard trademarks. This is an unofficial fan project with no Blizzard or upstream endorsement.
