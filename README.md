# Wuber Reboot

WoW Forever 1.60.1 · Interface 16001 · Prototype 0.1.0 · GPL-3.0-only

Find a destination, select a Warlock, and manage summons in a movable window. This branch contains the standalone prototype and its offline test client. The upstream snapshot stays in history and on main. See [provenance](WuberReboot/PROVENANCE.md) for reused code and rights.

The window uses PortraitFrameTemplate, native inset panels, character-style tabs, UIPanelButtonTemplate, the standard search field and checkboxes. The game supplies the fonts, hover feedback, click sounds, money icons and spellbook arrows. Only the portal icon ships as an addon texture.

## Try the prototype

Copy only the WuberReboot folder into _forever_/Interface/AddOns. The expected path ends in WuberReboot/WuberReboot.toc. Disable the original Wuber during a test to avoid confusing the two. No desktop app, login credentials, web endpoint or persistent database are needed.

* **/wrb demo** opens a local public-listing preview. Try BRM or Ratchet. Click a Warlock and request a summon. The demo simulates an acceptance. Switch to Summoner and try 99s 99c, then 1g. The preview requires 10,000 copper with no promotions or account exceptions. All names and queues are fixtures. It never sends messages.
* **/wrb** toggles the window. The default session coordinates free summons in your own group or raid. Tick **Guild only** to use guild messages instead. Open the window on both clients and select the same scope before sharing. **/wrb live** exits the demo.
* **World Map** opens the client's existing map at the selected destination when supported. Use M as a fallback. A large portal has offers, a small portal is a known destination. Click a portal, then close the map. Selection alone sends nothing. Pins use approximate destination coordinates, never the Warlock's exact position.
* **Summoner** checks class, group count and shard inventory. Two other group members are required. The game still decides who can assist, spell readiness, distance and eligibility. Share once for three minutes. Refresh manually to update the displayed queue. Accept or decline a request, group up, cast manually and mark complete. The addon cannot confirm arrival.
* **/wrb off** ends listening and removes pins outside combat. Stop active shares and finish or cancel open requests first. Closing the window alone leaves listening active until off or reload.

## Scope and privacy

No public paid discovery runs in the game. [Blizzard's UI policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534) prohibits advertising goods and services. The [organized services policy](https://us.forums.blizzard.com/en/wow/t/policy-update-for-organized-in-game-services-january-2022/1176836) is also relevant. This prototype makes no claim of policy approval. Private mode allows only zero-cost coordination. Keep the priced public flow offline pending clarification.

Clicking Share sends your character's availability, named destination, listing ID, zero price and queue length via an addon message to the selected group, raid or guild. The channel is visible to other addons listening there. Requests and replies use targeted addon whispers. No login or periodic broadcasts, public channels, founder contacts, privileged ranking, chat scans, automatic invitations, trades or spell casts. No interoperability with original Wuber. Guild reception requires an available guild roster. Pending requests expire after three minutes and accepted requests after ten. Group changes or dropped messages can leave stale entries until expiry.

## Reproduce the checks

Use Python with the packages in tests/requirements.txt from the repository root.

~~~sh
python -m pip install -r tests/requirements.txt
python tests/verify.py
python tests/capture.py captures
python tests/package.py build
~~~

The simulator loads the actual TOC in Lua 5.1. Independent Lua states exchange packets through simulated CHAT_MSG_ADDON events. The capture script renders the running frame tree and shipped portal texture at 2× resolution. The offline renderer in tests/templates.py approximates the game-supplied widget skins and icons from the template names and current control states. It uses Georgia and Trebuchet MS on Windows or DejaVu on Linux. Captures show the implemented layout. They do not verify Blizzard's actual art, fonts, map canvas, combat behavior, server delivery or spell operation. Run python tests/art.py to rebuild the original portal texture.

## Remaining client checks

1. On Forever, verify login, /wrb demo, Escape, resizing via UI scale, typing and mouse-wheel navigation without Lua errors. Check faction filtering and portal alignment on the real map during pan and zoom.
2. Have a Warlock with a shard, two nearby assistants and a rider open the same private scope. Verify the listing, request, accept, manual ritual, arrival and completion. Repeat cancellation and withdrawal. Check the recipient's name with a Forever surname.
3. Verify in combat that sends and map changes are blocked, that leaving combat restores pins, and that /wrb off removes them. Check no saved state across reloads.

These client checks remain open. No release to CurseForge has been made.
