# From Wuber 4.2.0 to Wuber Reboot

## 1.0.1

- Restored Wuber's 68 flight master positions, including Tidegear Coast. Nearby map pins no longer share a click target at the tested zoom levels. Refresh keeps an explicit selection.
- Added the Forever spellbook check, message registration errors, reconnect controls and local **/wrb status**. Reopening a private session keeps it private.
- Check whether crew members are alive and online. Match ritual success to the original cast target. Keep a delayed quote or booking from undoing a withdrawal or cancellation during the same public lookup.
- Added [map and group checks](tests/readiness.py), [load and UI checks](tests/stress.py) and a [four-player walkthrough](LIVE-TEST.md).

## Behavior compared with the original

This fork keeps the summon booking flow. The original GPL code and history are credited in [PROVENANCE](WuberReboot/PROVENANCE.md). The items below describe observable behavior. They make no claim about the original author's intent.

| Area | Wuber 4.2.0 | Reboot |
|---|---|---|
| Discovery | [Community, founder and other initial contacts](https://github.com/AluminumPowder/wuber-reboot/blob/f4aa6ca0ac08060a9aef9475abd73c8d6741bc67/Wuber/Net/Discovery.lua) | [One temporary channel](WuberReboot/Public.lua). Rider lookup and withdrawal IDs only. Private quotes expire within 90 seconds. No fixed recipients, public chat scanning, contact sharing or relays. |
| Pricing | [Special event and legacy fare rules](https://github.com/AluminumPowder/wuber-reboot/blob/f4aa6ca0ac08060a9aef9475abd73c8d6741bc67/Wuber/Core/Base.lua#L940) | [1g minimum on public offers](WuberReboot/Summons.lua). Sort by current eligible fare, then queue, then name. No event exceptions, delayed price reductions or staff priority. |
| Reputation | [Older badge paths and standing logic](https://github.com/AluminumPowder/wuber-reboot/blob/f4aa6ca0ac08060a9aef9475abd73c8d6741bc67/Wuber/Net/Vig.lua) | No badge, donor, founder or special identity changes sort order. The original audit did not establish an active donor ranking boost in 4.2.0. |
| Payments | [Player-entered gold, with optional trade assistance](https://github.com/AluminumPowder/wuber-reboot/blob/f4aa6ca0ac08060a9aef9475abd73c8d6741bc67/Wuber/Drive/Trade.lua) | [Read-only amount and partner comparison](WuberReboot/Trade.lua). Players handle the entire trade. A matching amount is not proof of payment. |
| Controls | Phone-style UI, several optional automation paths | [Blizzard window templates and tabs](WuberReboot/Window.lua), [World Map pins](WuberReboot/Map.lua). No automatic invitations, chat advertisements, trade actions, casting or group departures. |
| Distribution | Companion projects, release tooling and privileged version announcements | The installable folder is self-contained. No desktop app, external endpoints, account-specific update notices or upstream deployment workflows. |

[Review the checks](tests/verify.py) and [simulate the network](tests/network.py). This is a separate protocol. It does not contact the original Wuber network.
