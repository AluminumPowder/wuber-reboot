# Wuber Reboot feature coverage

This branch is a smaller, independent continuation of [Wuber 4.2.0](https://github.com/AluminumPowder/wuber-reboot/tree/f4aa6ca0ac08060a9aef9475abd73c8d6741bc67). The branch replaces the original distribution. The complete original code remains available at the linked commit. See the [source map](WuberReboot/PROVENANCE.md) and [behavior comparison](CHANGES.md).

## What works in the simulator

| Area | Behavior |
|---|---|
| Find Summon | Search the original place catalog and aliases, click a World Map portal, choose a Warlock, then request a summon. The default order is lowest fare, shortest queue, then name. |
| Summoner | Set a public fare of at least 1g. Accept, decline or complete a request. Stop listing while finishing your queue. Free party, raid and guild listings are separate. |
| Trading | The players enter and accept the gold manually. Optional partner and amount checks run while trading. The profile totals reflect agreed fares. |
| Profile | All 16 Warlock titles and 3 rider tiers use the original thresholds. Count at most one credited summon per rider per UTC day after a matching ritual, arrival message and completion. Same-location trips may lack arrival evidence. |
| Feedback | An automatic prompt appears after an accepted trip is marked complete. Select 1–5 stars or Skip. One rating per booking is accepted for three minutes. The last 500 scores contribute to the average. The prompt is a revival of older Wuber behavior. |
| Trips and medals | Up to 100 recent trips, recorded scores given, destination totals, best daily streak and 23 local medals. No price or sorting privileges. |
| Shortcuts | Four optional bindings under Wuber Reboot in the game's Key Bindings menu open the addon, Summoner, Profile or Settings. No keys are assigned by default. |

## Settings by character

| Section | Available controls |
|---|---|
| Riding | Star prompt, booking confirmation, shortest queue first, favorites only, visible rank and ratings, notes, remembered search, fare ceiling |
| Summoning | Remembered fare, online duration, queue cap, AFK pause, shard pause, reserve, low-shard warning, trade check |
| Map & layout | World Map pins, active and selected pins only, pin size, minimap button and position, lock, scale, tips |
| Alerts | Sounds, clicks, master channel, request sound, sound when closed, on-screen notices, window flash |
| Privacy | Trip history, omit names from new history, hide displayed names, share title and rating, answer only when open, share a short Warlock note |
| Players | Clear favorites, blocks or trip history, reset preferences, center the window |
| Crew | Save two targeted group members. Optionally require both to be grouped before responding to public searches. Confirm proximity and availability yourself. |

[Settings](docs/Settings.png) · [Crew](docs/Crew.png) · [Profile](docs/Profile.png) · [Ratings](docs/Rating.png) · [Trips](docs/Trips.png) · [Medals](docs/Medals.png)

## Differences and remaining work

- Both sides need Reboot. Original Wuber sessions, saved variables, reputation and contact lists are separate. Discovery uses one temporary channel and direct addon whispers. There is no connector, starter network, relay or cross-layer guarantee.
- The 1g minimum applies uniformly. Legacy price exceptions, promotion rules, public chat scanning and posting, auto-invites, automated whispers to chat users, automatic group actions and trade automation are excluded.
- Original phone skins, badges and effects, Wuber Eats, Stowaways, advanced multi-account controls, the single-button driving workflow, settings search, translations and several advanced setup options have not been ported. See the original [driving options](https://github.com/AluminumPowder/wuber-reboot/blob/f4aa6ca0ac08060a9aef9475abd73c8d6741bc67/Wuber/UI/Settings/Pages.lua).
- Preferences and statistics are stored locally. Peer claims can be inaccurate. Hiding names on screen does not remove previously stored names or the identifiers used for crew, blocks, favorites or daily credit.
- The package has been exercised with simulated WoW APIs. Live server behavior and Blizzard policy clearance remain unverified.

## Live client checklist

Follow the [four-player walkthrough](LIVE-TEST.md) for the complete run.

1. Load the ZIP on two Forever clients with original Wuber disabled. Check login, reload, minimap, bindings, resizing, tabs, close control and World Map positions at different UI scales.
2. Group a trained Warlock with two assistants. Try a public fare below 1g, then a valid fare. Check lookup, price updates, cancellation, expiry and channel reconnect from a separate rider account.
3. Complete the invitation, ritual, arrival and trade by hand. Check the observed partner and amount, one rating prompt, credit after arrival and saved profile after reload.
4. Repeat with a private party and guild. Exercise a full channel list, combat lockdown, disconnected assistants and players on different layers. Record client build numbers and Lua errors with player names removed.
