# Wuber Reboot

**WoW Forever · Interface 16001 · GPL-3.0-only** · [What changed since Wuber](CHANGES.md) · [Code origins](WuberReboot/PROVENANCE.md)

An independent continuation of Wuber's summon workflow. Search for a destination, compare Warlocks and request a summon. Both players need Reboot. The original Wuber and this fork have separate networks.

## Getting started

Copy the WuberReboot folder to _forever_/Interface/AddOns. Check that the path ends in WuberReboot/WuberReboot.toc. Disable original Wuber to avoid running both. No connector app is needed.

- **/wrb** opens the public finder by default. Search by name or alias such as BRM, or choose a portal on the in-game World Map and close the map. Select a Warlock to review the current fare and request a summon. The refresh interval is 12 seconds.
- **/wrb serve** opens the Summoner tab. Group with two assistants, carry a Soul Shard, set a fare of at least 1g and choose Go online. Availability lasts 15 minutes. Updating the fare invalidates unused quotes. Existing requests retain the agreed price.
- **/wrb group** and **/wrb guild** coordinate free summons. Both players should open the same scope before sharing. Group and guild listings last three minutes. **/wrb public** returns to the public channel.
- **/wrb off** stops listening and removes pins. Stop listing and finish requests first. Closing the window alone leaves the session running.

Group, cast, accept and trade manually. Verify the partner, amount and items. Treat any queue, location or readiness indication as a player-supplied estimate.

## Network and verification

Opening public mode joins one temporary WuberReboot channel. The finder asks for active Warlocks. Online Warlocks automatically answer these lookups with a private addon message containing a location name, fare and queue count. Opening the UI does not post a visible chat ad. The channel and addon whispers are visible to other participating clients. No founder accounts, central relay or external server are used. Availability depends on channel capacity, game restrictions, faction, realm and layers. There is no cross-layer delivery guarantee.

The Lua client and simulated network are tested offline. Live Forever rendering, server delivery, combat restrictions and physical summons still need in-game verification. This project has no Blizzard endorsement. Check [Blizzard's addon policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534) and [advertising rules](https://us.support.blizzard.com/en/help/article/187406). The status of a paid summon lookup addon under those rules is unresolved.

## Reproducing verification

From this directory with Python installed, run the following commands.

~~~sh
python -m pip install -r tests/requirements.txt
python tests/verify.py
python tests/capture.py captures
python tests/package.py build
~~~

The simulator runs the TOC in independent Lua 5.1 states. Captures render the resulting controls and shipped texture at 2× resolution. Fonts and Blizzard-supplied widget skins are approximated. The package script extracts a freshly built ZIP and repeats the checks.
