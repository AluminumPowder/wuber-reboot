# Wuber Reboot

**WoW Forever · Interface 16001 · GPL-3.0-only** · [What changed since Wuber](CHANGES.md) · [Code origins](WuberReboot/PROVENANCE.md)

An independent continuation of Wuber's summon workflow. Search for a destination, compare Warlocks and request a summon. Both players need Reboot. The original Wuber and this fork have separate networks.

[Download Wuber Reboot 1.0.1](https://github.com/AluminumPowder/wuber-reboot/raw/refs/heads/main/downloads/WuberReboot-1.0.1.zip) · [Feature coverage](FEATURES.md) · [Group test guide](LIVE-TEST.md) · [View the tests](tests/verify.py)

![Find Summon in the Lua simulator](docs/Find-Summon.png)

The image shows the addon running in the offline simulator. Blizzard provides the actual UI templates in game.

## Getting started

Copy the WuberReboot folder to _forever_/Interface/AddOns. Check that the path ends in WuberReboot/WuberReboot.toc. Disable original Wuber to avoid running both. No connector app is needed.

- **/wrb** opens the public finder by default. Search by name or alias such as BRM, or choose a portal on the in-game World Map and close the map. Select a Warlock to review the current fare and request a summon. The refresh interval is 12 seconds.
- **/wrb serve** opens the Summoner tab. Group with two assistants, carry a Soul Shard, set a fare of at least 1g and choose Go online. Availability defaults to 15 minutes. Updating the fare invalidates unused quotes. Existing requests retain the agreed price.
- **/wrb group** and **/wrb guild** coordinate free summons. Both players should open the same scope before sharing. Group and guild listings last three minutes. **/wrb public** returns to the public channel.
- **/wrb profile**, **/wrb history** and **/wrb settings** open your personal pages. Profile and settings do not join a channel on their own.
- **Settings → Crew** lets you save two assistants from your group and pause public discovery when either is missing. Assign shortcuts under **Key Bindings → Wuber Reboot** in the game options.
- **/wrb status** prints a local connection summary without joining or sending anything. **/wrb off** stops listening and removes pins. Stop listing and finish requests first. Closing the window alone leaves the session running. Reopening keeps your active scope.

When the Warlock marks an accepted request complete, a one-to-five-star prompt opens automatically. Rate only once you have arrived or choose Skip. No score is sent until you choose one. A received rating is accepted only once from the booked rider within three minutes. The driver title advances after a matching ritual and arrival report, once per rider per UTC day. The public rank and average are self-reported by the other addon. They are not independently verified and never affect price order.

[Summoner](docs/Summoner.png) · [Profile](docs/Profile.png) · [Rating prompt](docs/Rating.png) · [Settings](docs/Settings.png)

Group, cast, accept and trade manually. Verify the partner, amount and items. Treat any queue, location or readiness indication as a player-supplied estimate.

## Network and verification

Opening public mode joins one temporary WuberReboot channel. The finder asks for active Warlocks. Online Warlocks automatically answer these lookups with a private addon message containing a destination, fare, queue length and any enabled profile details. Opening the UI does not post a visible chat ad. The channel and addon whispers are visible to other participating clients. No founder accounts, central relay or external server are used. Availability depends on channel capacity, game restrictions, faction, realm and layers. There is no cross-layer delivery guarantee.

The Lua client and simulated network are tested offline. Live Forever rendering, server delivery, combat restrictions and physical summons still need in-game verification. This project has no Blizzard endorsement. Check [Blizzard's addon policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534) and [advertising rules](https://us.support.blizzard.com/en/help/article/187406). The status of a paid summon lookup addon under those rules is unresolved.

Each character saves settings, trip totals, optional recent history, daily rank credit, ratings, favorites and blocks locally in WuberRebootDB. Rating history holds 500 scores and trip history holds 100 entries. The queue, active quotes and pending ratings expire and do not survive a reload. Privacy controls let you omit names from new history, disable history and suppress sharing your title or rating. A successful arrival sends a ride ID to the booked Warlock. No position coordinates are transmitted.

## Reproducing verification

From this directory with Python installed, run the following commands.

~~~sh
python -m pip install -r tests/requirements.txt
python tests/verify.py
python tests/capture.py captures
python tests/package.py build
~~~

The simulator runs the TOC in independent Lua 5.1 states. Captures render the resulting controls and shipped texture at 2× resolution. Fonts and Blizzard-supplied widget skins are approximated. The package script extracts a freshly built ZIP and repeats the checks.
