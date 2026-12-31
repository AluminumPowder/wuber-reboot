# Wuber Reboot 1.0.1

Independent continuation by AluminumPowder. Modified 2026-12-31. GPL-3.0-only, without warranty. See LICENSE. The included NOTICE describes the original distribution. Its references to bundled libraries, media, fonts, optional components and tools refer to upstream.

This branch adapts [Wuber 4.2.0](https://github.com/WuberAddon/wuber/tree/f4aa6ca0ac08060a9aef9475abd73c8d6741bc67), copyright (c) 2026 Anita Lift, under GPL-3.0-only. The release uses new textures and a plain text title. The original logos, sounds, textures, companion programs, external services and deployment workflows are excluded.

| File | Original files under Wuber/ | Changes |
|---|---|---|
| Common.lua | Core/Base.lua 828-856, Core/Runtime.lua 214-298, 439-455, 463-481, 489-503, 524-544, 555-569, Net/Base.lua 419-471 and 518-525, Drive/Core.lua 903-917 and 949-966 | Adapted utilities, name handling, money, shards, spellbook, group availability and framing. Reduced packet types and length. Removed shared caches tied to old modules. |
| Places.lua | Core/Places.lua 55-1682 and 2004-2061, Core/Flights.lua 778-847 | Standalone place catalog, nicknames, search, faction checks, location and map math. Removed module dependencies and service filtering. Includes flight master coordinates. Excludes routes and translation tables. |
| MapMath.lua | UI/Map/Base.lua 176-207, 227-230 and 289-345, Core/Runtime.lua 972-984 | Kept guarded Blizzard map helpers and coordinate conversion. Dropped ranking and styling. |
| Summons.lua, Map.lua, Window.lua, Start.lua | New UI with adaptations from Net/Transport.lua 459-490 and UI/Map/Map.lua 1039-1059 | Summon coordination, pin selection and native UI. |
| Public.lua | Net/Channels.lua 732–738, Net/Base.lua 656–660, Net/Inbox.lua 49–65 and 118–127 | Adapted temporary channel lookup and routing. Limited responses to solicited offers. |
| Ranks.lua | Core/Stats.lua 260–278 and 370–398 | Retained all 16 title thresholds and 3 rider levels. |
| Profile.lua | Core/Stats.lua 406–445, Drive/Log.lua 311–354, Net/Rides.lua 811–833, Drive/Cast.lua 1556–1568 and Drive/Rank.lua | Adapted medals, 500-score rolling average, single rating after completion and daily rank credit. |
| Bindings.xml | Bindings.xml and UI/Commands.lua | Adapted native shortcut registration for four window actions. |
| Screens.lua | New implementation | Per-character profile, trips, rating prompt, awards and settings. |
| Trade.lua | Drive/Trade.lua 71–96, 132–138 | Read-only amount and trade partner comparison. |
| Art/*.tga | New work | Original textures built by tests/art.py, GPL-3.0-only. |

[Corresponding source and tests](https://github.com/AluminumPowder/wuber-reboot/tree/main). World of Warcraft and related names are Blizzard trademarks. This is an unofficial fan project with no Blizzard or upstream endorsement.
