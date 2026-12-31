# Wuber Reboot 1.0.1 · First group test

**Bring four players** on the same faction and realm. Start on the same layer if possible. One trained Warlock needs Soul Shards and two nearby assistants. The rider starts at a different destination. Only the Warlock and rider need Reboot.

[Download the addon](https://github.com/AluminumPowder/wuber-reboot/raw/refs/heads/main/downloads/WuberReboot-1.0.1.zip). With the client closed, extract the WuberReboot folder into _forever_/Interface/AddOns. Make sure the folder contains WuberReboot.toc directly. Enable Reboot and disable the original Wuber for this session. No desktop connector is needed.

## First pass · Free party summon

1. Put all four players in a party. Run **/wrb status** on the Warlock and rider. Confirm the version is 1.0.1. This command only prints a local summary.
2. Both players run **/wrb group**. On the Warlock, open Summoner. Check the destination, shard count and other group members. Choose Share listing. On the rider, find the Warlock's destination and check that the fare is free.
3. Search the destination by name. Choose World Map, zoom, select the portal and close the map. Check that the same destination and Warlock are selected or available. Map pins must be enabled in Settings → Map & layout. Gamepad users should use the list.
4. Request the summon, cancel it and confirm it disappears from the Warlock's queue. Request again. Accept on the Warlock, target the rider and cast Ritual of Summoning manually. Have both assistants click the portal. Accept the summon on the rider.
5. Wait for Arrived on the Warlock. Mark complete. The rider should get one rating prompt. Choose a score. Check Profile and Trips on both characters. Repeat with Skip if desired. A second ride by the same character that UTC day should add no further rank credit.
6. Stop sharing, finish all requests and use **/wrb off**. Reload the UI. Verify that history, settings and scores persist. Active listings, quotes and requests should be gone.

## Second pass · Public discovery

Public discovery uses a shared temporary channel. Other Reboot players may see and request the listing. Check the applicable [Blizzard addon policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534) and [advertising rules](https://us.support.blizzard.com/en/help/article/187406) before using paid discovery. Blizzard has not confirmed this design.

1. Start again with the rider outside the party and away from the destination. On the Warlock run **/wrb serve**. Try 99s and expect it to be rejected. Enter 1g and choose Go online.
2. On the rider run **/wrb public**. Check **/wrb status** on each client. Both should show a channel number. The numbers are local and can differ. Check the Warlock, destination and 1g quote.
3. Change the Warlock's fare to 1g 25s after five seconds. Confirm the old offer disappears. Refresh after the 12-second cooldown. Check the new price before requesting. A later fare change must leave an existing booking at the agreed amount.
4. Accept the request, invite the rider manually and repeat the ritual. When the rider arrives, open a trade manually. Check the partner, then try an incorrect amount and the agreed amount. Verify that the warning changes. You can cancel the trade without moving gold. The addon cannot confirm payment. Totals record agreed fares.
5. Stop the listing. Confirm a fresh search no longer returns the Warlock. Turn the addon off with **/wrb off** on both clients.

## If something fails

- **No listing** — Check the mode, faction, map, channel availability and filters. Clear the search, favorites-only filter and fare ceiling. Check the Warlock's location, grouped assistants, shard reserve, AFK state, queue and privacy settings. In a burst a Warlock can reply immediately and queue up to 16 more searches. Retry after 12 seconds.
- **No portal** — Try the zone map with pins enabled, outside combat. Check the list as well. Nearby portals may be offset slightly to make them individually clickable.
- **No credit** — Confirm the rider began elsewhere, the ritual targeted the booked rider and arrival was visible before completion. Check the daily limit. A trade alone never awards credit.
- **Report a failure** — Record the client build, action, expected result, actual result, first Lua error and local status on each client. Remove character names from any screenshots before sharing.

## Offline verification

81 checks run on the extracted ZIP. The map suite selects every available destination at three simulated zoom levels, covering 112 Horde and 115 Alliance entries across 138 unique places. It also checks flight master locations, wrong continents, hidden pins, a replaced map canvas and combat. A 510-trip run exercises retention limits, duplicate messages and daily rank credit. The simulator supplies map projections, game events and players. Physical summons, Blizzard rendering and server delivery still require this group test.

The compatibility review used the [Forever interface dump](https://github.com/Ketho/BlizzardInterfaceResources/tree/bac27281b3eefc8d1cce526c96ad63a2039d41ad/Resources) and [Forever FrameXML mirror](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns). The [source map](WuberReboot/PROVENANCE.md) identifies the Wuber code used.
