# DeckUIForever – project notes for Claude Code

DeckUI for **World of Warcraft: Forever** (client `C:\Spiele\World of Warcraft\_forever_`, product
`wowf`, 1.60.1, project `WOW_PROJECT_CAMELOT` = 18, Interface **16001** - the wiki's number for the
beta, to be confirmed in game with `/df build`). A separate addon package, carried over from
DeckUI (`..\DeckUI`, retail Midnight 12.1.5 and Mists of Pandaria Classic 5.5.4) one module at a time.
The plan and the findings are in `DECKUIFOREVER_BERICHT.md` (02.11.2026, read against the installed
client's exe and Blizzard's `forever` UI source); `FOREVER_BERICHT.md` (26.10.) is the research
that preceded it. The owner tests everything in game himself; Claude Code cannot run WoW.

**Forever is retail's engine and UI with Classic content.** Every API, event and CVar DeckUI uses is
in the Forever exe, so the retail branch of each DeckUI file is what runs here, and the
`D.IsMists` / `D.IsRetail` switches are gone. What Forever lacks is content: no specializations (dual
talent groups from level 40 instead, `C_SpecializationInfo.GetActiveSpecGroup`, event
`ACTIVE_TALENT_GROUP_CHANGED`), no one-button assistant, no Great Vault, Mythic+, delves, hunts,
talking head, housing. New: keyring, the Legacy system in place of achievements, a classic quest
timer, the totem bar, and **Blizzard's own gamepad UI** (`Blizzard_Gamepad*`, section 3 of the
report) - whether DeckUIForever Cross or Blizzard's gamepad style runs on the Deck is **the open
decision**, taken with the live client (phase 4).

## Layout

```
DeckUIForever/        hub (phase 1, 2026-11-05): device detection, settings window (/df), movable frames,
                    minimap button, loot, merchant, nameplates, info bars, main menu, auction, damage meter style
DeckUIForever_Orbs/   phase 2 (2026-11-05): unit frames on oUF (/orbs); classpower_forever.lua before oUF
DeckUIForever_Map/    phase 2: square or round minimap, smaller world map (/deckmap)
DeckUIForever_Nav/    phase 2: compass, navigation target, waypoints, /way (/decknav)
DeckUIForever_Tooltip/ phase 2: the mouse-over tooltip (/decktip)
DeckUIForever_Spec/   phase 3 (2026-11-05): talent group switcher (/spec), DeckUI's core_mists.lua
DeckUIForever_Bags/   phase 3: bags with the keyring, bank with bag slots behind the tabs (/bags)
DeckUIForever_Quests/ phase 3: objective tracker with quest timers (/quests)
DeckUIForever_Questing/ 2026-11-07, owner's wish: the NPC dialog on autopilot, reward marks, zone tracking,
                    the quest item key, the quest compendium on Questie's database (/questing, /compendium)
DeckUIForever_Week/   phase 5 (2026-11-05): the week for every character (/week)
DeckUIForever_Stats/  2026-12-02, owner's wish: a character statistics window after a community screenshot (/stats)
DeckUIForever_Bars/   2026-11-05, owner's wish outside the plan: the eight action bars in FFXIV's hotbar look
                    for keyboard and mouse (page "Bars", /df bars); LibActionButton as DeckUI Cross carries it
                    Cross (phase 4) follows; D.MODULE_ADDONS in core.lua names it already, and a module
                    whose folder does not exist shows "Not ported yet"
```
Module SavedVariables are `DeckUIForever<Module>DB` (`DeckUIForeverOrbsDB`, `DeckUIForeverMapDB`, ...), the
module slash commands stay DeckUI's (`/orbs`, `/deckmap`, `/decknav`, `/decktip`), frame names too
(`DeckMapMinimap`, which the hub's minimap button asks for). `libs\oUF` is **DeckUI's patched copy,
unchanged**, so a library update is done once in DeckUI and copied here; its Mists hooks
(`ns.MistsClassPower`, `ns.MistsComboPoints`) are what `classpower_forever.lua` answers to.
In `_forever_\Interface\AddOns\` the folders are directory junctions into this repo
(`New-Item -ItemType Junction` in PowerShell; `cmd /c mklink /J` from Git Bash fails on the quoting).
A `.lua` change is live after `/reload`; `.toc` changes or new folders/textures need a client restart.
The client took the `_Camelot.toc` of the probe when `_Forever.toc` lay beside it; a plain `Name.toc`
loads too, and DeckUIForever keeps to that. Interface **16001** is confirmed (`/df build`, 2026-11-05).

Probe facts the later phases build on (section 8 of the report has them all): the keyring is container
-1 with 32 slots and `C_Bank.ShouldUsePlayerBagsInBank()` is true (Blizzard shows bank tabs as pages);
the minimap has retail's `MinimapCluster` **and** a `MinimapBackdrop` child of `Minimap` carrying the
compass texture, as Mists had; `nameplateMotion` does not exist; `ObjectiveTrackerFrame:GetModules` does
not exist; the gamepad action storage starts at slot 181; Forever's default gamepad emulation is Shift =
PADLTRIGGER and **Ctrl = PADLSHOULDER** (not RT); `PVEFrame` and `PlayerSpellsFrame` do not exist.

## Naming

- **Renamed on 2026-11-05 from DeckForever to DeckUIForever**: the CurseForge name DeckForever was taken.
  Folders, toc files, the global table, SavedVariables, frame names, bindings, scripts, docs, the logo and
  the GitHub repository (`JonasAudren/DeckUIForever`) carry the new name; `/df` stays. **The repository
  folder on disk is still `C:\Users\Gottl\Desktop\TitelX\DeckForever`** (a Claude session was running
  in it) and the client's junctions point there - rename it when nothing runs in it, then make the ten
  junctions again. Old `DeckForever*` SavedVariables in the client's WTF folder are orphans, harmless.
- Global table `DeckUIForever` (`local D = DeckUIForever`), SavedVariables `DeckUIForeverDB`, slash command
  **`/df`** (`/df build`, `/df unlock`, `/df bars`, `/df layout`, `/df errors`, `/df <page>`), key
  bindings `DECKUIFOREVER_*` in `DeckUIForever/Bindings.xml`, frame names `DeckUIForever*`. Module tables and
  commands get the same treatment when they are ported (`DeckUIForeverOrbsDB` or alike - decide at phase 2
  and keep to it). Frame keys for `D.MakeMovable` ("Main menu", "Loot") are unchanged, so DeckUI's
  positions could be carried over by hand if ever wanted.
- Everything in English: code, comments, menu texts, chat messages, README. The reports are German.

## What phase 5 changed against DeckUI's Week (2026-11-05; owner's first test the same day passed: renown
## tracks, reputation, empty currencies on a level 6 priest)

- DeckUI's Mists scaffold with Forever's content: `data_forever.lua` (the two renown tracks 2802 Legacy
  and 2800 PvP rank from the probe; no world bosses, weeklies or currencies by ID yet - `/week record`
  finds the hidden quests, a higher character the rest), `collect_forever.lua` (renown through
  `C_MajorFactions.GetMajorFactionData`, **every currency of the character's list** - collapsed headers
  hide theirs - and **every faction with standing** through `C_Reputation.GetFactionDataByIndex`, dailies
  and weeklies learned from `C_QuestLog.GetInfo`), `view_forever.lua` (columns Raids, Legacy, PvP rank,
  Dailies, Weeklies; details renown with progress, today's dailies by zone, reputation, currencies).
  `core.lua`'s retail collectors stay in the file unused (`ns.COLLECTORS` replaces them) and
  `C_MythicPlus` is guarded for a missing namespace; the button's Great Vault badge stays empty.

## Bars (2026-11-05, not in the report; owner: "action bars like FFXIV, but for the PC, not the controller")

- A module of its own, `DeckUIForever_Bars`, built from DeckUI Cross's `bars.lua` (the FFXIV slot look for
  bars 3-8) and `input.lua` (parking Blizzard's bars, the override bar fade, the leave-vehicle button):
  **all eight bars**, `ns.BARS` in core.lua with Blizzard's numbering (1 = ActionButton, 2 =
  MultiBarBottomLeft, 3 = MultiBarBottomRight, 4 = MultiBarRight, 5 = MultiBarLeft, 6-8 = MultiBar5-7).
  **Action Bar 1 pages** through the crosses' page state driver (`PageMacro`, states 1..NUM_PAGES on each
  button); the others hold their slot at state 0. Keys are Blizzard's commands (LAB `keyBoundTarget`
  shows them), the pushed glow mirrors Blizzard's hidden button. A number tag per bar (`barNumbers`),
  `hideKeys`, `barAlpha` shared, `barScale` per device, `bars[n].shown/perRow` - the first time a bar is
  seen, it is ours when Blizzard's was shown. **LibActionButton is patched in one line** (`WoWRetail`
  true for `WOW_PROJECT_CAMELOT`): Forever has secrets, duration objects, `C_LevelLink` and the
  assisted-combat API, so the retail paths are the right ones; the libs are otherwise DeckUI Cross's copy.
  The hub: `Bars` in `D.MODULE_ADDONS`/`MODULE_ORDER`, its description, `PAGE_FRAMES.Bars` (eight bars
  and "Leave vehicle"), `PAGE_RESET.Bars` on `DeckUIForeverBarsDB`, `/df bars` chains `D.PrintModuleBars`.
  **The slot look follows the owner's FFXIV hotbar screenshot** (2026-11-05): an empty slot is nearly
  transparent - a black shade at alpha 0.2 under a 1 px light outline (four WHITE8x8 lines at alpha 0.3)
  - the key sits white on the top-left corner (LAB hotkey at offset 0/+2, 11 px), the icon fills the slot
  behind the rounded mask. The dark edge and the dark fill of DeckUI's bars.lua are gone.
  **Recast timer (2026-11-09, owner: "CD Timer im FFXIV Stil")**: `CooldownLook` in core.lua styles every
  slot's Cooldown widget (via `Style`, so stance and pet too; the totem bar's Blizzard buttons not):
  the game's own countdown (`SetCountdownFont` with a font object, 18 px THICKOUTLINE white, centered,
  milliseconds threshold 0, minimum duration 2000 ms so the GCD shows the sweep only). Nothing reads
  start/duration - they can be secret, LAB passes duration objects. LAB's `config.cooldownCount` follows
  `cdNumbers` (default on) instead of the `countdownForCooldowns` CVar; `ns.ApplyCooldownNumbers` is live.
  Owner's test 2026-11-09: "läuft gut".
  **Drag cast the spell, glow stuck (CurseForge comment 2026-11-30, for 1.6.1; owner's test the same day: "Getestet, passt")**: LAB leaves
  `buttonlock` and `unlockedpreventdrag` to its host and we never set them (`clickOnDown` in our config is a key
  this LAB copy does not read). `ns.ApplyBarLock` (core.lua, from `ApplyBars` and CVAR_UPDATE, out of combat)
  sets `buttonlock` from CVar `lockActionBars` and `unlockedpreventdrag` true: locked = Shift-drag only, unlocked
  = mouse clicks act on release. The pushed glow is hidden on GLOBAL_MOUSE_UP for every styled slot (`styled`).
  The stuck glow's cause (OnMouseUp swallowed by the drag) is assumed, not seen.
  The nil `DeckUIForeverBarsDB` of the first test is fixed (made on ADDON_LOADED, as Week does).
  Second LAB patch (owner's test 2026-11-05): `GetFlyoutInfo(id)` returns nothing for an unknown
  flyout in Forever where retail errors, so the two flyout loops skip a nil `numSlots` (marked
  "DeckUIForever" in the lib). Both patches must be carried over on a library update.
  Owner's test the same day after the two LAB patches: "very good" (PC, level 6 priest; paging on a
  form or vehicle and Edit Mode with parked bars not yet seen). When Cross is ported, both modules would park bars 1 and 2 -
  decide then which owns them on the PC. The module is not gated to the PC; what the Deck's gamepad style
  does with a parked `MainActionBar` is part of the postponed Deck run.
- **Stance, pet and totem bars** (2026-11-05, owner: "complete the bars", for 1.1.0): `stance.lua` is
  DeckUI Cross's stance.lua as a row of square slots (SecureActionButtons of type "spell" with the form's
  spell ID; keys stay Blizzard's SHAPESHIFTBUTTONn, which run `StanceBar:Select` whether the bar is
  visible or not, so no override bindings). `pet.lua` is new: SecureActionButtons of type "pet"
  (`type1` only, `action` = slot), right click `TogglePetAutocast` in PostClick on the release, the
  visuals read from `GetPetActionInfo` as Blizzard's PetActionBarMixin does, guarded with `Plain` for
  secrets; shown by a state driver `[pet,nopetbattle,novehicleui,nooverridebar,nopossessbar]`; keys are
  BONUSACTIONBUTTONn (Blizzard's hidden buttons, pushed state mirrored). `totem.lua` does not rebuild
  Blizzard's `MultiCastActionBarFrame` (an Edit Mode system with secure buttons, flyouts and its own
  anchoring): it fades the ring art and adds the slot look to the 12 action, 4 slot and 2 spell buttons
  (`Dress`), nothing of Blizzard's is wrapped - taint-safe; undo needs a reload. `ns.StyleSlot`,
  `ns.ShowPushed`, `ns.KeyText`, `ns.KeyLabel`, `ns.extraRows` in core.lua are what the three share;
  `stanceBar`, `petBar`, `totemBar` default to on. Blizzard's StanceBar and PetActionBar are parked through
  `ns.SetBlizzardBarHidden`. **Untested in game** (the owner's priest has no forms, no pet, no totems -
  a druid, hunter or shaman is needed).

## Pad (2026-11-07, owner's wish after the first Steam Deck run: "all square, like FFXIV")

- The Deck run happened on 2026-11-07: everything ran, and the owner switched some modules off because
  Blizzard's native controller support serves better there - so the Deck keeps **Blizzard's gamepad
  style** (option B of the report's section 3.5), and Cross stays a keyboard-style thing. Which
  modules the owner switched off is not recorded yet.
- `DeckUIForever_Pad` dresses Blizzard's `GamepadMainActionBarFrame` in the Bars module's slot look
  and changes nothing of the input. Read against the `forever` branch of Gethe/wow-ui-source
  (`Blizzard_GamepadActionBars`: ActionBarButton.xml/.lua, ActionBarStyles.lua, ActionBarTemplates.xml,
  PageUnit.lua, MainActionBarFrame.xml): every button is a `GamepadActionBarButtonTemplate`
  (ActionBarButtonTemplate plus circle/square masks, shadows, focus glows, a `SlotArt` glyph as the
  empty slot, a `ButtonIcon` glyph frame), and Blizzard calls `SetShapeToSquare` (D-pad group) or
  `SetShapeToCircle` (face group) on **every** expand, collapse and press through
  `GamepadActionBarStyleUtil.ApplyExtraButtonStyles`, which also sizes and anchors the protected
  button. **Never write into `GamepadActionBarStyleUtil.circleStyleParams` or any field Blizzard's
  style path reads**: that path runs `SetSize`/`SetPoint` on secure buttons in combat and would be
  blocked when tainted. The module only post-hooks (`hooksecurefunc`) the buttons' own
  `SetShapeToCircle`/`SetShapeToSquare` (hide both masks, our rounded mask on the icon, cooldown swipe,
  glyph to the top-left), `SetCircleCastingTextures` (square cast atlases), `SetButtonState`
  (our gold pushed glow; a pad press is no mouse press) and `SetChecked`; the bar's `HideButtonIcons`
  (glyphs on every bar); the textures' `SetTexture`/`SetAtlas` keep the faded art faded. The focus
  shadows' alpha is animated by Blizzard, so their texture is removed, not faded. `BackgroundFocus`
  becomes a flat black panel anchored to the bar with a 1 px outline that follows its Show/Hide.
  Bars dressed: the page unit's `actionBars` (top, left, right, bottom, possess, stance, the two
  targeting bars, shortcuts) and the two class action buttons; the radial flyouts, the page tracker,
  the shoulder badges and the input legend are untouched. `DeckUIForeverPadDB`: `glyphs`, `emptyGlyph`
  (reload), `focusPanel`, `slotAlpha`. Hub: `Pad` in `MODULE_ADDONS`/`MODULE_ORDER`/`OFF_BY_DEFAULT`,
  page "Controller bar" under Actions, `/df pad`, `release-common.ps1`. The slot mask is a copy of
  the Bars module's `slot_rounded.tga`. **Untested in game** (needs the Deck in the gamepad style).

## Gamepad windows (2026-11-07, the owner's pick from the Deck-support ideas: "Steuerkreuz in Fenstern")

- `DeckUIForever/gamepad.lua` hands our windows to Blizzard's window navigation in the gamepad style.
  Read in the `forever` branch of Gethe/wow-ui-source: `Blizzard_GamepadSharedUtility/FrameControlsManager.lua`
  ("A frame can subscribe to this by ... manually calling FrameShown on their OnShow event"),
  `Blizzard_GamepadSmartNavigation/SmartNavigation.lua`, `Utility.lua` (`Utility.FindButtons` takes every
  Button, CheckButton, EditBox or frame with an OnMouseUp/OnMouseDown script under the panel, scroll
  frames as groups of their own; Sliders are not buttons) and `SecureHelper.lua` (`WrapFunction`:
  an insecure caller is run through a SetAttribute "invoke" round trip, allowed by
  `IsSecureOrOutOfCombatRestriction`, refused with "interface action blocked" in combat).
- `D.GamepadWindow(frame, { close = button-or-function, popup = true, evict = { BlizzardFrame } })`
  hooks OnShow/OnHide: `GamepadMode.FrameControlsManager:FrameShown(frame)` / `FrameHidden(frame)`
  (`HandlePopupShown`/`HandlePopupHide` for a popup, so the cursor returns to the window it came
  from), only when `InputUtil.IsGamepadUIEnabled()`, the option `DeckUIForeverDB.gamepadNav` is on and
  neither `InCombatLockdown()` nor `C_RestrictedActions.IsAddOnRestrictionActive(Combat)`; what
  happened in combat is synced on PLAYER_REGEN_ENABLED, the style switch
  (INPUT_DEVICE_INTERFACE_TRANSITION) clears our `registered` set and syncs a frame later.
  `evict` withdraws Blizzard's own frame behind ours (the Bags module parks `ContainerFrameCombinedBags`
  and `BankFrame` under hidden parents; the manager still lists them from its OpenBag callback and
  ShowUIPanel, an empty second stop for LT/RT). **Call it after the file's own SetScript("OnShow"/
  "OnHide")**: SetScript drops hooks.
- The optional callbacks the manager looks up with `securecallfunction` are set on the frame:
  `FocusGamepad`/`UnfocusGamepad` (a gold 1 px outline, `frame.DeckPadFocus`), `Show/HideLeft/Right/
  FocusJumpHint` (`frame.DeckPadHints`: Blizzard's glyph frames, `InputIconTextureFrameTemplate` with
  `SetInputKey(GAMEPAD_TRIGGER_LEFT/RIGHT/GAMEPAD_MENU_LEFT)`, hanging above the top edge; our text
  badge if the template were missing) and `SmartNavigationCloseHandler` (B: the window's own close
  button is clicked, so each window closes as it always has - the bags through CloseAllBags, the
  loot window through CloseLoot; returns true). All frames are made at registration, never inside a
  manager callback.
- Registered: `DeckUIForeverPanel` (panel.lua), `DeckUIForeverDialog` as popup (widgets.lua),
  `DeckUIForeverLootWindow` (loot.lua), `DeckBagsWindow` and `DeckBankWindow` (Bags), `DeckWeekWindow`
  (Week). Hub: `gamepadNav` in DEFAULTS, checkbox "D-pad in DeckUIForever's windows" under Controller
  on the Devices page (`D.SyncGamepadWindows` applies it live), `/df gamepad` (`D.PrintGamepad`).
  **Untested in game** (needs the Deck in the gamepad style); the sliders of the /df window stay the
  trackpad's, and the Quests module's tracker is not Blizzard's `ObjectiveTrackerFrame`, so the HUD
  mode's first stop is missing with Quests on - both open.

## Deck Heal (2026-11-11, owner: "bauen als Option und Unterfenster von HoTs: DeckHeal ... alles muss ausschaltbar sein")

- `DeckUIForever_Orbs/padheal.lua` (after hots.lua in the toc; its header has the design): a healing layer for
  the controller. The hub's Bindings.xml declares `CLICK DeckHealLayer:LeftButton` ("Deck Heal: healing layer
  (hold)", core.lua). `DeckHealLayer` is a `SecureHandlerClickTemplate` registered for AnyDown and AnyUp: its
  `_onclick` snippet lays PADDUP/RIGHT/DOWN/LEFT on `DeckHealPick1-4` (party1-4, Blizzard's friendly targeting
  order) and PAD1/PAD3/PAD4/PAD2 (A, X, Y, B) on `DeckHealCast1-4` with `self:SetBindingClick(true, ...)` on key
  down and `self:ClearBindings()` on key up (`toggle` attribute: each press switches). A pick's snippet writes
  its token into the four cast buttons' `unit` (the picked one again = player; a token that does not exist is
  refused through `UnitExists`); the casts are `SecureActionButtonTemplate` type spell, their `spell` set out of
  combat only (`ApplySpells`, `ns.OutOfCombat`). None of the nine buttons is a child of the HoT window, so the
  layer works with the window off and does not protect it. The frames are made the first time `padHeal` is on
  (`Setup`); off, `enabled` is false and the snippet returns.
- What shows is unprotected and driven by `CallMethod` (`LayerChanged`, `Picked` -> `Refresh`): the bar
  `DeckOrbsDeckHeal` (movable "Deck Heal": picked member's name, four round icons with Blizzard's key pictures)
  and a gold frame per member line of the HoT window (`MakeRings`: a child of `ns.HotLine(unit)` made out of
  combat, alpha only afterwards; not for the raid table's lines).
- Spells: `padHealSpells` (names or IDs between commas, four at most) or `ns.HotLayerSpells(4)` in hots.lua -
  the class's `LISTS`, then `CASTS` without `need` from the weakest to the strongest (the entries' `power`,
  the list's order without it; owner's wish after the first Deck test 2026-11-12, for 1.5.2 - before that the
  end of the list came first; Lay on Hands carries `layer = false`), then the cures. The owner reported the
  same day that Deck Heal "scheint gut zu gehen" on the Deck.
- **Second set (2026-11-12, owner: "ja bau das so mit R als Umschalter", for 1.5.2; untested)**: option
  `padHealSecond` (off). Eight cast buttons `DeckHealCast1-8`; `DeckHealShift` (SecureHandlerClickTemplate,
  `SHIFT_CLICK`) is bound by the layer's own snippet to the other target modifier (`ShiftKeys`: R, attributes
  `shiftkey1/2`, "5" in the hub's Deck test) and re-lays A/X/Y/B on casts 5-8 while held (`page` attribute on
  the layer). `padHealSpells` and `ns.HotLayerSpells` then take eight; the bar paints the set on show and says
  "hold R: second set". `/orbs deckheal` prints the switch keys, how often it switched and all eight buttons.
  Open for the Deck test: whether R's key-up reaches the handler while L is held (else the set sticks until L
  is let go), and whether R held turns A into a modifier combination (the snippet binds CTRL/SHIFT/ALT too).
- Keys (layout.lua): `padHeal` (off), `padHealToggle` (off), `padHealSpells` (""), `padHealBar` (on),
  `padHealFrame` (on); every switch calls `ns.ApplyPadHeal`, which also drops a layer that is on. Page
  `DeckHeal` ("Deck Heal", config.lua) after HoTs under Orbs; `PAGE_FRAMES.DeckHeal`, `PAGE_RESET.DeckHeal`
  (`^padHeal`, left out of the Orbs page's reset). `/orbs deckheal` (`ns.PadHealDebug`) prints the key, the
  counts of key down / key up / picks / casts since login and each button's spell and unit.
- **Owner's first Deck test, 2026-11-12** ("die Heal-Tasten gehen nicht", and the key pictures lay on the health
  bar): he had bound no key and held L, Blizzard's friendly target modifier - under it the D-pad and A/X/Y/B are
  Blizzard's friendly targeting bar (`InputBindingStack`: `SetOverrideBindingClick(UIParent, true, ...)` for every
  pad key), so our layer never ran. For 1.5.1 (CHANGELOG section exists, uncommitted, untested): `padHealModifier`
  (on) - in the gamepad style `ApplyHold` lays a priority override of the frame `hold` on the key of
  `GAMEPADLEFTTARGETMODIFIER` (RIGHT with CVar `GamepadSwapTargetModifiers`; fallback PADLSHOULDER) that clicks
  `DeckHealLayer`; the modifier is a plain binding, so Blizzard's bar no longer opens while Deck Heal is on. The
  layer also binds the CTRL-/SHIFT-/ALT- variants of its eight keys, the HoT window's glyphs light with the layer
  (`ns.PadHealActive`), and `PlaceTitle` in hots.lua moves both health bars behind the glyph. `/orbs deckheal`
  prints what L runs and what A and D-pad up ran while the layer was last on (`GetBindingAction(key, true)`) -
  if those are not `CLICK DeckHealCast1/Pick1`, Blizzard's core set won the keys and another way is needed.
- **Deck test at the PC (2026-11-12, owner: "einen Testmodus, in dem ich auf dem PC die Steam-Deck-Sachen testen
  kann")**: `D.SetDeckTest(on)` / `D.DeckTestOn()` / `D.PrintDeckTest()` in the hub's core.lua, button "Test the
  Steam Deck here" on the Devices page, `/df decktest [on|off]`. On: `DeckUIForeverDB.deckTest = { device, style }`
  keeps the old values, the device override becomes "deck" and CVar `InputDeviceInterfaceStyle` becomes
  `Enum.InputDeviceInterfaceType.Gamepad` (what Blizzard's "Enable Gamepad UI" checkbox sets; there is no other
  setter), then `ReloadUI`; off puts both back. Modules ask `D.DeckTestOn()` for keyboard stand-ins: Deck Heal
  binds Tab as the layer's key (`ApplyHold`) and, while the layer is on, the arrow keys as the D-pad and 1-4 as
  A/X/Y/B (layer attribute `test`, `picktestN`/`casttestN`). Blizzard's own controller bars have no keyboard
  stand-in - a real pad at the PC drives them. **Untested in game**: whether the CVar switches the style on a PC
  without a pad and whether the style survives mouse and keyboard input.
- **Picks by role (2026-11-16, owner after his first instance on the Deck, "läuft gut": "nur L drücken der Tank,
  ohne Tank ich; L + Dpad links Heiler, oben rechts unten die DDs 1 2 3"; for 1.5.3, untested)**: `Assign` in
  padheal.lua reads `UnitGroupRolesAssigned` for player and party1-4 - home = first TANK, else player; left =
  first HEALER (none: the player when a tank exists, else the fourth other member); up/right/down = the others
  in token order, player first. `ApplyPicks` (out of combat, on GROUP_ROSTER_UPDATE / PLAYER_ROLES_ASSIGNED /
  `ApplyPadHeal`) writes `home` on the layer and `pickunit` on `DeckHealPick1-4`; the snippets start on `home`
  and go back to it. No roles at all = the old layout. `ns.PadHealGlyph(unit)` gives hots.lua's `UpdateHints`
  the D-pad picture per member while Deck Heal is on (none for the home member). `/orbs deckheal` prints home,
  each direction's member and role. A role change in a fight lands after it.
- **Second set, 2026-11-16 (owner: "mit L + R sollten weitere dazu kommen, das passiert aber nicht"; for 1.5.3,
  untested)**: the cause is not proven - the PC's saved settings had `padHealSecond = false` (the default), the
  Deck's file was not seen. Three changes: the key is renamed **`padHealR`, default on** (the old key's saved
  `false` is ignored); `BindAll` writes every key of the layer plain and under all seven modifier combinations
  into the snippets (L and R held may be two modifiers at once); `ReadSpells` fills what the player's own list
  leaves free from `ns.HotLayerSpells`. If L + R still does nothing on the Deck, `/orbs deckheal` says whether
  the switch key is set ("switch keys"), how often it switched and what buttons 5-8 cast.
- **Aiming at friends (2026-11-16, owner: "wenn man nur L oder R drückt und mit dem rechten Stick dreht auch
  Targets aufgeschaltet werden, aber nur wenn es nichts kaputt macht"; for 1.5.3, untested)**: Blizzard's target
  modifiers run `GamepadTargetLogicMixin:BeginTargeting/EndTargeting` (Blizzard_GamepadTargeting/TargetLogic.lua):
  `C_GamepadTargeting.SetFilter(Enum.GamepadTargetingFilters.Friendly|Hostile)` + `Enable()` while held,
  `Disable()` on release (returns targetAlreadySelected; a tap without a pick runs `TargetNearestFriend/Enemy`,
  CVars `GamepadTabFriendlyTargetAction`/`GamepadTabHostileTargetAction`). The right stick has no target binding
  of its own in the Lua (only camera zoom under the HUD modifier = both held) - how the engine picks is not in
  the source. The three calls carry no protected flag in GamepadTargetingDocumentation.lua. R alone is still
  Blizzard's; L clicks our layer, so `Aim(on)` in padheal.lua makes the calls from `LayerChanged` (`padHealAim`,
  on; gamepad style only; not while the hostile modifier is down; pcall). The tap is not copied.
  `/orbs deckheal` prints the count and a caught error. **If Forever blocks the calls from addon code in a
  fight, an "action blocked" error would be the sign - then the switch goes off by default.**
- **Mana line in the HoT window (2026-11-16, owner: "im HoTs eine kleine Mana-Anzeige einbauen"; for 1.5.3,
  untested)**: `hotMana` (on by default, owner the same day; also in `AS_PARTY`), checkbox "Mana bar" on the HoTs page. `c.mana`, a flat StatusBar
  `MANA_H` 2 high at the line's foot; `UpdateMana` shows it only where `UnitPowerMax(unit, Mana) > 0` (a secret
  maximum keeps the last answer, `c.hasMana`), not on pets; `PlaceTitle` steps the capsule and the name up while
  `c.manaOn`. Events UNIT_POWER_UPDATE / UNIT_MAXPOWER / UNIT_DISPLAYPOWER. Open: whether Forever hands out other
  members' mana in a fight at all, and whether 2 px is readable on the Deck.
- **HoT window in place of the party list (2026-11-16, owner: "als Option verheiraten ... HoTs etwas vergrößern und
  dafür Gruppe rausnehmen, denke auch an dispellable Debuffs"; for 1.5.3, untested)**: device key `hotAsParty`
  (off; `ns.HotAsParty()` in layout.lua = the key and `hotTracker`). hots.lua's `Opt` answers true for
  `hotHealth`, `hotDispel`, `hotStatus`, `hotRange` while it holds (`AS_PARTY`), `Size()` multiplies by
  `AS_PARTY_SIZE` 1.25; party.lua's header visibility is "hide" (`ns.ApplyPartyMerge`, out of combat; Blizzard's
  party frames stay disabled). `ns.ApplyHotAsParty` is the checkbox's callback (HoTs page, Window section);
  `SetHotTracker` re-applies the party list. The "others" and dispel icons were sized at creation: reload flag
  through `ApplyHotSize`. Open: whether the dispel container, made lazily, may be created in a fight in healer mode.
- **Cockpit, icon feedback, round (2026-11-16, owner picked ideas 1-3: "bau 1, 2 und 3"; for 1.5.3, untested)**,
  all in padheal.lua, keys `padHealCockpit`, `padHealFeedback`, `padHealRound` (all on). **Cockpit**: `Cockpit()`
  makes, the first time the bar paints, a `ns.PillBar` under the name and two engine aura containers on the bar
  (`bar.dispel`: one icon on `ns.HOT_DISPEL_FILTER`; `bar.hots`: three on `HELPFUL|PLAYER` with
  `ns.HotLayerIDs()` = every rank of the class's `LISTS`); `CockpitUnit` moves them to the picked token
  (`SetUnit`), the bar widens by `COCKPIT_W`. **Feedback**: a Cooldown frame per bar slot (`SlotCooldown`, the
  HoT window's `EntryCooldown` logic, only when `cdDirty`), `Feedback` every 0.2 s from the bar's OnUpdate -
  `C_Spell.IsSpellUsable` (grey), `C_Spell.IsSpellInRange(id, unit)` false (red). **Round**: `DeckHealRound`
  (SecureActionButton, type spell); `ApplyRound` (twice a second out of combat, and on REGEN_ENABLED) sets unit
  and spell to `ns.HotRoundNext()` (hots.lua: a dead member + the class's `Res` without `fight` - Rebirth is
  `fight` -, then a `BUFFS` entry without `round = false` that `BuffState` calls "missing"; Thorns and Shadow
  Protection are `round = false`); PLAYER_REGEN_DISABLED clears the spell; the layer's snippet binds
  `PADRSTICK` (attribute `roundkey`, "6" in the Deck test) to it only when `not PlayerInCombat()`. The tag above
  the bar (`PaintTag`) names the next cast. Open: whether `PADRSTICK` is a key the override catches on the
  Deck, whether `PlayerInCombat` exists in Forever's restricted environment (if not, the snippet errors on
  every L press - first thing to check), and the cockpit's look.
- **Vibration test (2026-11-16, owner: "bau den Testbefehl ein und dann überlegen wir uns wie wir das gut nutzen
  können")**: `/df vibrate [low|high|ltrigger|rtrigger] [0-1] [seconds]` (`D.TestVibration` in the hub's core.lua)
  calls retail's `C_GamePad.SetVibration(type, intensity)` and `StopVibration`, pcall'd, and prints whether the
  call exists, the active device and CVar `GamePadVibrationStrength`. **Unverified for Forever** - nothing uses
  vibration yet; planned uses (HoT warning, a new removable debuff) wait for the owner's Deck test.
- **Untested in game.** Three things only the game answers, in this order: does the key's down *and* up reach
  the handler (counts in `/orbs deckheal`; if no up, `padHealToggle`), may a secure handler set bindings in a
  fight in Forever (the probe's wrap-script test was inconclusive), and does a priority override binding beat
  Blizzard's gamepad action bar for the D-pad and face buttons. A new file and a Bindings.xml entry: the client
  needs a restart, not only a reload.

## The debuff window is removed, the enemy list carries the debuffs (2026-11-26, owner: "jetzt bauen wir Debuffs um, will das Fenster auch entfernen und mit dem Mobs-am-Kampf-beteiligt-Fenster verschmelzen"; unreleased, untested in game)

- **enemies.lua**: every row (plain frames on `nameplate1-40`, eight at most, engaged enemies only) gets
  `row.dots[i]` - `DotSlot`: a one-slot `CustomAuraContainer` in a fixed place (**no "missing" layer** - the
  dimmed icon with the red rim was taken out the same day, owner: "fehlende Debuffs nicht mehr anzeigen wird
  nicht mehr benoetigt"; an absent debuff is an empty place)
  (`HARMFUL|PLAYER`, `includeSpellIDs` = the entry's rank IDs, `ns.AuraIconButton`) - and `row.dotOthers`, an aura
  group of four excluding the list's IDs. Made lazily at run time (`ApplyDots`; the file loads before debuffs.lua).
  `DotUnit(row, unit)` from `Fill` points the containers at the row's token when the list shifts (`SetUnit`) or
  re-reads them when the token changed hands (`stale`, NAME_PLATE_UNIT_ADDED/REMOVED). `ApplyDots` re-reads the
  list on the spec events, sizes and places everything (device `dotScale`, capped at the row's 26 px), and is the
  callback of the switch. Keys `enemyDots` (on), `enemyDotsExclude` (on); `ns.EnemyDotsOn()` = `enemyList` and
  `enemyDots`. Nothing is secure here - the list is not clickable - so nothing waits for the end of a fight.
- **debuffs.lua is rewritten in place** (same name, same toc line): the round-icon pieces `ns.RoundIcon`,
  `ns.IconRim`, `ns.AuraIconButton` (partyheal.lua, padheal.lua, buffcheck.lua and enemies.lua use them), `LISTS`,
  `RankIDs`, `Rebuild`, `ns.DotRebuild`, `ns.DotEntries`, `ns.ApplyDotExclusion` (now on `ns.EnemyDotsOn()` and
  `enemyDotsExclude`), `ns.DotDebug` (`/orbs dots`: list, then `ns.EnemyDebug`, then `ns.DotCoverage`),
  `ns.DotCoverage` (= `D.CooldownReport`, the list against Blizzard's Cooldown Manager).
- Gone: `DeckOrbsDebuffs` and its mover "Debuffs", the capsule rows, the target and focus columns, the kept
  columns (every engaged enemy has a row instead), the icon mode switch, `dotAttach`/`dotAbove`, `dotNames`,
  `dotIdle`, `dotPreview`, `dotKeep`, **`dotManager` and `dotUnderManager`** (the owner had both on - the list
  cannot tell which row is the target in a fight, so it cannot leave the target's debuffs to the manager), the
  settings page `Debuffs` (config.lua's module and panel.lua's entries; `EnemyKey` takes the `dot*` and
  `enemyDots*` keys for "Reset this page"). `dotTracker` is only read for the one-time chat note
  (`dotWindowGone`). The hub's `D.CooldownManagerScan`/`Shows`/`Stamp` stay; only the coverage print uses them.
- **Limits against the window**: an enemy without a nameplate (nameplates off, out of nameplate range, a ninth
  enemy) has no row and no icons; no focus column; no bars. The last window file is `git show
  660c6f3:DeckUIForever_Orbs/debuffs.lua`.
- **Open, only the game answers**: whether a container on a `nameplateN` token is filled in a fight as the one
  on `target` was (the kept columns did this, never confirmed in game), and how the icons look beside the rows.

## The HoT window is removed (2026-11-26, owner: "loese die gemeinsame Logik heraus und entferne das HoT-Fenster"; unreleased, untested in game)

- **`hots.lua` is deleted, `heals.lua` replaces it in the toc** (same place, before partyheal.lua; a new file, so the
  client needs a restart). heals.lua is the part others stand on, cut out of hots.lua unchanged: `LISTS`, `BUFFS`,
  `CASTS`, `RankIDs`, `ns.HotTopRank`, `CustomList`, `Rebuild` (the `CASTS` always), `ns.ApplyHotExclusion` (only
  while `ns.PartyHealOn()`), `BuffState`, `Remaining`, `EntryCooldown`, the mana regeneration line (its box is a
  frame of UIParent and shows only once `ns.HotRegenAttach` was called), `ns.HotLayerSpells`, `ns.HotBuffEntries`,
  `ns.HotBuffState`, `ns.HOT_DISPEL_FILTER`, `ns.HotLayerIDs`, `ns.HotRoundNext`, `ns.HotRebuild`, `ns.HotEntries`,
  `ns.HotDebug` (`/orbs hots`: class, regen, lists, then `ns.PartyHealDebug`). **The `Hot` names and the `hot*` keys
  stay** - they are what padheal.lua, buffcheck.lua, partyheal.lua and saved settings use.
- Gone with the window: `DeckOrbsHots` and its mover "HoTs", the settings page `HoTs` (config.lua's module and
  panel.lua's `PAGE_GROUPS`, titles, parents, `PAGE_FRAMES`, `PAGE_RESET` - the `hot*` keys are `GroupKey` now, so
  "Reset this page" on Group takes them), `ns.HotAsParty`/`hotAsParty`, `ns.ApplyPartyMerge`, `ns.SetHotTracker`,
  `ns.ApplyHotLayout`/`Hints`/`Stranger`/`Buffs`/`Size`/`List`, `ns.HotLine`, `ns.HotBarSizes`, padheal.lua's
  `MakeRings`/`rings`. Dead keys (no default any more, old saved values ignored): `hotTracker` (only read for the
  one-time note), `hotHealer`, `hotHealth`, `hotMana`, `hotHeals`, `hotHealthBlock`, `hotStatus`, `hotRange`,
  `hotDispel`, `hotCastSlots`, `hotIdle`, `hotPreview`, `hotAcross`, `hotAsParty`, `hotHealthH`, `hotNameW`.
  Live keys, all on the Group page under "Healing": `partyHeal`, `hotPets`, `hotStranger`, `hotRaid`, `hotAllBuffs`,
  `hotRegen`, `hotExclude`, `hotPadHints`, `hotCustom` (the edit box, `ns.PartyHealSync`), `hotCooldown`, `hotWarn`,
  `hotWarnSound`, `hotWarnAt`, device `hotScale`.
- A user who had `hotTracker` on and not `partyHeal` gets one chat line at login (`hotWindowGone` remembers it) -
  nothing is switched for them, because the rows need `showParty`, which replaces Blizzard's party frames.
- **Everything below that says "hots.lua" or "the HoT window" is history**: the sections on the window's lines,
  healer mode, `Locked`, `Stack`, glyphs, `hotAsParty` describe code that no longer exists. The copy of the last
  hots.lua is in git (`git show feb132c:DeckUIForever_Orbs/hots.lua`, the 1.5.6 release).
- Checks run for the cut: every file parses, no `ns.` name is used without a definition in the module
  (`nsdefs.py` in the session's scratchpad), no top-level local of hots.lua is used in heals.lua without its
  declaration. **None of it ran in the game.**

## Party list as the healer's window (2026-11-26, owner: "ich will vom HoT-Fenster weg kommen und die Gruppe so umbauen, dass sie zum HoT-Fenster wird"; unreleased, untested in game)

- His complaint: two windows for one group, and information that came only after the fight. The cause of the
  second: with click to cast (`hotHealer`, on in his settings) the HoT window's lines are protected and laid out
  by our Lua, so `Locked()` held back new members, the role order, new slots and the target line until
  PLAYER_REGEN_ENABLED. The party rows are SecureGroupHeader buttons - the engine adds and sorts them in a fight.
- `partyHeal` (off, reload; Group page, "Healing"). `ns.PartyHealOn()` in layout.lua answers once per session
  (`ns.partyHealMode` = the key and `showParty`); `ns.HotAsParty()` is false while it holds.
- `DeckUIForever_Orbs/partyheal.lua` (after hots.lua in the toc - a new file, the client needs a restart): party.lua's
  `BuildRow` calls `ns.PartyHealStart()` before its aura icons and `ns.PartyHealRow(row)` at the end. Per row
  `row.DeckPartyHeal = { slots, casts, ring, glyph }`. A slot (plain frame, child of the row, fixed place after
  the row or under it with `partyAcross`): our icon, a one-slot `CustomAuraContainer` for a HoT, hots.lua's cure
  container, a "dead" icon lit by `SetAlphaFromBoolean(UnitIsDeadOrGhost)`. **The cast button is a child of the
  row itself with `useparent-unit`** (SecureTemplates.lua `SecureButton_GetModifiedAttribute`, read in the
  forever source) and is anchored to the row, never to the slot - a protected frame protects its parents and what
  it is anchored to. The containers follow the row's unit through the oUF element `DeckPartyHeal` (`Follow`:
  `SetUnit`) and on GROUP_ROSTER_UPDATE. `Paint` (0.2 s) sets only alpha and colour.
- `Precreate`: header attribute `startingIndex` set to `count - 4` and back to 1 while the header is visible and
  out of combat, so all five buttons exist before a fight; a row the header still makes in a fight gets its cast
  buttons after it (`pending`).
- hots.lua in this mode (`PartyMode()`): the factory returns before `MakeMovable`/`MakeLines`, `Update` and
  `SetHotTracker` return early, `Rebuild` always adds the `CASTS`, `ApplyHotSize` hands on to
  `ns.ApplyPartyHealSize`, `/orbs hots` prints `ns.PartyHealDebug`. New exports `ns.HotRebuild`, `ns.HotEntries`.
  padheal.lua: `ns.PadHealPicked()`, and `Refresh`/`ApplyPicks` call `ns.PartyHealRefresh`.
- party.lua: `AuraPoint` is forward-declared and now runs for every new row (it ran only from the layout before);
  the row's `HELPFUL|PLAYER` icons leave out the list's IDs; `ns.HealPrediction` on the row's health bar.
- **Slot groups** (same day, owner: "bau jetzt noch Pets und die Ziel-Zeile ein"): `NewGroup{anchor, owner, secure,
  size, place, unit, click, allow, setup}` with `Fill`/`Secure`/`FollowGroup`/`PaintGroup` for all three kinds; a
  slot keeps its entry's index, so the columns line up and a left-out entry is an empty place. **Pets**
  (`hotPets`, read once, `PetsOn`): `PetLine(row)` - a plain line under the row (name, 4 px health bar, hidden
  without a pet by `PaintPet`), slots at `PET_SCALE` 0.8 centred under the member's, no resurrection; the cast
  buttons are the row's children with `useparent-unit` + `unitsuffix = "pet"` (`SecureButton_GetModifiedUnit`
  maps party2pet to partypet2) and always stand - no macro condition can name a row's pet. The rows stand
  `ns.PartyHealPetGap()` further apart (party.lua's `RowGap()` in the header's yOffset, the holder, the test rows).
  **Target line** (`hotStranger`, on): `DeckOrbsPartyTarget`, a frame of UIParent anchored above
  `ns.partyHolder`, unit "target", state driver `[@target,help,nodead,noparty,noraid]`, transparent while the
  target is you (`SetAlphaFromBoolean(UnitIsUnit)`), built out of combat at the factory, scaled with the list
  (`ns.PartyHealScale`). Both switches sit under "Healing" on the Group page and need a reload.
- **Raid and mana regeneration** (same day, owner: "bau jetzt noch Raid und Manareg ein"): `ns.RaidHealOn()` =
  `partyHeal`, `hotRaid` (the HoT window's key, off in the owner's settings) and `showRaid`, read once. raid.lua's
  `BuildTile` ends with `ns.RaidHealTile(tile)`: one more slot group (`tile.DeckPartyHeal.group`, `tiles`), a line
  under the tile, `RaidSize()` = the tile's width shared by the entries, 8 to 16 px (a priest's ten entries give
  8 px at 96 - small; a wider tile helps). raid.lua's `VGap()` adds `ns.RaidHealGap()` to the vertical gap
  (`Offset`, yOffset in columns, columnSpacing in rows, the holder). `PrecreateRaid` runs the `startingIndex`
  step per visible header (five per group header, forty for the whole-raid header). The tile's own buff icons
  leave out the list's IDs. No pets, no glyphs, no Deck Heal in the raid. `Relayout` now resizes every group
  out of combat when the list's length changes (the raid's icon size depends on it); the raid width slider
  calls `ns.ApplyPartyHealSize`. **hotRegen**: hots.lua exports `ns.HotRegenAttach(anchor, x, y, scale)` (the
  box moves to UIParent) and `ns.HotRegenUpdate`; partyheal.lua's `PlaceRegen` hangs it above the party
  holder (above the target line), in a raid above `ns.raidHolder`, and `PaintAll` refreshes it.
- **Warning and cooldowns** (same day, owner: "bau jetzt noch Ablauf-Warnung und Abklingzeiten ein"): hots.lua
  exports `ns.HotRemaining` and `ns.HotEntryCooldown`. partyheal.lua: every slot has the pulse frame (`SetWarn`),
  `Warn(s, e, unit)` runs from `PaintGroup` for HoT slots on `hotWarn`/`hotWarnSound`/`hotWarnAt` (a secret time
  in a fight = no warning, as in the window); `ApplyCooldowns` over every group when `cdDirty`
  (SPELL_UPDATE_COOLDOWN, `Assign`, `Resize`, the switch through `ns.PartyHealCooldowns`), `StyleCooldown` as the
  window's, the resurrection's clock on `s.dead`. The four switches are repeated under "Healing" on the Group page.
- **Solo (same day, owner: "jetzt fehlen mir die Healtasten auf mir")**: the party header was hidden outside a
  group (`showSolo` false, `[group:party] show; hide`), so the player had no row and no icons - the HoT window had
  always listed "You". party.lua's `Visibility()` and `showSolo` now follow `ns.PartyHealOn()`: solo, one row of
  the player; in a raid the list still hides (the raid tiles take over, icons there only with `hotRaid`).
- **Deck Heal's keys on the row (same day, owner: "haeng die Zauber-Icons an die Gruppenzeile")**: `padHealRows`
  (on; Deck Heal page). padheal.lua exports `ns.PadHealKeys()` (unit, page, `spells`, `CASTS`, `SLOTS` while the
  layer is on) and `ns.PadHealSpellList()`; partyheal.lua's `PaintKeys` puts a face button's picture
  (`KeyPicture`, a plain child of the row, level +14) on the slot whose entry has the spell's name, on the picked
  row only. `ns.PartyHealShowsKeys()` is true while every spell of the layer has such a slot - padheal.lua's
  `Refresh` then keeps the bar hidden (the cockpit and the icon feedback go with it; the row has health, HoTs,
  cures, range and the cooldown clocks). The round's tag is a frame of UIParent now, still anchored to the bar's
  place. A spell of `padHealSpells` without a slot brings the bar back.
- **The gaps of the check (same day, owner: "schliesse alle Luecken 2 bis 5")**: (2) party.lua's `Visibility()` is
  `custom show` while `ns.RaidHealOn()` is false - in a raid the party header then lists the player's raid group
  (its `showParty` branch), the strip's driver drops `noraid` (`StripShown`), the mana line stays at the party
  holder. (3) `hotAllBuffs` on the rows: party.lua's aura group becomes `HELPFUL`, ten icons, container fourteen
  wide; read in `BuildRow`, reload; checkbox under "Healing". (4) `PetTarget(row)`: a secure target button of the
  row (`useparent-unit` + `unitsuffix`) over the pet's name, hidden side by side, made out of combat
  (`ns.PartyHealPetTargets` from `SecureAll`). (5) the hub's healer preset (panel.lua) sets `showParty`,
  `partyHeal`, `hotPets`, `hotStranger`, `buffCheck` instead of the HoT window's keys. Also fixed in the check:
  `ns.ApplyHotList` (the `hotCustom` box) calls `ns.PartyHealSync` in this mode.
  **Still open for removing the HoT window**: (1) it worked with Blizzard's party and raid frames, the rows need
  `showParty`; hots.lua's lists, ranks, `BuffState`, regen, `HotLayerSpells`, `HotRoundNext` serve partyheal.lua,
  padheal.lua and buffcheck.lua and must move to a file of their own first; nothing of partyheal.lua was seen in game.
- Not moved over: the cure-by-kind dimming only. Icon size is the device's `hotScale` (100% = 24 px here).
- **Open, only the game answers**: whether a child with `useparent-unit` casts on the row's unit in Forever,
  whether `SetUnit` on a container is allowed in a fight, whether the `startingIndex` step upsets oUF's header,
  whether making plain child frames of a protected row in a fight is allowed.

## What phase 3 changed against DeckUI's modules (2026-11-05; owner's first test the same day: "all good" after the two fixes below)

- **Spec**: `core.lua` is DeckUI's `core_mists.lua` (one button per talent group,
  `C_SpecializationInfo.SetActiveSpecGroup`, an equipment set per group). Forever has no spec inside a
  group, so a button shows the **class icon with the group's number** (`CLASS_ICON_TCOORDS` on the
  class circle sheet) instead of a spec icon. Page name "Talent groups".
- **Bags**: `ns.NumSlots(bag)` sizes the **keyring** (container -1) with `GetKeyRingSize`, as Blizzard's bag
  frame does - `GetContainerNumSlots(-1)` says 32; a "Keys" section in both views (`DeckUIForeverBagsDB.keyring`,
  on). No old-expansions filter (one expansion), no Mists item-button path. **The empty-slot background
  is drawn by hand** (file and texture coordinates of `ItemSlotBackgroundCombinedBagsTemplate`): the
  template is in Blizzard's 70532 source but not in the 70790 client (50 errors, owner 2026-11-05); the
  template is still tried first, through pcall. **The bank**: Forever keeps
  retail's `C_Bank` API over a Classic bank (`ShouldUsePlayerBagsInBank()` true): a tab is a bank bag
  slot (character 6-14, account 15-20), its bag item lives in the pseudo containers
  `Enum.BagIndex.Characterbanktab` (-2) / `Accountbanktab` (-3) at slot n. The tab icons in `bank.lua`
  show that bag, take a dropped bag (`C_Container.PickupContainerItem(pseudo, slot)`, what Blizzard's
  `BankItemButtonBagMixin` does) and carry its tooltip; "Buy tab" buys the next slot as before.
- **Quests**: no `delves.lua`, `hunt.lua`, `guide.lua`; `scenario.lua` lost the delve header, keystone and
  challenge-mode medals (no `C_ChallengeMode` in Forever); `tracking.lua` lost the Traveler's Log and the
  housing endeavors, and its achievements section is "Legacy challenges" (empty while the game rule
  `TrackAchievementsDisabled` holds). New `timers.lua`: Forever's classic quest timers from
  `C_QuestLog.GetQuestTimers()`, since Blizzard's `QuestTimerFrame` is a child of the hidden
  `ObjectiveTrackerFrame`. The kiosk path (`SetCanAddModules(false)`, `RemoveAllModules`) exists in
  Forever's manager; `ObjectiveTrackerFrame:GetModules` does not, which only the probe asked for.

## What phase 2 changed against DeckUI's modules (2026-11-05; owner's first test the same day passed after the EXP bar and debuff fixes)

- **Orbs**: `classpower_forever.lua` replaces `classpower_mists.lua` - rogues and cat druids have combo
  points, **on the target** (`GetComboPoints(unit, "target")`, as Blizzard's
  `Camelot/TargetBoundComboPointBar.lua`; oUF's Mists path listens to PLAYER_TARGET_CHANGED, the file adds
  COMBO_TARGET_CHANGED and force-updates every frame's ClassPower); the other seven classes show no dots.
  No `auras_mists.lua` (retail's AuraContainer is there). `debuffs.lua` keys its lists by **class token**
  with the Classic spells' base-rank IDs (matched by name, so higher ranks match too) - unverified guesses
  until `/orbs dots` says what the client knows; no poison rows (poisons are weapon enchants in Classic).
  Its spec events are `ACTIVE_TALENT_GROUP_CHANGED`, `PLAYER_TALENT_UPDATE`, `SPELLS_CHANGED`.
  The lists were read against Classic's spell IDs on 2026-11-05 (all base IDs right) and grew by Faerie
  Fire (Feral) 16857 (a name of its own), Stormstrike 17364, Fire Vulnerability 22959 (from Scorch 2948),
  Winter's Chill 12579 (talent 11180), Judgement of the Crusader 20188 (Seal 21082). Still to confirm
  with `/orbs dots` on a warlock, rogue or mage.
  **Countdown numbers**: Forever writes a Cooldown frame's countdown in a font far too big for a
  22 px status icon ("50m" filled the icon, owner 2026-11-05; retail picks a small one itself), so
  `ns.StyleCountdown(button)` in core.lua gives every aura icon's cooldown a font object of our own
  (`CreateFont`, 42% of the icon's width, min 7 px) - called from the aura styles in ffstyle.lua,
  layout.lua and party.lua. buffs.lua and raid.lua hide the numbers and need nothing. Owner saw it in
  game the same day: "much better".
  **Buff bar in combat**: `buffBarCombatKeep` (Buff bar page, "Keep the bar in combat", off by default)
  makes the bar ignore the combat limit and the combat hiding - owner's wish 2026-11-05, a low character's
  buffs are all long ones and the bar emptied in every fight. `Fighting(inCombat)` in buffs.lua is the
  one place that reads it. Untested in game.
  **An enemy's auras throw in combat** (`GetAuraDataByIndex`: "Auras cannot be accessed when secret while
  tainted", 1047 errors in the owner's first fight 2026-11-05): `Scan` in debuffs.lua pcalls the read, a
  throw marks the unit in `auraBlocked` (rows grey, not red) until PLAYER_REGEN_ENABLED. DeckUI's retail
  copy has the same hole - its debuff window was only ever tested in Mists. **The listed debuffs are then
  looked up by name** with `C_UnitAuras.GetAuraDataBySpellName(unit, name, "HARMFUL|PLAYER")` (`Lookup`):
  the one aura call without `RequiresUnitAuraAccess` in Forever's docs, it returns nil instead of throwing
  for a secret aura and may hand back secret times (`Left` keeps them out of the arithmetic, Paint draws a
  full bar). Whether a player's own DoT on an enemy stays readable in combat is Blizzard's per-spell
  flag - **and it is secret**: the owner's fight on 2026-11-05 gave "on target by name: no" for his own
  Shadow Word: Pain on a living target in combat. No Lua call of an addon reads a player's debuffs on an
  enemy in combat in Forever; only Blizzard's AuraContainer widgets (engine-filled, as on our FF target bar)
  and Blizzard's own Cooldown Manager show them. **So `debuffs.lua` was rebuilt on aura containers the
  same day** (owner's choice): every row is a `CustomAuraContainer` with one aura slot filtered to the
  debuff's spell IDs (the base ID plus every spellbook entry of that name, `RankIDs`), and the engine
  fills our pieces through `CustomAuraButtonSharedMixin` - `SetIcon`, `SetSpellName`, `SetDurationBar`
  (our PillBar, `StatusBarTimerDirection.RemainingTime`), `SetDurationText`, `SetApplicationCount`,
  `AddPandemicRegion` (a gold wash over the fill in the last 30%). A layer of ours underneath (same icon
  and name, empty capsule, red edge in a fight, dimmed out of it) shows while no button covers it. The
  "others" below the list are an aura group of four with `excludeSpellIDs`. Those pieces must be
  descendants of the engine's button and are laid out once at creation, so "Show the names" needs a
  reload; the bars stretch with the width. Nothing of ours reads an aura any more; `/orbs dots` prints
  the slot IDs. **A piece handed to the engine's button is forbidden to us afterwards**: `SetText` on
  the live name threw "forbidden object" when a row was reassigned (owner 2026-11-05), so the engine
  names every row (`SetSpellName`), and `Assign` touches only the static layer and the slot filter. **Tested in game 2026-11-05**: Shadow Word: Pain filled its capsule with the time, in and
  out of combat. The window lost its box, edges and tag the same day (owner: like the player frame) -
  only the unit's name in gold over the capsules.
  **`hots.lua` (2026-11-06, owner: "an overview in the same style for healers and HoTs", for 1.2.0; rebuilt
  around the party on 2026-11-07 for 1.3.0, owner: "Ziele nicht in unserer Party nur im Target, aber für alle
  Party-Ziele, auch mich, alle Daten in einem Fenster - welche HoTs und Buffs drauf sind", and made compact
  the same evening, owner: "viel kompakter, keine Balken sondern Kreise die sich schließen")**: debuffs.lua's
  container build with `HELPFUL|PLAYER` slots, but **a line per unit with round icons, no capsules** - lists
  `DRUID` 774 Rejuvenation, 8936 Regrowth; `PRIEST` 139 Renew, 17 Power Word: Shield (Classic has no other
  HoTs; the other classes get the buff icons alone). **One line per party token** (`PARTY` = player, party1-4,
  made once on that token, `members`, you first) shown while the token exists, and a **`stranger` line on
  `target`** shown while the target is friendly (`Friendly`) and its GUID matches none of the five (`InTable`;
  GUIDs, not `UnitIsUnit`, which may be secret in a fight). A line: the name (`NAME_W` 64, "You" for the
  player), one `SlotFrame` per list entry in a fixed place (so the heals line up across the members), the
  buff group after them. **A slot's engine button gets a Cooldown frame of ours** (`LiveButton`:
  `SetDurationCooldown`, the engine runs `SetCooldownFromDurationObject`; swipe texture `D.MASK` so the clock
  is a circle, `SetReverse(true)` as Blizzard's buff frame, countdown font `ns.CountdownFont`), the round
  icon (`Round`: a portrait-mask MaskTexture on the texture), the count on the cooldown frame and a gold
  disc behind the icon as the pandemic rim (`Rim`, `AddPandemicRegion`); every piece is anchored to the
  button before the hand-over, so the slots follow a size change live. Under it our static icon with a
  grey or red rim (`SetStatic`: red in a fight, dimmed with `hotIdle`, else hidden - the slot stays empty).
  Lines stack or go side by side (device `hotAcross`, `Stack`), the icon size is device `hotScale` as a
  percentage of `ICON` 22 (`Size`, `ns.ApplyHotSize`; the buff icons were sized by the engine at creation and
  follow at the next reload, `D.NeedReload`). `Update` runs every 0.25 s and on PLAYER_TARGET_CHANGED
  (`RefreshUnit(stranger)`), GROUP_ROSTER_UPDATE and PLAYER_ENTERING_WORLD (every member's containers
  re-read their token). The buff icons (`Others`, group "others", one unwrapped horizontal line sized for
  `MAX_ALL`) are `HELPFUL|PLAYER` with `maxDuration = 60` and 6 icons, or with `hotAllBuffs` `HELPFUL`, no cap,
  10 icons (`SetAuraGroupFilterString`/`SetAuraGroupMaxFrameCount`/`SetAuraGroupCandidateFilters` live,
  `ns.ApplyHotBuffs`); the list's IDs are excluded either way. The list's IDs leave the target frame's buff
  icons through **`ns.targetBuffs`** (layout.lua registers the orb's buff containers with their `base`
  filters, ffstyle.lua's `AuraRows` with `registerBuffs`; `Merged` adds our IDs to the base exclusions) -
  those icons show everyone's buffs, hence the `hotExclude` switch (on). Keys `hot*` (`hotTracker`,
  `hotAllBuffs`, `hotExclude`, `hotIdle`, `hotPreview`, device `hotScale`, `hotAcross`), movable "HoTs", page
  "HoTs" ("Your HoTs") under Orbs, `/orbs hots` prints every line. **Gone in 1.3.0**: `hotSelf`, `hotKeep`,
  `hotAttach`, `hotAbove`, `hotNames` (the focus column, the kept columns, the rows at the target frame, the
  capsules' names; old saved values are ignored). The 1.2.0 window (capsules; target, focus, "You" fallback)
  was seen in game on 2026-11-06; **the party lines were seen in game the same evening, 2026-11-07** (owner:
  "viel besser"; the first table with capsules and gaps had been "gefällt mir gar nicht").
  **The debuff window's icon mode (2026-11-07, owner: "das selbe mit den DoTs, aber optional, ich will die
  Balken auch behalten")**: `dotIcons` (off, `/reload`; config.lua compares against `loaded.dotIcons`). The
  round-icon pieces live in debuffs.lua since it loads before hots.lua: `ns.RoundIcon(tex)`, `ns.IconRim(parent,
  r, g, b, a)`, `ns.AuraIconButton(button, size)` (the engine button's icon, Cooldown, count and pandemic rim);
  hots.lua calls them. debuffs.lua reads the mode once in its factory (`icons`) and branches in `Row`
  (`IconRow`: a slot of `Size()` = `ICON_SIZE` 22 scaled by device `dotScale`), `SetStatic` (`SetStaticIcon`),
  `Others` (`IconOthers`: one unwrapped horizontal line of `MAX_ICONS` 8), `Finish` (`FinishIcons`: the name
  at the left, `NAME_W` 64, the slots after it, `attached` drops the name; the column is one line high and
  sets `c.width` itself), `ApplyDotWidth` (icon mode resizes the slots and flags a reload for the others' icons),
  `ApplyDotNames` (nothing), `Update` (the holder's width follows the lines) and the preview. Columns, focus,
  kept columns, attach, idle, keep: unchanged. **Untested in game.**
  **The HoT window's click to cast (2026-11-07, owner: "Healer-Modus, aber mit An und Aus")**: `hotHealer`
  (off, `/reload`, `loaded.hotHealer` in config.lua), read once in the factory (`healer`) before `MakeLines()`
  makes the six lines (they are no longer made at file load). With it every slot gets a
  `SecureActionButtonTemplate` over the engine's button (`SecureButton`: type spell, `unit` = the line's
  token, `spell` = the entry's name set in `Assign` out of combat, `pendingSpell` until then; `AnyDown` +
  `AnyUp`, the template picks one; our OnEnter shows `GameTooltip:SetSpellByID`), the name a target button
  (`c.target`), and each line a state driver (`[@partyN,exists] show; hide`, the stranger
  `[@target,help,nodead,noparty] show; hide` - solo, targeting yourself shows you twice; the restricted
  environment cannot compare units). **A secure child protects its parents**: slot, line and holder may not
  be moved, sized, shown or hidden by us in combat, so `Locked()` (`healer and InCombatLockdown()`) returns
  early from `Finish`, `Stack`, `SlotFrame` (no new slot in a fight; `FillLine` breaks) and the holder's
  Show; `ApplyHotSize` and the tracker's Hide go through `ns.OutOfCombat`; `FillLine`/`Update` never call
  Show/Hide on a line in this mode, and `ShowPreview` only shows the holder. `Stack(count, extra)` now gives
  every member a fixed row (party tokens are contiguous) and the stranger row `count`, in both modes. The
  static layer always shows in this mode (`SetStatic`). PLAYER_REGEN_ENABLED runs `Update`, which lays out
  what the fight left. **Untested in game.**
  **The rows follow the game's group order (2026-11-08, owner: "die HoT-Liste an die Gruppe anpassen ... ich bin
  an erster Stelle, ich will in meiner Gruppenstelle sein", asked which order and picked "Raidgruppe")**: `Rows()`
  gives the present members rows 0..count-1 - in a raid sorted by `UnitInRaid(token)` (the raid index; Blizzard's
  `CompactRaidGroup_UpdateUnits` fills a raid group's five frames in `GetRaidRosterInfo` order, so the player
  sits at their place in their raid group, and in a raid party1-4 are that group's other members), in a party
  by token (you first, party1-4 - `CRFSort_Group` puts the player first too; the game has no join position for
  you in a party) - the gone ones from row `count` on, where the stranger also sits; `Stack` places by `Rows()`
  (`c.row`). `UnitInRaid` is `SecretWhenUnitIdentityRestricted`: a secret keeps the last order (`lastRows`). In
  the healer mode `Stack` still runs out of combat only, so a roster change mid-fight sorts after the fight.
  `/orbs hots` prints "order: raid group/you first" and each line's row and raid index; the window switch's
  tooltip in config.lua says the order. No option. **Untested in game.**
  **The target line is an option (2026-11-08, owner's screenshot: "komischerweise wurde immer ein 6ter in der
  Gruppe angezeigt obwohl kein NPC in der Nähe war" - the sixth line was "Thom Filch", an NPC he had targeted;
  a target stays at any distance)**: `hotStranger` (on, layout.lua default; `StrangerWanted`). Off,
  `StrangerOn` is false, and in the healer mode `ns.ApplyHotStranger` (through `ns.OutOfCombat`) unregisters
  the line's state driver (`STRANGER_SHOWN`) and hides it; on again, it registers the driver. `Line` registers
  it only when the key is on. `/orbs hots` prints "target line on/off". **Untested in game.**
  **Controller glyphs (2026-11-07, owner: "in die native Controller-Steuerung einbinden, als Option")**: read in
  the `forever` source - `Blizzard_GamepadTargeting` (GroupTargeting.lua: `GroupTargeting:StartTargeting(container)`
  runs SmartNavigation over frames with a `.unit` and clicks the chosen one; RaidTargetDPAD.lua starts it on
  `CompactPartyFrame`/`CompactRaidFrameContainer`), `Blizzard_GamepadActionBars/TargetActionBars/
  FriendlyTargetingActionBar.lua` (friendly target modifier held: D-pad top/right/bottom/left = `party1-4` as
  secure target buttons when CVar `GamepadUsePartyTargeting`, else SmartNavigation over the raid frames; face
  bottom = player, left = pet, right = targettarget, top = raid marker), `Blizzard_Gamepad/Utility/Bindings/
  HoldBindings.lua` (`GamepadMode.RegisterTargetModifierStateChanged(cb, owner)`, `GamepadMode.IsTargetingModifierDown
  (GamepadTargetingState.FRIENDLY)`), SmartNavigation.lua/SecureHelper.lua (addon frames only out of combat, and
  a registered window counts as open - `RaidTargetingFreeSelection:CanUseFocusButton` needs
  `GetShownFrameCount() == 0`). **So the HoT window never registers with the window manager**; `hotPadHints`
  (on) only draws Blizzard's key pictures (`InputIconTextureFrameTemplate`, `SetInputKey`; keys from the
  legend's globals `GAMEPAD_DPAD_TOP` etc., fallback binding names) before the names (`Glyph`, `PlaceTitle`
  shifts the title), alpha 0.4, 1 while the modifier is held (`UpdateHints`, every Update and from the modifier
  callback), 0 outside the gamepad style, in a raid or with the CVar off (`HintsOn`). Alpha only, never
  Show/Hide: the lines may be protected (healer mode). Event INPUT_DEVICE_INTERFACE_TRANSITION is registered
  for the style switch. **Untested in game** (needs the Deck in the gamepad style).
  **The extensions of 2026-11-10 (owner: "den HoT-Monitor erweitern, aber alles immer als Option"; picked from a
  list, plus "alle Healerspells und Buffs, die ich casten kann, solange diese nicht auf dem Spieler sind")**: twelve
  keys, all off, hots.lua's header lists them. Entries now carry a `kind`: `hot` (the engine's slot, as before),
  `buff` (`hotBuffSlots`, table `BUFFS` priest/druid/mage with the group versions under `also`: our static icon
  shows only while `BuffMissing` says so - `GetAuraDataBySpellName(unit, name, "HELPFUL")`, the truth out of a
  fight; in a fight only a hit counts and the last answer stands; never for the dead, the invisible or a targeted
  NPC, nor ever on a pet line - a pet is an invalid target for them in Forever (owner's test; `C_Spell.IsSpellInRange`
  answering nil was tried as the test and did not catch it); paladin blessings are left out on purpose), `cast` (`hotCastSlots`, table `CASTS`, only with `hotHealer`: a
  plain button; **`need`** since the same day, owner: "Debuff-Knöpfe nur wenn man wirklich etwas debuffen kann
  und Resurrect nur bei Toten" - `need = "cure"`: `CureFrame`, a one-slot container on `DISPEL_FILTER` whose
  engine button carries our spell icon, so it shows in a fight too; out of a fight `DebuffTypes`
  (`GetAuraDataByIndex`, `dispelName`) hides a cure for another kind by alpha; the secure button under it still
  takes a click. `need = "dead"`: `DeadOnly`, a visibility state driver `[@unit,dead]` on the secure button, which
  carries the icon itself; that slot keeps full alpha on a dead line). `hotCustom` (a string, names or IDs between commas, edit box on the page, `CustomList`) adds
  `hot` entries; `ns.ApplyHotList` rebuilds. A slot's container is hidden for the non-hot kinds (`Assign`).
  `hotRegen` (same day, owner: "meine aktuelle Manareg ... als Option im HoTs-Fenster"): a text above the holder,
  no row of it (`UpdateRegen` in `Update`) - `GetManaRegen()` times five as MP5, the rate that holds now and the
  other in grey; the five-second rule is our own clock (`lastSpend`, UNIT_SPELLCAST_SUCCEEDED on a frame of its
  own, `SpendsMana` via `C_Spell.GetSpellPowerCost`; fixed the same day after the owner's fight left the line stuck at
  "in 5 s" - a secret cost had counted as a spend, wand shots too: now a drop of readable mana on UNIT_POWER_UPDATE
  decides, else the cast by its cost as last read out of a fight (`costKnown`), never Shoot/Auto Shot/Attack, and
  an unknown cost or a secret spell ID is no spend); a secret rate keeps the last text; `/orbs hots` prints the
  raw values. Untested: whether Forever's `GetManaRegen` gives both rates and stays readable in a fight.
  `hotCooldown` (same day, owner: "bei Spells ein CD-Timer, wenn gebraucht"): a Cooldown frame of ours per slot
  (`SlotCooldown`/`StyleCooldown`), fed as LibActionButton's retail path - `C_Spell.GetSpellCooldown(name)` for
  `isActive`/`isOnGCD` (no GCD), `C_Spell.GetSpellCooldownDuration` into `SetCooldownFromDurationObject`
  (`EntryCooldown`, asked once per spell in `ApplyCooldowns`); `cdDirty` (SPELL_UPDATE_COOLDOWN, `Assign`, size,
  the switch) makes `Update` apply. Cast slots: sweep and time in the middle; hot slots: a small number on the
  top edge, no sweep; a resurrection's clock is parented to its secure button; none for cures and buffs. Untested.
  Per line: `hotHealth` (in the FF look since the same day, owner: "in FFO-Stil" - `ns.PillBar`, a capsule `HEALTH_H` 5
  high under the name, which `PlaceTitle` lifts by `HEALTH_LIFT` while `c.lifted`; `hotHealthBlock` brings back the flat bar behind the whole name, `c.healthBlock`, both are made
  and `UpdateHealth` shows one; fed secrets and all, UNIT_HEALTH updates the bar alone; the
  name moved onto a child frame above it), `hotStatus` (`Status`: words on a frame above the slots, slots at alpha
  0.25), `hotRange` (`UnitInRange` into `SetAlphaFromBoolean`, not for you or the target line; pets too since the same day, and a readable `checked == false` keeps the line lit), `hotDispel`
  (`Dispels`: an aura group of two with raid.lua's dispel filter between name and slots, `DispelWidth` in
  `LineWidth`). `hotPets` and `hotRaid` are read at the factory (`petsOn`, `raidOn`, reload): lines `pet`,
  `partypet1-4`, each in the row under its owner (`pets[i]` is `members[i]`'s; `Stack`), the whole line scaled to
  `PET_SCALE` 0.8 (`SetScale` in `Line`; `Stack`'s `Put` works in holder pixels and divides a pet's offsets by
  the scale), stepped in by `PET_SHIFT` and the name pale blue (`PET`), owner: "klar zum Hunter oder Hexer
  zuordnen", "kleiner und leicht versetzt"; `Finish`'s `At` keeps a pet's slots centred in the members' columns all the same; `raid1-40` with `RaidMode()` (option and `IsInRaid`) - `Stack` then lays a
  column per raid group in use (`GetRaidRosterInfo`, a secret freezes the table), four to a band, no "others"
  icons, the party lines hide (`[group:raid] hide;` in their healer-mode drivers, the target line's driver gets
  `noraid`), `InTable` asks `UnitInRaid("target")`. `hotWarn`/`hotWarnSound`/`hotWarnAt`: `Remaining` reads the
  HoT by name each tick, a red pulse frame per slot (`SetWarn`) and one sound a second at most - where the times
  are secret in a fight nothing happens. `/orbs hots` prints the switches and every slot with its kind.
  **All untested in game**; first things to see: whether the times and a friend's buffs are readable in a fight,
  and whether Forever knows `RaidPlayerDispellable`.
  **The unlock preview is an option since 2026-11-06** (owner: "take the HoT and DoT preview out, as an
  option"): `dotPreview` / `hotPreview` (off) decide whether `ShowPreview` fills the three sample rows;
  off, the holder shows as an empty box three rows high so the Move overlay has something to drag.
  **The empty capsules out of combat are an option since 2026-11-06 too** (owner's screenshot: "turn this
  off, as an option"): `dotIdle` / `hotIdle` (off) - `SetStatic` hides the static layer's pieces out of a
  fight unless asked for (or forced by the preview), and a column's title (`Title`) shows only when
  `Running(c)` finds one of the list on the unit by name (`C_UnitAuras.GetAuraDataBySpellName`, out of a
  fight nothing is secret; pcall, a secret or a throw counts as none). In a fight the red missing
  capsules always show. **Never put a script on the engine's button, not even a HookScript**: the
  first build tracked OnShow/OnHide on it, and the engine's `SetShown` with a secret then threw
  "Cannot be called with secrets due to existing script handlers" inside `AddAuraSlot` for every row
  (1514 errors, owner 2026-11-06), so no row was ever made and both windows stayed empty. `/orbs dots`
  and `/orbs hots` print "running by name" and whether the title is shown.
  **Kept columns (2026-11-06, owner: "keep the DoTs and HoTs on targets when I switch targets")**:
  `dotKeep` (on; hots.lua had `hotKeep` until the party table of 1.3.0 made it moot). A left unit needs a
  unit token of its own for the containers: debuffs.lua takes `nameplate1-40` (`TOKENS`, `TokenFor(guid)`
  each tick). `Update` notes the target column's GUID (`lastGUID`) and whether the lookup ever saw one of
  the list on it (`lastRunning`); on a change `Keep` makes a column (pooled, `allKept`, focus width,
  newest first, at most `MAX_KEEP` 4) when that or a cast of ours on it (`UNIT_SPELLCAST_SUCCEEDED`
  for `player`, IDs in `allIDs`, `castOn[guid]`) says it carries one. `UpdateKept` fills each with
  `FillColumn(column, token)` (`SetColumnUnit`), drops it without a token,
  dead, out of a fight with nothing running (the lookup, a second after a cast) or `KEEP` 30 s after
  the last cast or sighting, and stacks them under the target column (`GAP`); the holder's height is
  the stack. Window only (`attached` drops them); `SetDotTracker(false)` drops all. `/orbs dots` lists
  them. **In a fight an enemy's GUID is secret** (owner 2026-11-08, 1.3.0: `UnitGUID("target")` came back
  secret - 239 errors: a secret as `castOn`'s key, in `k.guid == guid` and in `guid ~= lastGUID`), so
  every GUID goes through `GUID(unit)` (`Ask(UnitGUID)`, nil when secret; debuffs.lua and hots.lua each
  have one) and `CastOn` drops a secret: a secret unit is unknown - no kept column for it, no match on a
  nameplate (`TokenFor`), the hots stranger line stays off while its GUID is secret. So the kept columns
  work out of a fight and wherever the game shows the GUIDs; whether a hostile target's GUID is secret in
  every fight or only for some units is **to be seen in game**.
  **The XIV EXP bar fades Blizzard's `Main/SecondaryStatusTrackingBarContainer`, never parks them**
  (`FadeStatusBars` in ffstyle.lua): a container asks `GetParent()` for its manager, and under a parent
  of ours Edit Mode failed on entering (`CheckForLayoutChange` nil, owner's first test 2026-11-05). The
  same code is in retail - DeckUI's `ffstyle.lua` still parks them. A SetAlpha hook alone was not
  enough: Blizzard shows the container through `FadeInAnimation` (alpha 0 -> 1), which bypasses the
  hook, so both bars were on screen - the three alpha animations are set to run from 0 to 0.
- **Map**: retail's `PIECES`; `MinimapCluster.InstanceDifficulty` is nil in Forever (skipped), the
  day/night `MinimapCluster.DielFrame` is placed as a hover piece, `MinimapCompassTextureUnderlay`
  (the rotating map's second ring) goes to alpha 0, and a post-hook on `MinimapCluster.UpdateMinimapConfig`
  re-applies our mask and ring after Camelot's handler puts Blizzard's back on a rotateMinimap change.
  World map: retail's restyle, scale and CVars all on.
- **Nav**: `ns.ST`/`ns.UW`/`ns.NAV` are C_SuperTrack/C_Map/C_Navigation outright, no `nav_mists.lua`, no
  Ctrl-click handler of ours on the map (Blizzard's pin and USER_WAYPOINT_UPDATED do it).
- **Tooltip**: no spec name on players (item level alone, `AddLine`), no delve chest line and no
  `chestKeys` key, `repdata.lua` is retail's table (it holds the Classic-era reputation spells); the
  knowledge line stays guarded for professions that have no trees.

## What phase 1 changed against DeckUI's hub (so it is not "fixed" back)

- `core.lua`: `D.IsForever` as a guard only (named constant, never the number 18); `D.CharSpecKey`
  returns the **talent group** (1 before dual talents) where DeckUI returned the spec ID -
  `actionbars.lua` and `editmode.lua` key their per-device copies on it and listen to
  `ACTIVE_TALENT_GROUP_CHANGED` alone. `D.ModuleExists(key)` (`C_AddOns.DoesAddOnExist`) keeps the
  hub quiet about modules not ported yet. DEFAULTS lost the keys of the files left out.
- `actionbars.lua`: no assistant slot (`C_ActionBar.IsAssistedCombatAction` is in the exe, but
  `InterfaceOverrides.HasAssistedCombat()` is false in Forever), no Mists spellbook path.
- `editmode.lua`: Forever's Edit Mode keeps **layouts per interface style** (keyboard/mouse or
  gamepad, `layoutInfo.layouts[i].interfaceStyle`, nil = keyboard; EditModeManager.lua 887-900,
  1359-1387). `IndexOf` only finds a layout of the active style, so a saved name of the other style
  counts as missing and the active one is learned instead. Revisit with the Cross decision.
- `mainmenu.lua`: Camelot's micro buttons (`Blizzard_MicroMenu/Camelot/MicroMenuContainerOverrides.lua`):
  Spellbook and Talent are two buttons again, **LegacyMicroButton** stands where achievements were.
  `EJMicroButton` and `HousingMicroButton` are created, shown, yet never put into the menu (game rules),
  so they are left out of the row - `Available()` asks IsShown and would list them. No Mists
  direct-click path, no quest book bubble.
- `/df build` reads our interface number with `C_AddOns.GetAddOnInterfaceVersion`: `GetAddOnMetadata`
  hands out no `Interface` field in Forever (owner's test 2026-11-05).
- `panel.lua`: the Windows page keeps only the damage meter style; Cross's frames lose the assist
  indicator; the module descriptions name Forever's content.
- Left out of the toc: `talkinghead.lua`, `questbook.lua`, `meter.lua`, `lfgqueue.lua`. **Forever has no
  dungeon queue** (checked 2026-11-05): `Blizzard_GroupFinder`'s `PVEFrame.lua` loads for wrath, cata,
  mists and mainline but not camelot; the LFD micro button opens `Blizzard_GroupFinder_VanillaStyle`
  (`LFGParentFrame`, a listing browser on `C_LFGList`, Classic Era's tool). `GetLFGQueueStats` exists as
  an API without a finder behind it, `QueueStatusButton` exists for battleground queues. So DeckUI's
  queue window has nothing to show. **In its place `lfglisting.lua`** (owner 2026-11-05: "a window with
  the time and what it has found"): shown while `C_LFGList.HasActiveEntryInfo()`, the activity names
  (`GetActiveEntryInfo().activityIDs` -> `GetActivityInfoTable`, `maxNumPlayers` as the group's size),
  a clock of ours from the entry's first appearance (the entry carries no age), the offered roles from
  `C_LFGListRoles.GetRoles()` and the party's roles from `UnitGroupRolesAssigned` (the tool assigns
  them, `PLAYER_ROLES_ASSIGNED`). `listingWindow`, Windows page, movable "Group listing"
  (`PAGE_FRAMES.Windows`). Blizzard's eye stays. Untested in game.
- **The Mists helpers are in since 2026-11-05 (for 1.1.0)**: `mail.lua` and `restock.lua` unchanged but
  for the names (Forever's mail frame is retail's `Blizzard_MailFrame` with `OpenAllMail`; the merchant
  API is retail's). `charpanel.lua` lost Mists' gems and belt buckle (Classic has no sockets) and checks
  Classic's enchant slots: head, shoulders, back, chest, wrists, hands, legs, feet, main hand, an
  off-hand weapon or shield (`C_Item.GetItemInfoInstant` class/subclass, a held frill takes none), a bow,
  crossbow or gun in the ranged slot; rings never. Slot buttons are Camelot's `PaperDollFrame.xml`
  (`CharacterHeadSlot` ... `CharacterRangedSlot`, `CharacterAmmoSlot` ignored); the summary line sits
  6 px under `CharacterFrame`, whose tabs are at the side (`ModeTabs`). Options: `charPanel` on the
  Windows page, `restock` and `mailHelper` on Loot and merchant; all off by default. Untested in game.
- Kept as they were, with their feature checks: `merchant.lua` (falls back to selling one by one
  without `C_MerchantFrame.SellAllJunkItems`), `reputation.lua`, `lootroll.lua`.

## Questing (2026-11-07, owner: "ein Modul um das Questen zu erleichtern", then the level range on the map and "ein
## Kompendium aller Quests nach Gebieten, Klassen, Questreihen, abgeschlossen oder nicht, wo annehmen, Voraussetzungen")

- `DeckUIForever_Questing`, LoadOnDemand, `DeckUIForeverQuestingDB`, page "Questing" under World, off by default.
  `core.lua`: DEFAULTS, `ns.Paused()` (held pause key `pauseKey` shift|ctrl|alt|none - Forever maps Shift to LT and
  Ctrl to LB on the Deck - or `/questing pause`), the NPC ignore list `ignoredNPCs` (data, kept on Defaults;
  `/questing ignore` at the NPC), `ns.On(event, fn)` one shared event frame, `/questing` (pause, ignore, ignored,
  forget, track, debug, else the page), `/compendium`, `D.PrintQuesting` for `/df questing`, `D.compendiumToggle`
  for the hub binding `DECKUIFOREVER_COMPENDIUM`.
- `dialog.lua`: GOSSIP_SHOW / QUEST_GREETING (finished quests first via `C_GossipInfo.SelectActiveQuest(questID)`
  / `SelectActiveQuest(i)`, then one quest to take, then a single plain-talk option - icon 132053, not
  `selectOptionWhenOnlyOption` - when the NPC has no quests), QUEST_DETAIL (`AcceptQuest`; a player as `questnpc`
  is a shared quest, `acceptShared`; a start item or `QuestGetAutoAccept` is left to Blizzard's pop-up),
  QUEST_PROGRESS (`CompleteQuest` when `IsQuestCompletable`), QUEST_COMPLETE (`GetQuestReward(1)` with at most one
  choice), QUEST_ACCEPT_CONFIRM (`ConfirmAcceptQuest`), QUEST_ACCEPTED (`QuestUtil.ShareQuest` with `autoShare`).
  `shouldRun` goes false for the rest of a conversation once the pause key or the ignore list said no, and comes
  back 0.5 s after every quest/gossip panel is hidden (Questie's AutoQuesting pattern). **Stands down** when
  QuickQuest or Immersion is loaded or Questie's profile has `autoAccept.enabled`/`autocomplete` on
  (`ns.OtherHelper`). Read against the forever branch of Gethe/wow-ui-source: Camelot loads
  `Blizzard_UIPanels_Game/Mainline/QuestFrame.lua`, `QuestInfo.lua`, `GossipFrame.lua` (their own gamepad bindings,
  A = accept/complete); nothing of them is hooked.
- `rewards.lua`: QUEST_COMPLETE with 2+ choices - `GetQuestItemLink("choice", i)`, `C_Item.GetItemInfo` (sell price,
  equipLoc, class/subclass), `C_Item.GetDetailedItemLevelInfo`; an upgrade is usable, for a slot in `SLOTS`, of the
  class's armour kind at its level (`BestArmor`: cloth casters, leather druid/rogue, hunter/shaman mail from 40,
  warrior/paladin plate from 40; misc armour always, shields warrior/paladin/shaman) and above the lowest worn item
  level in those slots (or the slot is empty). Marks are frames of ours parented to Blizzard's
  `rewardsFrame.RewardButtons` with `type == "choice"` and `GetID()` = choice index: coin (UI-GoldIcon) on the
  priciest, arrow (atlas `bags-greenarrow`, fallback UI-MicroStream-Green) on an upgrade, the price in the corner.
  Not-yet-loaded items redraw through `Item:ContinueOnItemLoad` and QUEST_ITEM_UPDATE. `rewardAuto` (off): with
  everything loaded and no arrow, `GetQuestReward(best)` 0.2 s later, only if `ns.DialogAllowed()`.
- `zone.lua`: `ns.TrackZone(byHand)` on ZONE_CHANGED_NEW_AREA (+1 s), PLAYER_ENTERING_WORLD (+3 s) and a
  QUEST_POI_UPDATE shortly after: quests of the log in `C_QuestLog.GetQuestsOnMap(mapID)` get `AddQuestWatch`, the
  others `RemoveQuestWatch` with `zoneUntrack` (never the super-tracked one). `D.DecorateQuestTitle(questID, title)`
  - "[12+] Title" in `GetQuestDifficultyColor` - which **DeckUIForever_Quests/quests.lua asks for in `QuestEntry`**
  (the one line changed there); `ns.RedrawTracker` is `C_QuestLog.SortQuestWatches` (fires the watch event).
  Blizzard's tracker and the quest log's list are not touched (a hook on the map runs tainted into its pins).
- `questitem.lua`: `DeckQuestingItem`, a `SecureActionButtonTemplate` of type item, attribute set out of combat
  only (`pending` until PLAYER_REGEN_ENABLED); the pick is the super-tracked quest's item, else the nearest tracked
  quest's (`GetDistanceSqToQuest`), else the nearest in the log (`GetQuestLogSpecialItemInfo`, complete quests only
  with showWhenComplete). Icon, count, `GetQuestLogSpecialItemCooldown`, key text from
  `GetBindingKey("CLICK DeckQuestingItem:LeftButton")` - **the hub's Bindings.xml declares that CLICK binding** and
  core.lua names it (`BINDING_NAME_CLICK DeckQuestingItem:LeftButton`), so the key exists before the module loads.
  Movable "Quest item" (shows a question mark while unlocked), device `itemScale`.
- `questdata.lua` (`ns.Data`): the source. **Questie's Forever build** (Questie/Questie, `Questie_Forever.toc`,
  Interface 16001, read 2026-11-07) keeps its data in the separate `QuestieDB` addon (`LibQuestieDB`) and binds it in
  `Database/QuestieDB.lua`: `QuestieDB.QueryQuest(id, keys)` returns the fields packed in key order,
  `QuestieDB.QuestPointers` is every quest id, `QueryNPC`/`QueryObject` give `name`, `spawns` ({[areaId] = {{x,y}}}),
  `zoneID`; `ZoneDB:GetUiMapIdByAreaId`/`GetAreaIdByUiMapId`; `QuestiePlayer.HasRequiredRace/Class`;
  `QuestieDB.IsDoableVerbose(id, false, true, true)` returns brief text, bool, `DoableStates` code (mapped to our
  states done/log/available/locked/blocked/foreign in `Data.State`); `QuestieJourney.zoneMap` / `.zones` are the
  Journey's groups by zoneOrSort (areaId, or Questie's negative sort keys: -1 Epic, -344 Legendary, classes,
  professions, events) already filtered to the player's race and class, built from `l10n.zoneCategoryLookup`
  (1 EK, 2 Kalimdor, 8 Zephras Isle, 9 Dungeons, 10 Battlegrounds, 11 Class, 12 Professions, 13 Events). Everything
  is reached through `QuestieLoader:ImportModule` and pcall'd; the module waits for `Questie.started` (polled once a
  second, two minutes at most) and goes without Questie otherwise (`Data.MapQuestLines` on `C_QuestLine`,
  `GetAllCompletedQuestIDs`). Completion is always the game's `C_QuestLog.IsQuestFlaggedCompleted`. **No Questie
  data is copied into the package** (GPL against our MIT); Questie is an OptionalDep.
- `chains.lua` (`ns.Chains`): links from `nextQuestInChain`, `preQuestSingle` (each) and `preQuestGroup`, read 300
  quests per frame (`C_Timer.NewTicker(0)`), components joined and ordered (Kahn, ties by level), length = longest
  path; long = 5+ steps, epic = Questie's Epic/Legendary sort or 4+ steps reaching level 50 with an elite/dungeon/raid
  tag or a class restriction. Built when the compendium first opens with Questie.
- `compendium.lua`: `DeckCompendiumWindow` 840x540, three panes (tree / list by state / details with waypoint
  buttons via `C_Map.SetUserWaypoint` + `C_SuperTrack.SetSuperTrackedUserWaypoint`), pooled row buttons, search
  box (name substring over every quest, first 300), filters `hideDone`/`onlyMine`, opens on the player's zone,
  movable "Compendium", device `scale`, `D.GamepadWindow` with its close button. **Untested in game**, and never
  seen with Questie's Forever build live - the first run should be `/compendium` with Questie installed and
  `/df questing`.
- Hub: `Questing` in `MODULE_ADDONS`/`MODULE_ORDER`/`MODULE_TITLES`/`MODULE_OFF_BY_DEFAULT`, World group,
  `PAGE_FRAMES.Questing` ("Quest item", "Compendium"), `PAGE_RESET.Questing` keeps `ignoredNPCs`, description,
  `/df questing`, two bindings, `release-common.ps1`.
- **Map, the same day**: "Level range at zone names" (`zoneLevels`, on) - `ns.ZoneLevels(mapID)` on
  `C_Map.GetMapLevels` in Map's core.lua with an empty `ZONE_LEVEL_FALLBACK` by mapID for Forever zones the game
  gives no range for, after the last NavBar crumb of the world map (worldmap.lua, in the `NavBar_CheckLength` hook
  and `WorldMapFrame.OnMapChanged`) and after our minimap zone text (minimap.lua), coloured with
  `GetQuestDifficultyColor`. The hover label over a zone on a continent map shows the range already: Blizzard's
  `AreaLabelDataProvider` does that itself in Forever. Untested in game.
- **Our own quest data (2026-11-07, owner: "ich möchte nicht abhängig sein")**: `questdata.lua` is a layer over
  three sources - the game, our own data, Questie - and the window never knows which. `data_forever.lua` defines
  the shape (`ns.SHIPPED`: `quests[id] = { n, l, r, t, m, g, f, p, x, c, o, d }`, `npcs[id] = { n, m, x, y }`,
  `lines[id] = { n, m, q }`; givers as keys `n<npc>`, `i<item>`, `s<map>:<x>:<y>`) and ships the owner's record for a
  release: copy the tables of `DeckUIForeverQuestDataDB` (account-wide SavedVariables, second entry in the toc) from
  `WTF\Account\<account>\SavedVariables\DeckUIForever_Questing.lua` in there. `record.lua` (`ns.Own`: Quest/Touch,
  NPC/TouchNPC, Line/Lines, All, Link, HarvestLines, Stats) writes at GOSSIP_SHOW and QUEST_GREETING (every quest
  offered - `C_GossipInfo.GetAvailableQuests` / `GetAvailableQuestInfo(i)` whose fifth return is the questID - and
  every one taken back, `GetActiveQuestID(i)`), QUEST_DETAIL (giver: NPC with name and the player's position, start
  item, or a spot; `GetObjectiveText`), QUEST_ACCEPTED (level, tag, objectives from the log) and QUEST_TURNED_IN
  (finisher); a quest offered or taken within 20 s after a hand-in at the same giver key is linked as its follow-up
  (`Own.Link`: `x` on the one before, `p` on the one after). `Own.HarvestLines(mapID)` reads
  `C_QuestLine.GetAvailableQuestLines` on zone change, login and compendium open: consecutive quests of a line are
  linked, a line's quest gets a spot giver at the entry's x, y when no NPC is known. `scan.lua` (`ns.Scan`:
  Start/Stop/Reset/Status/Running): `C_QuestLog.RequestLoadQuestByID` for ids 1..100000, two per 50 ms tick, at
  most 12 in flight, 3 s timeout, pauses in combat and instances, position in `DeckUIForeverQuestDataDB.scan`
  (resumes next session); QUEST_DATA_LOAD_RESULT stores title, tag, objectives, repeatable. Option `record` (on),
  page buttons "Start/Stop the scan" and "What is known", `/questing scan [stop|reset|status]`, `/questing record`.
  `Data.Quest(id)` merges Questie's part (cached) with our own (read fresh) - own `p` stands in for preGroup, own
  `m` gives `zoneName` through `Data.ZoneMap`; `Data.Links(id)` joins both for chains.lua (which now builds from
  any source and is invalidated on quest events); `Data.Starters/Finishers` return places with `mapID`, `zone`, `x`,
  `y` from either source; `Data.State` without Questie: done/log, locked by own links or level, available when
  seen offered, else "Known by name". `Data.Categories` without Questie: zones by the zone map of the giver's map
  grouped by continent (`Data.ZoneMap`, `Data.ContinentName`), dungeons by map type, the game's quest lines,
  "Known by name only" (the list caps at 400 rows, the search box finds the rest), "This character: Done"; with
  Questie the Journey groups plus "Recorded by you, new to Questie". **Untested in game.** Open questions for the
  first run: whether Forever's `C_QuestLine` returns lines for Classic maps (`/questing record` counts them), and
  how fast the server answers the scan.
- **The Questie import (2026-11-08, owner: "Weg 2", then "Questie-Import" over the game-only way)**: `import.lua`
  (`ns.Import`: Start/Stop/Clear/Status/Running/Available) copies Questie's data into `DeckUIForeverQuestDataDB`
  once, with Questie loaded and started (`Data.HasQuestie()`): `/questing import [clear|status]`, page buttons
  "Import Questie's data" / "Forget the import". Five stages on a `C_Timer.NewTicker(0)`, 150 a frame: quests
  (every id of `QDB.QuestPointers` through `Data.QuestieQuest` = the cached `FromQuestie`), then the NPCs, objects
  and start items those quests named, then every zone-or-sort key seen. The shape grew (data_forever.lua): quest
  `i` imported, `s` zoneOrSort, `h` max level, `a` preQuestSingle (any one; `p` stays preQuestGroup, all), `e`
  exclusiveTo, `v` parent, `b` breadcrumb target, `k`/`y` class and race sets (`Data.ClassSet`/`RaceSet` turn
  Questie's masks - `QDB.classKeys`/`raceKeys`, fallback tables - into the game's tokens, nil when every classic
  class or race is in), `t` Questie's corrected tag; giver keys gain `o<object>`; new tables `objs` (like `npcs`,
  with `z` zone name), `items` (names the game lacks), `sorts[id] = { n, c = Journey category, m = map }`;
  `d.imported = { at, quests, npcs, objects, questie = version }`. Questie's links replace the inferred `p`;
  `g`/`f` merge (Questie's first), a recorded NPC position stays. **questdata.lua reads it all without Questie**:
  `Data.Quest` fills preSingle/exclusiveTo/parent/breadcrumb/maxLevel/classOnly/raceOnly/zone from own, `imported`
  flag; `Data.State`'s own path knows exclusive-done, breadcrumb moved on, parent not in log, max level, and says
  "available" for an imported quest; `Data.ForPlayer` checks `classOnly`/`raceOnly` (chains.lua reads `classOnly`
  too); `Data.ZoneName`, `MapForArea`, `AreaForMap`, `ItemName` fall back to `sorts`/`items`; `Data.Categories` has
  a third branch (`HasImport()`): the Journey's six categories from `sorts` + `ImportedMap()` (class groups only
  with a quest for this character), the game's lines, and "Recorded by you, not in the import" (`OwnGroups(skip)`
  takes a predicate now). The compendium's search works without Questie (the `HasQuestie` condition was a
  leftover). `Own.Object/TouchObject/Item/Sort/Sorts/ImportInfo/Reload` in record.lua. The import is the account's
  private copy of GPL data; nothing of it ships (data_forever.lua stays the owner's record only - decide before
  ever copying imported tables in there). **Untested in game**; the first run needs Questie starting (owner's
  QuestieDB 1.0.12 Forever + `## Dependencies: QuestieDB` by hand, see memory), then `/questing import`,
  `/questing record`, `/compendium`, then Questie off and `/compendium` again.
- **Questie on the owner's client, checked on disk 2026-11-08**: `Questie` 12.6.3 (CurseForge; `Questie_Camelot.toc` is what the
  client loads, `## Dependencies: QuestieDB` added by hand - harmless, the OptionalDeps line orders the load anyway), `QuestieDB`
  1.0.12 (GitHub, the **baked** build: its 15 MB `QuestieDB_Camelot.toc` holds the whole database as 116k `## X-...` metadata
  lines read with `C_AddOns.GetAddOnMetadata`, `X-Flavor: Forever`, contract 4 = Questie's 4; `_G.LibQuestieDB` is set in the
  last line of `src/api.lua`, so any load error before it leaves Questie's `zoneDB.lua` without the global and
  `QuestieInit.lua:425` calls a nil `ZoneDB.Initialize` - that is the owner's old error, which fits the earlier Mists
  QuestieDB package not loading at all), `QuestieTrace` 1.9.1. Every toc entry exists on disk; QuestieDB guards `C_Seasons`;
  `C_EncodingUtil` (CBOR, deflate, base64) is in Forever's API docs. The hub's saved error list (errors.lua keeps this and the
  previous session, pending ones from file load too) held **no Questie error** in the two sessions after the install - only our
  `rewards.lua:162` (`GetCoinTextureString` is gone in Forever; `CoinText` uses `C_CurrencyInfo.GetCoinTextureString` now).
  `/questing questie` (`ns.QuestieDebug`, also in `/questing debug`) prints the client's view: enable state and load reason of
  both addons, `LibQuestieDB` mode/flavor/contract/Support and the three `C_EncodingUtil` functions, then **how far
  Questie's start has come** - QuestieInit runs three stages in a ThreadLib coroutine after PLAYER_LOGIN: 1 binds the
  database (`QuestieDB.QuestPointers`), 2 builds `QuestieJourney.zoneMap`, 3 sets `Questie.started` (false = a stage
  failed, `QuestieStatus` holds the report, printed too) - and `/questing questie watch` repeats that line every 15 s.
  (There is no `X-QuestIDS` metadata key; an earlier version of the line reported it "MISSING" wrongly.) Reinstalled from
  CurseForge 2026-11-08: Questie 12.6.4, same QuestieDB 1.0.12 Forever baked - correct.
- **Questie did not start while the Questing module was on (owner, 2026-11-08: "sobald ich das Quest modul deaktiviert habe
  hat questie geladen")**: `Questie.started` stayed nil, no error, config saved. The module's toc listed
  `## OptionalDeps: Questie, QuestieDB`; the hub loads its LoadOnDemand modules inside its own ADDON_LOADED (core.lua, long
  before the game reaches "Q" in the addon list), so the game loaded Questie and QuestieDB right then, nested and out of order,
  and Questie's start never ran through. The OptionalDeps line is gone (questdata.lua polls Questie at runtime, no load order
  needed). **Rule: a module toc never lists a third-party addon as OptionalDeps** - the hub's early LoadAddOn would drag it in.
  Confirmed in game the same day: with the line gone and the module on, Questie 12.6.4 reaches stage 3 49 s after login
  (5233 quests, 103 zones, API ready). The import then ran clean: 5233 quests, 1936 NPCs, 307 objects, 384 item names,
  130 zones/sorts; the SavedVariables file grew from 0.2 to 2.2 MB; with Questie off the compendium showed every zone.
- **The guided import (2026-11-08, owner: "vereinfachten Import ... um es den Nutzern zu erleichtern")**: `Import.Guided()`
  is what the button and `/questing import` call. `Import.QuestieState()`: ready → `Import.Start()`; starting → sets
  `DeckUIForeverQuestingDB.importPending`, questdata's `Try()` calls `Import.OnQuestieUp()` when Questie is up and that
  starts it; disabled (`C_AddOns.GetAddOnEnableState` 0 for Questie or QuestieDB) → `D.Dialog` "Reload and import" that
  enables both, sets `importPending` + `importEnabledQuestie`, `ReloadUI()`; notloaded (enabled, not loaded) → the same
  dialog without enabling; missing / nodb → a chat line saying what to install. `Finish()` clears `importPending` and, when
  `importEnabledQuestie`, asks "Off and reload" (`C_AddOns.DisableAddOn` both). `InitData` without Questie calls
  `Import.QuestieAbsent()` (forgets a pending import, says so). `OnQuestieUp` also prints once per account
  (`importHinted`) that the import exists, when nothing was imported yet. Untested in game at the time of writing.
- **Shipping rule for `data_forever.lua`**: when the owner's record is copied in for a release, every quest and NPC with
  `i = true` is stripped, and `objs`, `items`, `sorts` and `imported` are left out entirely - they are the import's, Questie's
  GPL data, the account's private copy. Only what was recorded at NPCs, scanned or harvested from quest lines ships.
- **The dock (2026-11-07, owner: the week button plus the hub and compendium buttons, "eleganter im FFXIV-Stil")**:
  `DeckUIForever/dock.lua`, `DeckUIForeverDock` - a flat dark panel with a one-pixel edge and a gold line along
  the top, round buttons in mainmenu.lua's Dress (gold ring, dark disc, masked icon, 28 px). `D.DockButton(key,
  { order, icon, texCoord, title, tip (table or function), onClick, onRightClick, badge, available })`,
  `D.DockUpdate()` re-reads badges and availability, `D.ApplyDock()` the switch `DeckUIForeverDB.dock` (on,
  Screen page, `SCREEN_KEYS`, movable "Dock" in `PAGE_FRAMES.Screen`). The hub registers "settings" (order 1,
  the logo face_a, right click = `D.SetUnlocked`), Week "week" (order 2, the old orb's icon and vault badge;
  `DeckWeekButton` and the movable "Week button" are gone, `showButton` now means "in the dock",
  `ns.UpdateButton` calls `D.DockUpdate`), Questing "compendium" (order 3, in `ns.InitCompendium`). Any button
  drags the dock (its OnDragStart/Stop hand to the dock's, which `D.MakeDraggable` set, so the position
  saves); a drag is no click. Shown while a button is available or the frames are unlocked. Untested in game.
- Syntax checks without a Lua binary: `python -c "from luaparser import ast; ast.parse(open(f).read())"`
  (`pip install luaparser`, plain `python`, not `python -I`).

## The settings window (menu review 2026-11-07, owner: "das komplette Menü, Aufbau und Texte einfacher")

- **Files (split 2026-12-02, quality step 7)**, in this toc order: `panel.lua` (the window, `PAGE_GROUPS`/
  `PAGE_NAMES`/`PAGE_PARENT`, sidebar, page scroll, footer and reload bar, `AddTab`/`ShowTab`, `D.ToggleConfig`,
  the module switch, `D.MODULE_DESCRIPTIONS`, `StubPage`, `D.FindPage`/`D.PageList`; hands its locals to the
  others as `D.PanelParts`), `panel_reset.lua` (`D.PAGE_FRAMES`, `D.PAGE_RESET` and their key matchers),
  `panel_search.lua` (the option search), `panel_start.lua` (Start page, `D.MODULE_SHORT`, `START_GROUPS`,
  `PRESETS`), `panel_pages.lua` (Screen, Targets, Windows, Loot, Devices, then the stand-ins), `slash.lua`
  (`/df`: tables `COMMANDS`, `PREFIXES`, `DEBUG_COMMANDS`, then a page by name). Below, "panel.lua" means
  these files.
- `D.PAGE_GROUPS` in panel.lua: General (Modules = key `General`, Devices, Screen, Targets, Windows - the
  three hub pages are top-level now, no `PAGE_PARENT`; as sub-pages of the Overview they were listed only
  while it was on show), Frames (Orbs = "Unit frames" with its sub-pages Player, Target, Target of target,
  Buff bar, Enemies and bosses, Your debuffs, Your HoTs; Group; Raid), Actions (Bars, Pad, Spec, Cross),
  World (Quests, Map = "Maps" with the minimap's settings on it and World map as its sub-page), Inventory
  (Bags, Loot), Info (Tooltip with the extra lines on it, Week). The pages `MapMinimap` and `TooltipExtras`
  are gone (their keys reset with the parent: `PAGE_RESET.Map` matches everything but the world map's keys,
  `PAGE_RESET.Tooltip` the whole DB); `/df overview` is `/df modules`.
- **Third menu review (2026-11-12, owner: "einsteigerfreundlicher, etwas geführter ... da verliert man den
  Überblick"; picked all four ideas and presets "mit Rückfrage"). Untested in game.**
  - **Start page** (key still `General`, name "Start", `/df start`): presets (`PRESETS` in panel.lua: keyboard,
    deck, healer - `modules` on/off, `orbs` keys written into DeckUIForeverOrbsDB, `deckOrbs` on the Deck only;
    `PresetChanges` lists the difference in `D.Dialog`, `ApplyPreset` applies and reloads, never in combat), the
    modules as rows with an On/Off switch (`ModuleRow`, `D.MODULE_SHORT`, `START_GROUPS`), Move frames, All
    options, Minimap button, Lua errors. A new module needs a `MODULE_SHORT` line and a place in `START_GROUPS`
    (else it lands under "More").
  - **Important options first** (`DeckUIForeverDB.showAllOptions`, off; footer button "All options", the gold
    line at a page's end, `/df all`, `D.SetShowAll`): widgets.lua wraps every Flow call and records it as an item
    (the frames/regions it added, height, texts); `f:More()` marks the rest of a section as fine-tuning,
    `f:MoreSection("X")` a whole section, `f:Basic()` switches back inside a section; `Flow:Relayout` hides the
    fine-tuning and restacks. **Rule for new options: put the one or two switches a new player needs first in
    their section, the rest after `f:More()`.** A page must move the cursor only through Flow calls (never
    `f.y = ...`), and must not show/hide its own widgets by hand (Relayout restores the state it saw).
  - **Search** (field above the sidebar): `Index()` reads the recorded items of every page (builds unseen pages
    hidden) plus one entry per page and per switched-off module; all words must match name, tip, page or
    section. A click opens the page (`content.reveal` shows the fine-tuning for that visit), scrolls and flashes.
  - **Short sidebar**: `LayoutSidebar` leaves out stand-in pages (modules that are off) unless on show.
  - The footer's reload notice is "Needs a reload:" + "Reload (n)" to make room for the third button.
- Texts: a label is a few words, an explanation two or three plain sentences about what the player sees;
  "Needs a reload." closes it where it does; no engine words (secure, state driver, CVar, taint) and no
  Final Fantasy lore beyond what names the look. Keep that style for new options.

- **Profiles (2026-11-18, owner: "Profile einbauen, mit denen man seine Einstellungen speichern kann und auch
  einfach mit anderen teilen"; for 1.5.5, untested in game)**: `DeckUIForever/profiles.lua` (after console.lua in
  the toc; its header has the design), page `Profiles` second in the General group. `DeckUIForeverDB.profiles[name]
  = { saved, addon, data = { Hub = ..., Orbs = ..., ... } }`: a copy of the hub's DB and of every **loaded**
  module's `DeckUIForever<Module>DB`, perDevice with the positions included. **Data keys stay out** - `HUB_SKIP`
  and `MODULE_SKIP` in the file: a new hub key that is data or machine state (not a setting) must be added to
  `HUB_SKIP`, a module's to `MODULE_SKIP` (the same keys as `PAGE_RESET`'s `keep`, plus Nav's `waypoints`).
  `D.SaveProfile`, `D.LoadProfile` (never in combat; keeps the settings of now as "Before the last load", clears
  every setting key and writes the profile's, loads a module the profile switches on before writing its DB -
  `D.LoadModule` in core.lua -, then `C_UI.Reload`), `D.DeleteProfile`, `D.ExportProfile`, `D.ImportProfile`
  (stores only, under a free name). The share text is `DFP1` + `z` (deflate through `C_EncodingUtil`, only when
  the round trip is clean) or `p` + base64 of a format of our own (`Write`/`Read`: T, F, `N..;`, `S<len>:`,
  `{}`) - **never loadstring**; size and depth are limited, skipped keys are stripped on import, and on a load a
  value whose type differs from the one in use is dropped. The page has no list: one button steps through the
  profiles (the Flow rule against showing and hiding by hand), Load / Share / Delete act on it; the text window
  is `DeckUIForeverProfileWindow`. The pure parts were run outside the game (lupa: base64, round trip, broken
  texts, save/import/load/undo, with and without compression). Open in game: whether `C_EncodingUtil.
  CompressString` takes our call (else the text is just longer), pasting a long text into the field, and a load
  that has to switch on several modules at once.

- **"Stop syncing UI and keys" (2026-11-10, owner: "einen Knopf, damit UI und Tastenkombis nicht mehr mit dem
  Server synchronisiert werden")**: a toggle button on the Devices page above the "Key bindings" checkbox.
  `D.SYNC_CVARS` in core.lua (`synchronizeConfig`, `synchronizeChatFrames`, `synchronizeBindings`),
  `D.SyncIsOff()`, `D.SetServerSync(on)` (off: `SaveBindings` of the loaded set; refuses in combat),
  `/df sync` (`D.PrintSync`). The master CVar `synchronizeSettings` and `synchronizeMacros` are left alone so
  macros stay synced. Only `synchronizeBindings` is confirmed to exist in the client; an unknown CVar is
  skipped. Edit Mode layouts and action bar contents have no CVar - their checkboxes stay. **Untested in game.**

- **"Camera: maximum distance" (2026-11-11, owner: "einen Knopf für max Kameradistanz")**: a toggle button on the
  Screen page under "Camera". `D.CAMERA_CVAR` (`cameraDistanceMaxZoomFactor`), `D.CameraIsMax()` (above the
  CVar's default; nil without the CVar, then the button is not built), `D.SetCameraMax(on)` in core.lua: tries
  4, 3.4, 2.6 and keeps the first the client reads back, then `CameraZoomOut(50)`; off sets
  `C_CVar.GetCVarDefault`. No saved key of ours - the client stores the CVar. `/df camera` (`D.PrintCamera`).
  **Untested in game**: which limit Forever accepts.

- **"Hidden settings" (2026-11-11, owner: "ein neues Untermenü unter General mit allen Codes, Reihenfolge nach
  deiner Prio und kurzer prägnanter Erklärung")**: `DeckUIForever/console.lua` (after panel.lua in the toc), page
  key `Console`, last in the General group. `D.CONSOLE_SECTIONS` is the whole list (sections "Healing and the
  Deck", "Controller", "Looks", "When an addon misbehaves"; items `{ cvar, kind = check|slider|cycle, label, tip,
  ... }`); the page is built from it, the widgets read and write the CVar through two proxy tables (`bools`,
  `numbers`) in place of a `db`, nothing of ours is saved. An item whose CVar the client does not know is left
  out, an empty section too. Never written in combat (`Set`). `D.ResetConsole` (button on the page; the footer's
  Defaults button is not used, `PAGE_RESET` has no entry), `/df cvars` (`D.PrintCVars`: value, default or
  "unknown"). **The names and ranges are the retail engine's from memory, not checked against Forever** - run
  `/df cvars` first; uncertain ones: the `SoftTargetFriend*` family, `GamePadVibrationStrength`, `autoUnshift`/
  `autoStand`, `nameplateMaxDistance` (locked in retail). A stick dead zone was left out: no CVar name known.
  **Untested in game.**

- **Friendly nameplates in the FF look (2026-11-11, owner: "warum ich bei dem Softtarget für Heal nicht unseren
  FFO-Style sehe")**: nameplates.lua's `Add` covered enemies only (`Enemy(unit)`), so the plate the game shows
  for the soft friendly target kept Blizzard's look. Now a friend's plate is covered too (`f.friend`: green name,
  bar and track) unless `DeckUIForeverDB.xivPlatesFriendly` is false (on by default, Targets page, `TARGET_KEYS`).
  Plates the game does not hand out (`GetNamePlateForUnit` nil, friendly ones in instances in retail) keep
  Blizzard's look as before. A friend is only a unit `UnitCanAssist` says true for and no game object: the
  first build also covered the interact target's herb ("Mageroyal" twice, under softtarget.lua's name; owner's
  screenshot the same day). **The fix is untested in game.**
  **HoT window order (owner 2026-11-12: "die Reihenfolge soll immer Tank, Healer, DD sein")**: hots.lua's `Rows`
  puts the role before the group order (`RoleRank`: `UnitGroupRolesAssigned`, TANK 1, HEALER 2, everything else
  3 - NONE counts as damage, so a group without roles keeps the old order), the raid table sorts each group the
  same way; `PLAYER_ROLES_ASSIGNED` restacks; no option (the owner said "immer"). In the healer mode the rows
  move only out of combat, as before. `/orbs hots` prints each line's role. **Untested in game** - open: whether
  Forever's groups carry roles at all (the Stockade group of the screenshot would say).
  **Missing-buff slots (owner 2026-11-12: "erkennt nicht richtig ob Buffs auf den Spielern sind" - a missing buff
  without an icon and a present one with it, "immer")**: `BuffMissing` trusted `GetAuraDataBySpellName` alone;
  that call answers nil for an aura the game keeps secret (`RequiresNonSecretAura`), which read as missing out of
  a fight, and in a fight the answer of before stood (reset to "not missing" by every Rebuild). Now `BuffState`
  (hots.lua): found by name = there; else the unit's HELPFUL list by index - a name kept from us = unknown, a
  list fully in the clear without the buff = missing (in a fight only with at least one buff read). Unknown keeps
  the last answer for the same GUID (`s.missingFor`); Assign keeps it across a Rebuild. `/orbs hots` prints per
  member and buff: state, buffs read, buffs kept from us. **A guess at the cause, untested in game** - the saved
  settings were read (hotBuffSlots on, hotCustom empty); if it is still wrong, that printout is the next evidence.
  **Dungeons (owner's Stockade screenshot 2026-11-12: the friendly target kept Blizzard's plate)**: Forever has
  retail's forbidden plates (`FORBIDDEN_NAME_PLATE_UNIT_ADDED`, `GetNamePlateForUnit(unit, issecure())` in
  Blizzard_NamePlates.lua) - a friend's plate in an instance cannot be faded or anchored to, so no FF plate there.
  `ApplyNameOnly` (nameplates.lua, option `xivPlatesNameOnly`, on, Targets page) sets Blizzard's CVar
  `nameplateShowOnlyNameForFriendlyPlayerUnits` to 1 while in an instance (PLAYER_ENTERING_WORLD, not in combat)
  and restores the player's value outside (`DeckUIForeverDB.plateNameOnly`). Friendly players only (Blizzard's
  `UpdateShowOnlyName`: IsFriend and IsPlayer); pets and NPCs keep the plate. **Untested in game**: whether the
  CVar exists in the live client and acts on forbidden plates - the plates debug print shows both.

- **Two fixes from the owner's /df errors of 2026-11-11 (1.4.1), both untested in game.**
  (1) `ADDON_ACTION_FORBIDDEN ... UseContainerItem` at `Mainline/ContainerFrame.lua:1611`: the click passes
  `BankFrame:GetActiveBankType()` = `BankPanel:IsShown() and BankPanel.bankType`, and bank.lua wrote that field
  (tainted). **Bags never writes `BankFrame.BankPanel.bankType` any more and keeps the panel hidden** (`InitBank`,
  `OpenBank`, `CloseBank`), so the read is a clean nil; the deposit at the bank is ours: `ns.BankDeposit` from a
  `PreClick` on every item button (core.lua `NewButton`; OnClick stays the template's) - right button, no
  modifier, your bags only, `C_Container.PickupContainerItem` from the bag and onto a matching stack with room
  or the first free slot of the bank type on show (`BankPlace`). Open: what the engine's
  `UseContainerItem(bag, slot, nil, nil)` does afterwards on the locked slot (a red "item is locked" line would be
  the sign), and whether a withdraw (right click in the bank window) works with a nil bank type.
  **Follow-up 2026-11-12 (owner's /df error on 1.5.0, 14x `Camelot/BankFrame.lua:43` FetchNumPurchasedBankTabs(nil)):**
  `BankPanel.MoneyDisplay:Refresh` guards with the panel's bare `bankType` field (Blizzard's own SetBankType fills
  it) and then triggers `BankFrame:OnShowOrHideBagCost`, which reads `BankFrame:GetActiveBankType()` - nil with the
  panel hidden. The display listens to PLAYER_MONEY from OnLoad (SmallMoneyFrame_OnLoad) and every OnShow.
  `ns.QuietBagCost` (bank.lua; InitBank, OpenBank, CloseBank) drops the event, hooks OnShow to drop it again and
  unregisters BankFrame's `BankPanelMixin.ShowOrHideBagCost` callback from EventRegistry. Untested in game.
  (2) `ADDON_ACTION_BLOCKED` in party.lua's style function: a group header makes a member's button in a fight;
  `ns.RowSetup(frame, w, h)` (layout.lua; party.lua `BuildRow`, raid.lua `BuildTile`) does `SetSize` and
  `RegisterForClicks("AnyUp")` out of combat or at PLAYER_REGEN_ENABLED (`lateRows`) - the header's
  `oUF-initialConfigFunction` has sized the button already.

- **GitHub issue 1 (cstadlock, 2026-11-16; built 2026-11-17 for 1.5.4, untested in game)**: (1) `showPlayer` /
  `showTarget` (on, reload; "Which frames" at the top of the Orbs page). Off, layout.lua's Factory and
  `ns.SpawnFF(factory, showPlayer, showTarget)` never call `Spawn` for that unit - oUF's Spawn is what runs
  `DisableBlizzard` and the Castbar element is what hides `PlayerCastingBarFrame`, so Blizzard's frame (or
  XIVPlayer / XIVTarget) is untouched. The pet goes with the player, the target of target with the target; `player`,
  `target`, `tot`, `pet` may be nil in the Factory, `ns.frames` is built without holes, `ns.units.player` may be
  nil, the target announce falls back to the top of the screen, debuffs.lua's `UnitFrameFor` already coped with nil.
  (2) `healPrediction` (off, reload; "On the frames"): `ns.HealPrediction(health, shape)` in core.lua makes
  `Health.HealingAll` (oUF's health element fills it from the heal prediction calculator, `incomingHealOverflow` 1)
  on player and target in all three styles - a PillBar hands its caps as `bar.round`, the orb a second round mask
  of the health orb. Open: whether Forever fires UNIT_HEAL_PREDICTION and hands out values (Classic has no heal
  prediction API without a library), and whether a mask of the health orb cuts the child bar's texture.
  **Reporter 2026-11-18 (1.5.4): nothing showed** for a Healing Wave on himself while XIVPlayer drew it (its method
  is unknown, the addon was not found). Built the same day for 1.5.5, untested in game: a second bar
  `health.healEstimate` for the player's own cast, in a clipping frame over the health bar (cuts the overheal
  without a number) - name from UNIT_SPELLCAST_SENT, amount `HealAmount(spellID)` = middle of the first number
  range in `C_Spell.GetSpellDescription`, only where the text has a heal word (`HEAL_WORDS`, "heal[^t]" keeps
  "health" of a resurrection out); gone at STOP / INTERRUPTED / SUCCEEDED, or FAILED with the same cast GUID;
  hidden where `UnitGetIncomingHeals` gives a readable number above 0. Heals of others still need the game's
  prediction. `/orbs heals` (`ns.HealDebug`) toggles a report per cast: what the game reports, our estimate.
  Open: whether the description's numbers hold the spell power, whether SENT names the target on a self cast, and
  what the game's own prediction returns in Forever (the report answers it).
  **Checked again 2026-11-21 (owner: "das ist ja ein von Blizzard vorgegebener Wert, den wir nur anzapfen müssen")**:
  Forever's own frames (Blizzard_UnitFrame `Mainline/UnitFrame.lua` `UnitFrameHealPredictionBars_Update`, loaded
  for camelot; `Shared/CompactUnitFrame.lua`; the personal resource display) read plain
  `UnitGetIncomingHeals(unit)` / `(unit, "player")` on UNIT_HEAL_PREDICTION - **nothing of Blizzard's uses the heal
  prediction calculator** that oUF's health element goes through (`UnitGetDetailedHealPrediction` +
  `calculator:GetIncomingHeals()`), so 1.5.4 stood on a path Blizzard's UI never exercises in Forever. No drawing
  bug was found by reading (anchors, masks, event registration are in order), so the calculator path is the
  suspect, unproven. `ns.HealPrediction` no longer sets `Health.HealingAll`: `health.healNative` (in the same
  clipping frame as the estimate) gets `UnitGetIncomingHeals(unit)` handed straight to `SetValue` (secret or not)
  from `PaintNative`, on UNIT_HEAL_PREDICTION / UNIT_HEALTH / UNIT_MAXHEALTH / target change. The estimate stays as
  the fallback. `/orbs heals` prints per cast: the game's number, the player's share, the calculator's answer and
  which pieces show - the first in-game run tells which path was empty. Classic's API predicts direct casts only
  (no HoTs, no channels; warcraft.wiki.gg API_UnitGetIncomingHeals), and its second argument is a unit token.
  **Same evening, owner's test: "vorher habe ich es gesehen, jetzt nicht mehr"** - so oUF's `HealingAll` did draw for
  the owner (the calculator is not empty everywhere; why the reporter saw nothing is open again), and with every
  piece inside the clipping frame nothing drew at all. Now three pieces are direct children of the health bar, one
  colour (alpha 0.85, so stacked pieces look like one): `Health.HealingAll` (oUF, back in, `incomingHealOverflow = 1`),
  `healNative`, `healEstimate`. **No clipping frame any more** - a mask texture as big as the health bar
  (WHITE8x8, CLAMPTOBLACKADDITIVE) ends the pieces with the bar. Whether the estimate ever drew inside the clip is
  unknown (it was never seen in game). Do not take `HealingAll` out again without the owner's test.

- **HoT window bar size (2026-11-21, owner on the window as party list: "die sind mir etwas zu klein")**: device
  settings `hotHealthH` (4-12) and `hotNameW` (48-160), **not** in `DEVICE_DEFAULTS`: unset means the standard,
  5/64, and 8/96 while the window stands in for the party list (owner: "mach höhe 8 und breite 96 zum standard");
  the sliders read `ns.HotBarSizes()` (what is in force). Sliders under
  "Layout (this device)" on the HoTs page. hots.lua's `LoadBarSize` writes them into `NAME_W` / `HEALTH_H` /
  `HEALTH_LIFT` once in the oUF factory, before `MakeLines`; a change only flags a reload
  (`ns.HotBarSizeChanged`), because the PillBar's caps are cut for one height and the healer mode's buttons are
  protected. `hotScale` still scales the icons (and the line's height) only. Untested in game.

- **Incoming heals on the HoT window's health bars (2026-11-21, owner: "kann man die Heal auch auf den HoTs-Balken
  projizieren")**: option `hotHeals` (off), checkbox on the HoTs page. core.lua's heal pieces are open to bars that
  are not oUF's: `ns.HealPieces(health, shape, unit)` makes `healCalc` (the calculator asked as oUF asks, since no
  oUF stands behind the bar), `healNative` and `healEstimate` and sets `health.healUnit`; `ns.HealPaint(health)`
  paints them, `health.healOff` hides them. hots.lua's `UpdateHealth` makes them the first time the option is on,
  on the bar in use (capsule or block). The watcher then listens to `UNIT_HEAL_PREDICTION` for every unit
  (`WatchCasts(true)`). Untested in game.

- **HoT window anchor (2026-11-21, owner: targeting someone moved their own line, "das Ziel ist dann auf meinem
  Platz")**: the saved position was anchored at BOTTOM (the game anchors a dragged frame by its nearest edge), so
  the stranger's line made the holder grow upwards. hots.lua's `PinHolder` (`D.PinTopLeft`, as the quest tracker)
  runs in `Stack` before both `holder:SetSize` calls, out of combat only. Untested in game.

- **Module Combat (built 2026-11-21, owner: "Ja, bauen" after the /df apis run)**: `DeckUIForever_Combat`
  (LoadOnDemand, `DeckUIForeverCombatDB`, off by default; junction in the client's AddOns made the same day). Hub:
  `Combat` in `MODULE_ADDONS`/`MODULE_ORDER`/`MODULE_TITLES`/`MODULE_OFF_BY_DEFAULT`, both description tables,
  `START_GROUPS` (Frames), `PAGE_GROUPS` (Frames), `/df combat` (`D.PrintCombat`), `release-common.ps1`, README.
  `PAGE_FRAMES.Combat` and `PAGE_RESET.Combat` are set by the module's config.lua. core.lua: defaults, `ns.Bar`
  (flat bar with two texts), `ns.Holder`, `ns.pieces[name] = { key, Init, Apply, Preview, Print }`; unlocked, each
  piece shows a sample. Pieces: **swing.lua** (PLAYER_SWING(duration, type) starts a bar per
  `Enum.PlayerSwingType` 0/1/2; a duration above 60 is taken as milliseconds - the unit is undocumented;
  `C_SwingTimer.EnableRangeCheck` + PLAYER_SWING_RANGE_UPDATE turn it red; a secret duration shows nothing),
  **mirror.lua** (MIRROR_TIMER_START/STOP, `GetMirrorTimerProgress` in ms; Blizzard's `MirrorTimerContainer` /
  `MirrorTimer1-3` faded by alpha), **control.lua** (highest-priority `C_LossOfControl` entry: icon, word, cooldown
  frame for the time, nothing read; `LossOfControlFrame` faded), **threat.lua**
  (`UnitDetailedThreatSituation("player","target")` percent as a bar, status colours, in a group unless
  `threatSolo`). All four on by default inside the module. **Untested in game.**
  **control.lua, owner's two screenshots 2026-11-25 (for 1.5.6)**: (1) "Asleep" stood there twice -
  Blizzard's `LossOfControlFrame` sets its alpha in its OnUpdate every frame, so `FadeBlizzard` now holds it at 0
  with a SetAlpha post-hook and an OnShow hook; seen fixed in game ("jetzt ist nur unseres"). (2) "aber keine
  Zeit": `SetCooldown(startTime, duration)` did not show (assumed: both secret for an addon in a fight,
  `SecretWhenLossOfControlRestricted`). `ShowTime` now asks `C_LossOfControl.GetActiveLossOfControlDuration(
  "player", index)` (a duration object, in Forever's API docs) into `SetCooldownFromDurationObject` first, the
  plain numbers second; `/df combat` prints "time by ...". Untested in game.

- **`/df apis` (2026-11-21)**: hub file `apis.lua`, `D.PrintApis` - prints, and keeps in
  `DeckUIForeverDB.apiProbe` for reading after a /reload, which of the candidate APIs for a Combat module exist in
  Forever (swing timer, loss of control, diminishing returns, mirror timers, threat, durability, death recap,
  encounter timeline, loot history, cooldown viewer, whether the combat log is restricted). Blizzard's API
  documentation is shared by all games, so presence there proves nothing. A probe only; nothing is built on it yet.
  **Owner's run 2026-11-21 (1.60.1 build 71037, priest, apparently in a fight with a target)**: swing timer there
  (`C_SwingTimer`, events PLAYER_SWING / PLAYER_SWING_RANGE_UPDATE valid; `UnitAttackSpeed` secret); loss of control
  there (counts readable, events valid); **diminishing returns not supported** (`IsSystemSupported` false); mirror
  timers there; `UnitDetailedThreatSituation(player, target)` readable in the fight (true, 3, 100, 255, 85);
  durability and item counts readable; death recap there (`C_DeathRecap`); **encounter timeline and warnings not
  available**; loot history there; cooldown viewer available; **combat log restricted**
  (`IsCombatLogRestricted` true, no `CombatLogGetCurrentEventInfo`). Also: `UnitGetIncomingHeals(player)` and all
  of `GetTotemInfo(1)` came back **secret** in that fight - the totem timers will run on their secret path there.

- **Totem timers (GitHub issue 2, built 2026-11-21, owner: "bau den totem timer für issue 2")**: hub file
  `DeckUIForever/totems.lua` (in the hub, not in Bars - the reporter uses Bartender4). Option `totemTimers` (off),
  shown on the Screen page for shamans only (`D.TotemTimersAvailable`), `D.ApplyTotemTimers`, frame
  `DeckUIForeverTotemTimers`, movable as "Totem timers" (`PAGE_FRAMES.Screen`, `SCREEN_KEYS`), `/df totems`
  (`D.PrintTotems`). Four fixed places (slot 1 fire, 2 earth, 3 water, 4 air), icon + cooldown sweep + written time
  ("1:42", red under 10 s) from `GetTotemInfo(slot)` on `PLAYER_TOTEM_UPDATE`; with secret values the icon, the
  duration object (`GetTotemDuration` -> `SetCooldownFromDurationObject`) and `SetAlphaFromBoolean` are fed unread
  and the game's countdown numbers show. Unlocked, empty places show sample icons. **Blizzard's TotemFrame is not
  loaded for camelot, so nothing of Blizzard's exercises these functions in Forever** - every call is pcall'd.
  **Untested in game: the owner plays a priest**; the reporter is asked to test.

- **Cooldown Manager in our look (2026-11-22, owner: "können wir den Cooldown Manager bei uns einbauen?" -
  "Ja, bauen"; for 1.5.5, untested in game)**: hub file `DeckUIForever/cdmanager.lua` (after totems.lua in the
  toc; its header has the design and the rules). `Blizzard_CooldownViewer` loads for camelot: four Edit Mode
  systems (`EssentialCooldownViewer`, `UtilityCooldownViewer`, `BuffIconCooldownViewer`, `BuffBarCooldownViewer`)
  with an `itemFramePool` each; nothing is rebuilt, the item frames are dressed once (round mask off, ring atlas
  `UI-HUD-CoolDownManager-IconOverlay` to alpha 0, trimmed icon, black edge and light outline, square swipe, our
  countdown font, flat tracked-buff bars) from post-hooks on each viewer's `OnAcquireItemFrame` and
  `RefreshLayout`. **No script or HookScript on an item frame, no field of ours on Blizzard's frames** (a weak
  table), nothing the layout reads is written. Option `cdManager` (off; Screen page, `SCREEN_KEYS`; switching on
  sets CVar `cooldownViewerEnabled` to 1, switching off flags a reload), button "Choose the spells"
  (`D.OpenCooldownSettings` -> `CooldownViewerSettings:TogglePanel()`, out of combat), `/df cooldowns`
  (`D.PrintCooldownManager`: availability, the CVar, each viewer's items, dressed count, the last caught error).
  The bars are moved in Edit Mode, not with our Move. Open: whether the hooks taint the viewers' updates in a
  fight (an "action blocked" or secret-value error would be the sign), whether saving in Blizzard's settings
  window works when our button opened it, and the look itself.
  **The debuff window beside it (the same day, owner: "bitte bauen wie du vorgeschlagen hast"; untested in
  game)**: Blizzard's two tracked-buff viewers look for an item's aura on the player, then on the target - on an
  enemy `HARMFUL|PLAYER` (`CooldownViewerItemData.lua`, `scanUnits`), so a DoT in those bars is shown for the
  current target, with Blizzard's pandemic alert; no focus, no other targets, only spells Blizzard's data has.
  Hub: `D.CooldownManagerScan(force)` (out of combat, every 5 s at most: each active item's `cooldownID` field
  and `C_CooldownViewer.GetCooldownViewerCooldownInfo` -> spell, override and linked spells **by name**; a viewer
  counts while the CVar is on and its `visibleSetting` is not Hidden), `D.CooldownManagerShows(name)`,
  `D.CooldownManagerStamp()`, `D.CooldownManagerOffers()` (every category's set, for the printout). Works
  without the look. debuffs.lua: `dotManager` (off) - `TargetEntries()` drops what the manager shows from the
  TARGET column only (focus and kept columns keep the whole list; the column stays without a title for the
  "others" when no row is left; `RunningAny` keeps the Keep logic honest; the red missing capsule is lost for
  those debuffs - the price, said in the option text); `dotUnderManager` (off) - `PlaceHolder` hangs the holder
  below `BuffBarCooldownViewer` (or `BuffIconCooldownViewer`) while one is shown, else the saved place; a drag
  holds until the frames are locked again. Both under Debuffs - More - "Blizzard's Cooldown Manager".
  `ns.DotCoverage` (in `/orbs dots`, and `/df cooldowns` through `D.CooldownReport`) prints per debuff
  "offered by Blizzard (category)" and "in <viewer>". The look's buff bars are green capsules when the Orbs
  module is loaded (its cap textures). **Seen in game 2026-11-22**: the look ran with 15 items dressed and 0
  errors; Forever's data offers the priest's Shadow Word: Pain and Devouring Plague (both in
  `BuffBarCooldownViewer` on the owner's character); with `dotManager` on the owner's DoTs ran in Blizzard's
  bars only ("funktioniert"). `ns.DotCoverage` rebuilds the list itself while the window is off (the first
  printout said "no debuffs known"). The kept columns with `dotManager` on were seen the same day (owner:
  "verlassene gegner bekommen ihre spalte"). `dotUnderManager` too ("das fenster hängt unter blizzards
  balken"). Not reported yet: whether the owner likes the bars' capsule look.

- **The move overlay and high windows (2026-11-22, GitHub issue 1; seen fixed in game the same day)**:
  `D.MakeMovable`'s overlay sat in strata HIGH, under a DIALOG window's own rows - the loot roll window could not
  be dragged. The overlay now goes one strata above a DIALOG / FULLSCREEN / FULLSCREEN_DIALOG frame on show (not
  the same strata with a high level: the top-level loot window raised itself over it). lootroll.lua also calls
  `D.MakeDraggable` (title band, while a roll is open - that part unseen).

- **Module check (2026-11-17, owner: "großer Check ... für jedes Modul Verbesserungsvorschläge in einem Bericht")**:
  `MODUL_CHECK_BERICHT.md` (German) - every module read in full, nothing run in game; per module bugs, risks and
  suggestions with effort, findings marked confirmed / reported / open. Its eight confirmed bugs were fixed the same
  day for 1.5.4 (untested in game): `ns.SpawnQuiet(unit, name)` in Orbs core.lua (buff bar, party/raid/boss test
  frames no longer silence Blizzard's player/target frame while `showPlayer`/`showTarget` is off - **every new
  spawn on "player" or "target" outside the Factory goes through it**), Bags `markValuable` off, the UI scale
  sliders (a slider's `apply` must write the DB itself - `D.Slider` does not), Questing `autoRepeatable` (off;
  `Repeatable`/`RepeatOK`/`CostsMoney` in dialog.lua), Restock's budget and `IsVisible`, oUF's `colorTapping`,
  the reset keys `ahScan`/`ahStyle`/`groupStyle`, Week's `worldBosses` collector. The rest of the report is open.

- **Click to target on the enemy list - built, failed, removed (2026-12-03; owner: "ist es möglich die
  feindesliste klickbar zu machen?", "Ja, bauen", after three failed game tests "Ja, ausbauen")**: do not try
  again. Three builds with SecureActionButtons over the rows (header with SecureHandlerAttributeTemplate, unit
  watch, combat driver); the last one placed its buttons and got the clicks, but **the game refuses nameplate tokens as a
  target**: `TargetUnit("nameplateN")` and `[@nameplateN]` do nothing (warcraft.wiki.gg UnitToken; a macro
  condition `[@nameplate2,harm,nodead]` gave 0 for an existing enemy). Targeting "mouseover" with the button's
  `unit` = nameplateN fails too: hovering a frame with a nameplate unit does not make it the mouseover (owner's
  chat: "mouseover no, target is the row's enemy: no"). By name (`/targetexact`) cannot follow the list in a
  fight: the restricted environment has no `UnitName`. The patch of the removed code is not kept in the repo.

- **Enemy casts on the enemy list (2026-11-27, owner: "Warnung vor gegnerischen Zaubern ... gleich in unsere
  Gegnerliste einbauen")**: `enemies.lua`, option `enemyCasts` (on, live, `ns.ApplyEnemyCasts`; Enemies page). Came
  out of the question what the closed combat log leaves us (an external log-file tool and a SavedVariables bridge
  were offered and **declined** by the owner). Per row a StatusBar one frame level under the row (`row.cast`, so
  name and health bar stay on top) filled by the engine from a duration object (`UnitCastingDuration` /
  `UnitChannelDuration`, `SetTimerDuration`; channels run back), spell icon and name at the right of the name's
  line (`row.castIcon`, `row.castText`, 96 px - the enemy's name is cut short meanwhile), a grey overlay through
  `SetAlphaFromBoolean(notInterruptible)`. Driven by the UNIT_SPELLCAST_* events on the list's driver
  (`CAST_EVENTS`, for nameplate tokens) and by the poll (`CastUnit` in `Fill`). The unlock preview shows a sample
  cast on row 1; `/orbs enemies` prints what a casting nameplate unit answers. Untested in game - open: whether
  enemy casts are readable in a fight in Forever, and whether the fill reads well under the row's dark band.
  Still an idea from the same talk, not built: a log of the group's casts (timeline, idle time, interrupt and
  resurrection notes).

- **The buff window is removed, the missing buffs stand on the party rows (2026-11-27, owner: "ich möchte den
  Aura-Teil überarbeiten, unser Buff-Fenster da einarbeiten und nicht die Buffs anzeigen, die wir haben, sondern die
  Buffs von uns, die fehlen, mit Klick to Buff"; for 1.6.1, CHANGELOG section exists, untested in game)**:
  `buffcheck.lua` is rewritten in place (same toc line, a /reload is enough). `ns.BuffCheckOn()` = `buffCheck` and
  `showParty`, read once; it does not need `partyHeal`. party.lua's `BuildRow` ends with `ns.BuffCheckRow(row)`:
  `row.DeckBuffCheck.slots`, `MAX` 6 SecureActionButtons, **children of the row with `useparent-unit`**, anchored to
  the row at `ns.PartyBuffStart(across)` (party.lua: right after the heal slots; owner the same day: "setz die Buffs
  direkt hinter die Heal Slots" - party.lua's `AuraPoint` moves the aura line by `ns.BuffCheckWidth()`, a place per
  entry, and `ApplySpells` runs `ns.ApplyPartyLayout` when the list's length changes; **`short = true` in heals.lua's
  `BUFFS`** - Shadow Protection, Thorns, under 30 minutes - keeps an entry out of `ns.HotBuffEntries`, owner: "nimm
  Buffs unter 30 Minuten aus der Leiste raus"; Deck Heal's round reads `BUFFS` itself and is unchanged), made out of a fight (a
  row made in one waits, `pendingRows`), shown by alpha while `ns.HotBuffState` says "missing". In this mode the
  row's aura line is the four debuffs alone - **the `HELPFUL|PLAYER` group is not added** (with `hotAllBuffs` the
  line stays fourteen wide with every buff, after the buttons). `ns.BuffCheckLayout` (from
  `ApplyPartyLayout`) re-places the buttons out of a fight. Gone: `DeckOrbsBuffCheck`, the mover "Buff check", the
  page `BuffCheck` (checkbox and size slider are on the Group page under "Party list"; `GroupKey` takes
  `buffCheck*`). ICON is 20 px at 100% now (was 22). A user with `buffCheck` on and no party list gets one chat
  line (`buffWindowGone`). The owner's settings have `buffCheck`, `showParty`, `partyHeal` on. Open: the look of
  the gap when no debuff is on the member, and everything the old window left open. The paragraph below is history.
- **The buff window (2026-11-17, owner: "ein separates Buff-Fenster, ich möchte das nicht mehr im HoTs haben"; for
  1.5.4, untested in game)**: `DeckUIForever_Orbs/buffcheck.lua` (after hots.lua in the toc; its header has the
  design). `buffCheck` (off, reload), device `buffCheckScale`; page `BuffCheck` ("Missing buffs") under Orbs, movable
  "Buff check", `PAGE_RESET.BuffCheck` (`^buffCheck`), `/orbs buffs` (`ns.BuffCheckDebug`). `DeckOrbsBuffCheck`: a
  line per token (player, party1-4; a state driver shows a party line while the token exists) with `MAX` 6
  SecureActionButtons (type spell, unit = token, spell = top rank, written out of combat). An icon is there by
  alpha alone while `ns.HotBuffState(unit, e)` says "missing" (nil keeps the last answer for the same GUID); its
  mouse follows out of combat only. hots.lua hands out `ns.HotBuffEntries()` (the class's known `BUFFS` with
  names and top rank) and `ns.HotBuffState` (= `BuffState`) and no longer makes `kind = "buff"` entries - the
  code for that kind is still in the file, unreached. `hotBuffSlots` is gone (a saved `true` sets `buffCheck` once,
  layout.lua's Factory); the healer preset sets `buffCheck`. Deck Heal's buff round (`ns.HotRoundNext`) is
  unchanged. The same day the HoT window's slot order became HoTs and shield, heals, cures, resurrection (owner:
  "zuerst Instant Spells, dann Heals, dann Debuffer und dann Buffs"). Open: raid groups other than yours have no
  lines; the window shows nothing while the frames are unlocked and nobody lacks a buff.

- **Bags check (2026-11-23, owner: "checken wir mal das Taschen-Modul", then "Ja, bauen"; for 1.5.6, CHANGELOG
  section exists, uncommitted, untested in game)**: (1) bank.lua `ns.BankDeposit`: an item the bank cannot take
  (`Allowed` = `C_Bank.IsItemAllowedInBankType`, no place from `BankPlace`, or the put-down failed) is **held on
  the cursor through Blizzard's click** (`Hold`, `held`) so `UseContainerItem` finds the slot locked and does not
  use the item; core.lua's `PostClick` hook calls `ns.BankDepositDone`, which puts it back. A red line says why.
  Open: what the engine prints for the locked slot, and whether PostClick always follows. (2) bags.lua's window
  OnHide runs `C_NewItems.ClearAll()` - Blizzard's parked bag frames never fire OnHide. (3) `ns.IsSpecialBag(bag)`
  (core.lua; the family from `GetContainerNumFreeSlots`): the category view's empty stand-ins are bags / special /
  reagents, and `BankPlace` takes no free slot of a special bag. Open: whether Forever returns the family.
  (4) the bank's sort button hides without `C_Container.SortBank`. **The bank as one grid (the same day, owner:
  "bau das Bank-Raster"; untested in game)**: `bankGrid` (on, Bags page "Whole bank in one window") - with
  `playerBags`, bank.lua's `window.Layout` gives a section per tab (`OneGrid`, `TabTitle` = the bag's name), the
  tab icons stay as bag slots and no longer select, `ns.ApplyBankGrid`; `window.slotSum` against `SlotSum` in
  `RefreshBankChrome` lays the grid out again when a bank bag came or went. Still wanted (owner has not
  decided): partial stacks on deposit, a category for
  ammo and soul shards.

- **Auction prices, storage (2026-11-23, owner: "prüfe nochmal das Scannen des Auktionshauses", then "Ja, robuster";
  for 1.5.6, untested in game)**: the scan works in Forever - the owner's SavedVariables held a full scan of
  2026-11-16 (about 2400 items). auction.lua's header section "Where the prices are kept":
  `ahPrices[<realm>-<Alliance|Horde|Other>] = { time, prices, old, oldTimes }`; `Save` carries what the last scan
  did not see into `old` for `KEEP` 30 days, moves the old `<realm>` store to the character's key at the first
  scan, and puts a scan under a quarter of a store younger than a week into `<realm>-Other` (`SmallScan`, taken
  for the neutral house). `D.AuctionPrice` looks in the own store, then the realm's others (`Stores`, cached).
  The storage part was run outside the game (lupa). Open: whether Forever has separate houses at all.
  **Auction value on loot (the same day, owner: "Ja, Beute-Wert"; untested in game)**: `D.AuctionWorth(link,
  count)` in auction.lua (text or nil; option `ahLoot`, on, in DEFAULTS and `LOOT_KEYS`, checkbox in the Auction
  house section of the Loot page; nil for a secret link or count). loot.lua: `r.worth` on the window's rows and
  the feed's rows (`Worth(slot, ...)`, item slots only); lootroll.lua: `r.worth` left of the time. **Junk guard (the same day, owner:
  "bau den Händler-Schutz"; untested in game)**: merchant.lua `Junk` / `SellAround`, option `junkGuard` (on) -
  a grey item with an auction price of `GUARD` 2 times the merchant's (or no known merchant price) is kept; while
  one is in the bags the rest is sold by `PickupContainerItem` + `PickupMerchantItem(0)`, twelve a visit. **Open:
  whether Forever lets an addon sell that way** - if not, the item stays on the cursor, is put back, nothing is
  sold and the chat says so; then the guard can only skip the whole sale. **Bag group "For the auction house" (the
  same day; untested in game)**: bags.lua `ForAuction` in `Categorize` (after junk, new and quest): not bound and
  the stack's scan value at least `auctionGroupGold` (1); `auctionGroup` (on); both on the Bags page under
  "Auction prices"; a finished scan requests a layout. `valuableGold` defaults to 5 g since the same day (owner: "Ja, 5 Gold";
  slider 1-500; a saved 100 is lowered once, flag `valuableLowered`). **Auction watch (the same day, owner:
  "eine Art Fenster mit Beobachtung der AH-Preise"; untested in game)**: hub file `ahwatch.lua` (after auction.lua
  in the toc - a new file, the client needs a restart; its header has the design). `DeckUIForeverAuctionWatch`,
  movable "Auction watch" (`PAGE_FRAMES.Loot`), `/df watch [link|id]` (`D.AuctionWatchCommand`), dock button
  "auctionwatch" (order 4, option `ahWatchDock`, on). `ahWatchItems` (12 at most) and
  `ahHistory[store][itemID] = { t, p, ... }` (30 points) are data, in `HUB_SKIP`; a point is added by the
  `D.OnAuctionPrices` callback for a price younger than 120 s. auction.lua exports `D.AuctionStoreKey` and
  `D.AuctionScanAge`. The history is the price history idea, for watched items only.
  **Rebuilt as a broker's desk on 2026-11-24 (owner: "wie ein Broker-Tool mit Diagrammen, Listen"; untested in
  game; the first small window was seen in game that day)**: three tabs of twelve lines each, no scrolling -
  Watched, Movers (`D.AuctionMovers`: auction.lua's `Movers(before, after)` in `Save`, six up and six down
  stored flat as `store.movers` with `store.prevTime`), My bags (unbound items by scan value) - and a pane for
  the picked item: `Plot` draws `Points(itemID)` (history, else a mover's two scans, else the one price) with
  `chart:CreateLine` and dot textures, an average line from three points, five figures and a verdict (`CHEAP`
  0.85 / `DEAR` 1.15 against the average). `Points`, `Summary`, `ChangeText` and `Movers` were run outside the
  game (lupa). Open: whether `CreateLine` draws in Forever (the dots show either way) and the look. Ideas the
  owner has seen and not yet picked: the bags'
  value per character in Week, a price history.

- **Profile load on a new character: ADDON_ACTION_BLOCKED on `Reload()` (owner 2026-11-24, 1.5.5)**:
  `D.LoadProfile` ended in `C_UI.Reload()` straight from the dialog's click; refused on a character where the
  profile's modules were load-on-demand loaded inside the same call (**assumed** reason: the addon loads
  between the click and the reload - the other reload buttons, same dialog, work). The settings were already
  filled in, only the reload was missing. Now: `loadedNow` skips the direct reload after a module load, and in
  every case `D.NeedReload("profile")` plus, 0.2 s later, a `D.Dialog` "Reload now" whose click reloads.
  Untested in game.

- **Auction prices "völlig falsch" (owner 2026-11-24, open)**: no example yet. The saved data read outside the
  game shows nothing systematic (kept price = lowest buyout / count per item ID; basics like linen, silk,
  copper steady between scans, others jump 10-50x both ways, as a lowest listing in a thin house does; one
  listing at 9,999,999g). Forever's realm name is an empty string now (`GetRealmName()` - keys "Kalroth-",
  store "-Alliance"; the store "CAMWOWEU4Realm5PvE" of 2026-11-16 is no longer read), which is consistent, not
  the cause. Built to find it: `/df ah <item link or ID>` (`D.AuctionCheck`) prints the kept price and, with
  the scan's list still in the client, that item's listings. **Owner's example the same day: Earthroot,
  "mehrere Gold ein Stack"** - saved 25s a piece (99c on 2026-11-16), and Silverleaf, Mageroyal, Briarthorn,
  Bruiseweed absent from the scan though seen hours before; the store held 2,608 "older kept" items beside
  2,993 scanned after two days. Read as: every scan was a part of the house. **Cause, confirmed by the owner's next scan ("jetzt hat er viel mehr gescannt"; prices not yet compared)**:
  `BeginRead` read at the first sign of the list (the event or the one-second poll) while it was still
  arriving. Changed: `BeginRead` now watches `GetNumReplicateItems` and reads once it stood still for
  `SETTLE` 3 s (cap 120 s, `settling`, status "Receiving the listings ... N"); `ReadSlice` follows a list
  that grows later; the store keeps `listings` (shown by `/df ah` and the status line). If the next scans
  still differ wildly in listings or keep thousands of "older" items, the game itself sends a part only -
  then merge scans instead of replacing, or take a sturdier price than the lowest.

- **Module Chat (built 2026-11-24, owner: "lass uns mal am Chat arbeiten", asked and picked all four: look,
  comfort, highlighting and filtering, Steam Deck; for 1.5.6, untested in game)**: `DeckUIForever_Chat`
  (LoadOnDemand, `DeckUIForeverChatDB`, off by default; junction in the client's AddOns made the same day; core.lua's
  header has the design). Hub: `Chat` in `MODULE_ADDONS`/`MODULE_ORDER`/`MODULE_TITLES`/`MODULE_OFF_BY_DEFAULT`,
  both description tables, `START_GROUPS` (Bags and info), `PAGE_GROUPS` (Info), `/df chat` (`D.PrintChat`),
  `release-common.ps1`, README. Blizzard's chat frames are never rebuilt or reparented. **style.lua**: textures
  of theirs emptied with `SetTexture(nil)` (`CHAT_FRAME_TEXTURES`, the tab's and the edit box's parts - no way
  back without a reload), `frame.deckPanel` a texture of the chat frame, the side buttons and
  `ChatFrameNButtonFrame` held at alpha 0 by a SetAlpha post-hook (`Hold`), post-hooks on `FCFTab_UpdateColors`
  and `FCF_SetChatWindowFontSize`; device keys `sizeOn`/`fontSize`/`editScale` (Deck 16 and 1.2).
  **text.lua**: `frame.AddMessage` wrapped on every chat frame but ChatFrame2, only once a rewriting option is
  on; a secret or non-string text is handed on unread, `Rewrite` runs in a pcall (short channels, addresses as
  `|Haddon:DeckUIForever:url:...|h` links answered by the `SetItemRef` EventRegistry callback with a copy box,
  keywords of three letters or more in gold through `OutsideLinks`); the alert is a frame of ours on the
  CHAT_MSG events; the repeat filter is a message event filter keyed by line ID. `Rewrite` was run outside the
  game (lupa). **phrases.lua**: `DeckChatPhrases`, movable "Chat phrases", six buttons, `SendChatMessage` to
  instance group / raid / party / say. The time stamps are the game's CVar `showTimestamps`, class colours
  `SetChatColorNameByClass` once per click. **Open, in this order**: whether the wrapped AddMessage causes
  errors with secret chat lines in a fight or instance (`/df chat` counts "handed on unread"), whether Forever
  knows the "addon" link kind (a click on an address would error if not), whether the texture and tab part
  names match Forever's chat frames, and whether the edit box keeps its scale.
  **Phrases with short words (2026-11-25, owner: "die Liste der Antworten ist noch sehr lang, in der Liste
  sollten Shorts sein ... wir geben schon ein paar vor und die kann man ändern"; untested in game)**:
  `phraseList` is now "short=sentence" pieces between semicolons (`ns.Phrases()` in phrases.lua; a piece without
  "=" takes its first word, 10 letters at most), a button is as wide as its short word. An untouched old
  default list is swapped for `ns.PHRASE_DEFAULT` at Init. config.lua: `PhraseRows`, six rows of two edit boxes
  (short word, sentence) saved on Enter or focus lost (`SavePhrases`; Escape drops the edit), button "Our
  sentences again". The same day: `phrasesSolo` became `phrasesAlone` (on - the row also shows without a group),
  `phrasesFit` (on: the row is as wide as ChatFrame1's panel, the buttons share it, follows OnSizeChanged) and
  `phrasesDock` (on: `Place` anchors the row under ChatFrame1 and hides it while the edit box has focus - the first build stepped below the edit box on `IsShown`, which is true while invisible, and covered the info bar; off, the
  movable's saved place). All three untested in game.
  **whisper.lua (same day, owner: "kleine Chatfenster für Whisper, die aufgehen")**: frames of ours, nothing of
  Blizzard's (the whisper still shows in the chat; the game's own "new tab" whisper mode is not used). Anchor
  `DeckChatWhispers` (movable "Whisper windows", always shown, no mouse), up to four windows `DeckChatWhisperN`
  stacked upwards, each a ScrollingMessageFrame and an EditBox without auto focus (Enter sends and drops the
  focus). `talks[key]` keeps 60 lines per conversation for the session only, key = full sender name or
  `bn<id>` (13th event argument; answer through `C_BattleNet.SendWhisper`/`BNSendWhisper`). A fifth
  conversation takes the window quiet the longest. Each window drags by its title bar (owner: "frei
  verschiebbar") and keeps the place per device and window number (`whisperPlaces`, UIParent units; settings
  button "Windows back into the stack"); unplaced ones stack at the anchor. Secret sender: no window (counted in `/df chat`); secret
  text: handed to the window unread in a pcall, a note is kept in its place. Options `whispers` (on),
  `whisperWait` (off: new windows wait for PLAYER_REGEN_ENABLED), device key `whisperScale` (Deck 1.2). The
  open/reuse/send/wait logic was run outside the game (lupa). **Invite button (2026-12-01, owner: "in das
  whisper fenster einen invite button einbauen"; owner's test the same day: "Getestet, geht")**: a "+" left of the "x" in the title bar,
  `Invite(talk)` - `C_PartyInfo.InviteUnit` (fallback `InviteUnit`, pcall'd) with the sender's name, for a
  Battle.net friend the WoW character from `C_BattleNet.GetAccountInfoByID(id).gameAccountInfo` (name-realm);
  the result or the reason it failed is a note line in the window. **Open**: whether the events carry the Battle.net
  id where expected, whether a sent whisper is allowed from our edit box in an instance, how the windows sit
  on the Deck's screen.
  **tabs.lua (2026-11-25, owner: "dünne farbige Reiter über dem Chat ... nach der Farbe des Chats anordnen,
  Grün = Gildenchat, Blau = Gruppe ... als Option Standard und unserer"; untested in game; the file's header has
  the design)**: `DeckChatTabs`, a row of our buttons over ChatFrame1 - All, Guild, Party, Raid, Whisper, Say,
  Channels in `ChatTypeInfo`'s colours, then a grey one per other docked window (`GENERAL_CHAT_DOCK.
  DOCKED_CHAT_FRAMES`, picked with `FCF_SelectDockFrame`). No window is made: ChatFrame1's `AddMessage` is
  wrapped (`Wrap`, only passes through while `tabs` is off), every line is sorted by the fifth argument
  (`info.id` -> `byId` from ChatTypeInfo, digits cut so CHANNELn is one group; without an id by colour) and kept
  (`lines`, 600); a tab `Clear`s the window and writes its group back through the wrapped function (`Replay`).
  Untyped lines (print) show in every tab, typed ones without a tab (system, loot) in All only. Blizzard's tabs
  of docked windows are held out with `ns.Hold` (exported by style.lua). Keys `tabs` (on), `tabLabels` (on),
  `tabsType` (on: Guild/Party/Raid/Say set the edit box's chat type, pcall'd, `SetChatType` or the attributes),
  device `tabScale` (Deck 1.3). A right click runs the Blizzard tab's own OnClick with "RightButton". The
  filter was run outside the game (lupa). **Owner's first test, 2026-11-25: guild lines stood in All, the Guild
  tab was empty.** Read against the `forever` branch of Gethe/wow-ui-source the same day
  (Blizzard_ChatFrameBase: Mainline/ChatFrameOverrides.lua `MessageEventHandler` ends in `self:AddMessage(msg,
  info.r, info.g, info.b, info.id, accessID, typeID, event, eventArgs, MessageFormatter)`, Camelot adds nothing
  to it; Blizzard_SharedXML/ScrollingMessageFrame.lua: `AddMessage`, `Clear`, `GetMessageInfo`,
  `RemoveMessagesByPredicate` are plain Lua on a circular buffer of 120; `ChatFrameEditBoxBaseMixin:SetChatType/
  SetStickyType/UpdateHeader`, `FCF_SelectDockFrame`, `FCFDock_GetSelectedWindow`, `GENERAL_CHAT_DOCK.
  DOCKED_CHAT_FRAMES`, `isDocked`, `FCF_Tab_OnClick` all exist). The source gives no reason for the failure;
  the one piece that cannot be read is the engine's `GetChatTypeIndex` behind `info.id` (two types sharing an
  id would overwrite `byId`). `GroupOf` now sorts by the **event's name first** (`CHAT_MSG_GUILD` -> guild),
  then the id where it names a tab, then the colour; `Replay` counts failed writes. `/df chat` prints how the
  lines were sorted, the replay count with the last error, and GUILD's id and colour. **Owner's second test the same day: \"jetzt gehts\".** The same day (owner: "im All-Reiter keine Whisper mehr bitte"): `Fits` keeps the
  whisper group out of "All" (no option; the Whisper tab lights up instead; untested in game). **Open**:
  whether the right click opens the menu, the bar over the combat log's filter row, and that
  `Clear` drops what the window held before the tabs were switched on.

## Quality check (2026-12-01, owner: "prüfe das ganze Addon ... was man noch zusammenlegen kann")

- `QUALITAET_BERICHT.md` (German): every Lua file read by four parallel readers, nothing run in game. Part 1 bugs,
  part 2 dead code, part 3 what can be merged (hub building blocks `D.Secret`/`D.Plain`, `D.ModuleInit`,
  `D.AfterCombat`, `D.HoldFaded`, `D.Outline`, `D.Window`, the shared slot look, the Orbs heal kit), part 4 the order.
- **Step 1 done the same day (owner: "Ja, Schritt 1"; uncommitted, untested in game)**: Nav's `PAGE_RESET` keeps
  `waypoints`; Orbs DEFAULTS got `hotExclude = true` and `buffBarCombatKeep = false`; party.lua/raid.lua set the holders'
  size and scale and the party test layout inside `ns.OutOfCombat`; layout.lua's `OutOfCombat` prints its chat line only
  while `DeckUIForeverPanel` is shown; **`D.Money(copper)`** in the hub's core.lua (the first shared helper; mail.lua and
  restock.lua use it); merchant.lua's `SellJunkFromBags` (protected `UseContainerItem`) is gone, the fallback sells through
  `SellAround`; the compendium's `SetWaypoint` goes through `D.AddWaypoint` when Nav is loaded; bank.lua's one-tab heading
  is `TabTitle`; Week's dock badge (Great Vault) is gone; partyheal.lua's `PetUnit` maps `raidN` to `raidpetN`; Combat's
  mirror.lua holds Blizzard's bars at alpha 0 by a post-hook as control.lua does.
- **Step 2 done the same day (owner: "Gerüst raus" - Cross is not coming; uncommitted, untested in game; every changed
  file parses)**: **Cross is gone from the hub** - `MODULE_ADDONS`/`MODULE_ORDER`, `D.MODULE_TITLES` (unused),
  `D.ModuleAllowed` (it only gated Cross; its callers in core.lua, panel.lua's `ModuleState`, profiles.lua dropped it),
  `crossDeckOnly`, `migratedCrossPC` (core.lua's login now sets `modules.Cross`, `crossDeckOnly`, `migratedCrossPC` to
  nil), `D.SetCrossDeckOnly`, the pages `Cross`/`CrossController`, `PAGE_FRAMES`/`PAGE_RESET`/descriptions/`START_GROUPS`/
  presets entries, the toc Notes, README. **Statements above about Cross as a future module are history.** Also removed:
  Orbs `ns.HealPieces`/`HealPaint`/`PaintCalc`/`WatchCasts(everyone)`, ffstyle's `DeckBelow`/`DeckAbove` and `PointBars`'
  width, `ns.BlizzardRaidHidden`; Week's retail collectors and rendering (`RetailTop`/`RetailRight`/`RetailCells`, vault,
  `ns.Fmt` is `{ GREEN, GREY, Icon }`; `Snapshot` calls `ns.LearnWeeklies` and `ns.COLLECTORS` directly); Quests' hunt,
  guide/journey options, delve spells, `ns.WatchWidgetSet`/`sections`; Nav's Mists branches, compass `FlatBox` (now
  `D.FlatBox`), `ns.ActivateWaypoint`/`RemoveWaypoint`; Questing `ns.OutOfCombat`, `Chains.Before/Count`, `Data.Trivial`,
  `Own.Line`; `D.CooldownManagerStamp`, `D.ModuleState`; unused exports in Chat, Bags, Bars, Spec, Combat.
  `D.ProfileCodec` stays (the outside-the-game test hook). Committed as e055c70; owner's test: "alles passt".
- **Step 3 (same day, owner: "weiter mit Schritt 3"; uncommitted, untested in game; all changed files parse)**: the hub's
  core.lua has a block "Shared building blocks" - **use these, never a local copy, in new code**: `D.IsSecret(v)`,
  `D.Plain(...)` (no argument secret), `D.Ask(v)` (value or nil), `D.GamepadStyle()`, `D.FillDefaults(db, defaults)`,
  `D.WhenReady(addon, fn)` (a module's start: PLAYER_LOGIN or its own ADDON_LOADED), `D.AfterCombat(key, fn)`,
  `D.NoMouse(frame, on)` (one shared weak table of saved mouse states), `D.HoldFaded(frame, on, mouse)` (alpha 0 held by a
  SetAlpha post-hook and an OnShow hook), `D.Money(copper)`. Replaced: every Secret/Plain/Ask copy (Map keeps its
  `v ~= nil` wrapper), the startup block of eleven modules (Spec's `ev` lost its PLAYER_LOGIN branch), the DEFAULTS loop in
  Chat/Combat/Map/Nav/Pad/Tooltip (Questing's copies tables, kept), the faders of lootroll, mainmenu, Bars' override bar,
  Chat's `Hold` (a wrapper, still `ns.Hold`), Combat's control and mirror; mainmenu and infobars wait through
  `D.AfterCombat`; loot.lua's window box is `D.FlatBox`. **Left on purpose**: nameplates' `Cover` (an OnShow hook on
  pooled nameplate frames is a risk), actionbars/editmode/gamepad combat waits (extra logic), Pad's texture `Fade`,
  ahwatch/auction money formats, the colours named GOLD (they differ on purpose). New on Blizzard's GroupLootFrames,
  MicroMenu, OverrideActionBar, the chat buttons and tabs, LossOfControlFrame and the mirror timers: the OnShow re-zero.
  Committed as 7b7b534; owner's test: "alles passt".
- **Step 4 (same day, owner: "weiter mit Schritt 4"; uncommitted, untested in game; all changed files parse)**:
  **one combat queue in Orbs** - layout.lua's `ns.OutOfCombat(kind, fn)` now also takes partyheal.lua's cast buttons
  (`"partyHealSecure"` -> `SecureAll`) and buffcheck.lua's rows and spells (`"buffCheckRows"`, `"buffCheckSpells"`); their
  `pending*` flags and REGEN branches are gone, `ns.CombatWaiting(kind)` answers the debug prints. **The heal kit**:
  Orbs core.lua has `ns.PARTY_UNITS` (was heals `PARTY`, padheal `UNITS`, enemies `GROUP`) and `ns.DISPEL_FILTER` (heals,
  raid; `ns.HOT_DISPEL_FILTER` stays as an alias); debuffs.lua has `ns.SpellName/SpellIcon/Known/ListKey/RankIDs` (heals.lua
  keeps local aliases), `ns.EachListedSpell(text, fn)` (heals `CustomList`, padheal `ReadSpells`), `ns.SpellCooldown(spell,
  objects)` (heals `EntryCooldown`, padheal `SlotCooldown`), `ns.RoundCooldown(parent, alpha, reverse, size)`,
  `ns.KeyGlyph(parent, key, size, fallback)` (partyheal `Glyph`/`KeyPicture`, padheal's bar; the round tag's picture is
  still its own). padheal's `FriendKeys`/`ShiftKeys` are `ModifierKeys(friend)`. `ns.HotTopRank` keeps its own walk.
  **BuffState** reads a unit's HELPFUL list once per frame (`Scan`, cache `scans`, dropped on that unit's UNIT_AURA and
  wiped on REGEN_DISABLED/ENABLED and GROUP_ROSTER_UPDATE), the answers unchanged. Committed as dab16be; owner's test:
  "alles passt".
- **Step 5 (same day, owner: "weiter mit Schritt 5"; uncommitted, untested in game; a new texture in the hub - the client
  needs a restart)**: **the FFXIV slot look lives in the hub's widgets.lua**: `D.SLOT_MASK` (`DeckUIForever\textures\
  slot_rounded.tga`; the two identical copies in Bars and Pad are deleted), `D.SlotLook(b, { icon, slotAlpha, glows })`
  (mask, shade, outline, trimmed icon; with `glows` `b.DeckHover/DeckPushed/DeckChecked`, hover and checked driven there,
  the pushed glow left to the caller - Bars by the mouse and GLOBAL_MOUSE_UP, Pad by `SetButtonState`; returns mask,
  shade), `D.SlotSwipe(cd, alpha)`, `D.RecastLook(cd, ownsNumbers)` and `D.ApplyRecastNumbers()` (the recast timer, moved
  from Bars' `CooldownLook`; font object `DeckUIForeverRecastFont`). Bars' `Style`, the totem bar's `Dress` and Pad's
  `Dress` use them. **New**: the totem bar and Pad get the recast numbers' look (font, centre, whole seconds, GCD sweep
  only) with `ownsNumbers` false - whether numbers show there stays the game's countdown option, Bars' "Recast timer"
  switches only Bars' own slots.
- **Step 6 (2026-12-02, `/reload` is enough)**: **quest helpers in the hub's core.lua**: `D.QuestLevelColor(level)` (r, g,
  b, gold fallback) and `D.QuestLevelHex`, `D.QuestTagSuffix(tagID, tagName)` (one tag table; the name's first letter only
  when a name is passed), `D.QuestLogItem(logIndex, complete)` (link, icon), `D.PlayerMapPosition()` (mapID, x, y in 0..1,
  x/y nil without a position). Used by Questing `D.DecorateQuestTitle`, `Data.Suffix`, the compendium's level colour,
  Map's zone level colour, Quests `ns.QuestItem`, Questing's `ItemOf`, Nav `ns.PlayerPos` and record's `PlayerSpot`.
  **Compendium speed**: `Data.Quest` caches the merged record (`merged`, wiped by `Data.Reset`; `ns.Own.Touch` - every
  write to our own data goes through it - calls `Data.Forget(id)`); `Data.AllQuestIDs` is cached until `Data.Reset`; the
  search reads `Data.Name(id)` instead of merging records; the list's entries carry level and title read once for the
  sorts; `Own.Stats` counts again only when `statsDirty` (Touch, TouchNPC, Reload, a harvested line) and at most every 5 s;
  QUEST_DATA_LOAD_RESULT redraws the window at most once a second (the scan sends forty a second); the chains read a
  component's levels once and pick the lowest in one pass instead of sorting per step. **Fixed**: Questie's quest, NPC
  and object caches stored "none" while Questie was not bound yet, so a Questie that started late stayed empty for those
  ids. **Objective texts** go through `Own.Texts(list)` / `Own.GameObjectives(questID)` (detail page, log, scan, import).
  **Left as it is, on purpose**: Questie stays a live source beside the import (the report's "Questie only for the
  import" would drop its doable reasoning - breadcrumbs, exclusive groups, professions - and its Journey groups); the
  shape conversions stay with it.
- **Step 7 (2026-12-02, `/reload` not enough - new files, restart the game)**: panel.lua (1,639 lines) split into
  six files (see "The settings window"), nothing changed in behaviour. `/df` is tables instead of an if-chain,
  asked in the chain's old order (whole word, word with arguments - a prefix whose function is missing falls
  through to the pages as before -, debug report, page by name). The hub's `PAGE_FRAMES`/`PAGE_RESET` entries for
  Bars, Map and Tooltip are gone - the modules' config.lua set them and always overrode the hub's;
  `PAGE_FRAMES.Tooltip` moved into the Tooltip module (it had only the reset rule). The quality check's seven
  steps are done; still open from the report: `D.DATA_KEYS` (reset `keep` vs profiles' `MODULE_SKIP`), the
  `print` field for `D.RegisterModule`, the five Orbs timers into one, and the "noch offen" list of Part 1.

## Stats (2026-12-02, owner: "kannst du das Fenster nachbauen?" with a screenshot of a statistics window from the wowforever community; for 1.7.0; owner 2026-12-03 in game: "stats scheint zu funktionieren")

- `DeckUIForever_Stats` (LoadOnDemand, `DeckUIForeverStatsDB`, off by default; junction in the client's AddOns made the
  same day - the client needs a restart). Hub: `Stats` in `MODULE_ADDONS`/`MODULE_ORDER`/`MODULE_OFF_BY_DEFAULT`, both
  description tables, `START_GROUPS` (Bags and info), `PAGE_GROUPS` (Info, "Statistics"), `/df stats` (`D.PrintStats`),
  profiles' `MODULE_SKIP` (`chars`), `release-common.ps1`, README, CHANGELOG `## 1.7.0`. `PAGE_FRAMES.Stats` /
  `PAGE_RESET.Stats` come from the module's config.lua. Dock button "stats" (order 5).
- **Every number is the game's** (`GetStatistic`, `GetComparisonStatistic`); nothing is counted by us. The statistic IDs
  could not be confirmed for Forever (wowhead/wiki gave names only), so core.lua `Walk()`s every statistics category once
  (`GetStatisticsCategoryList`, `GetCategoryNumAchievements(cat, true)`, `GetAchievementInfo(cat, i)`) and `Resolve(key)`
  matches data.lua's lower-case English `names`, then the `find` pattern (`sum` adds all hits - raids entered), then retail
  IDs from memory (`ids`) - so on a German client only the keys with `ids` are found. `/stats ids` prints per key: by
  name / by id / not found, with the statistic's name; `/stats find <word>` and `/stats cats` list what the client has.
  **Fix data.lua from that printout.** `Parse` turns the game's text into a number: coin icons (`|T...GoldIcon`, or the
  atlas `|A:coin-gold`) into copper, else the digits; "--" is nil.
- Session gains (the green "+N"): `chars[key].session`, set on PLAYER_ENTERING_WORLD with `isInitialLogin` and not
  `isReloadingUi` (a /reload keeps it), `/stats session` restarts it. `chars[key].v` is the Characters tab's snapshot
  (on show, on logout, 3 s after quest/death/money/CRITERIA_UPDATE).
- Compare: `ns.Compare(unit)` - `SetAchievementComparisonUnit`, waits for INSPECT_ACHIEVEMENT_READY (GUID checked unless
  secret), then shows the window with `ns.other`; the window's hide ends it (`ClearAchievementComparisonUnit`). "With
  Inspect" (`withInspect`, on) is a post-hook on `InspectUnit`. Professions and skill lines are not shown for others.
- window.lua: 920x600 `DeckStatsWindow`, sky fill (`sky` night/day/plain, a vertical gradient), gold edge, portrait,
  five tabs (`ns.NewPage`), Me/Target/Refresh, four tiles, three columns of two boxes (`ns.SECTIONS`), footer (Sky,
  With Inspect, emote line). pages.lua: a scrolling table `NewList`; Dungeons & Raids and PvP = a statistics category
  by name or retail id (14807 / 21) with its children on the left; Skills = `GetProfessions` (fallback Classic's
  `GetSkillLineInfo`) and `GetSkillLineInfo` lines beside the Skills category (132); Characters = `ns.CHAR_COLS`.
- **Open, only the game answers**: whether Forever has the statistics API and the categories at all (`/df stats`
  prints MISSING otherwise), which names it uses, whether `GetStatistic` gives coin icons or atlases for gold, whether the
  comparison works on Forever's realms, and the look.
- **Tab "This week" (2026-12-03, owner: "bitte die weekly Seite ins Stat Modul integrieren"; seen in game the same day: "funktioniert, sieht gut aus")**: the
  Week module stays its own addon and keeps collecting; its window.lua puts headings, reset line and table on a
  `sheet`, and `D.WeekSheet(parent, snapshot)` moves the sheet onto Stats' page `week` (week.lua, centred, 696 wide)
  or back into `DeckWeekWindow` (nil parent). Week's `ns.Refresh` draws while `sheet:IsVisible()`. Week's
  `ns.Toggle` (/week, dock, key binding, its settings button) calls `D.StatsWeek` when Stats is loaded, so the
  standalone window only shows with Stats off. With Week off the page offers "Turn on the module Week"
  (`D.SetModuleEnabled`). The table keeps Week's grey look inside Stats' night fill.

## Audit

A scripted pass over the repo (2026-11-05, script in the session's scratchpad, easy to rewrite): syntax of
every Lua file, toc entries against the folders and orphans, the toc headers, old names in code, `ns.`/`D.`
names used but never defined, `D.MODULE_ADDONS` against the folders and `release-common.ps1`,
`D.MakeMovable` keys against `D.PAGE_FRAMES`, hub options against `DEFAULTS`. What it still lists is
meant: Cross's placeholders (`DeckUIForever_Cross` folder, "Cross Hotbar" frame, `DeckUIForeverCrossDB`),
Week's retail fallbacks (`RetailTop`/`RetailRight` and the data they read, only run without
`ns.DetailsTop`/`ns.DetailsRight`), Quests' guarded `ns.ApplyGuide`/`ns.ShowJourney`, and `ns.oUF`, which
the embedded oUF sets.

## Release

`release-common.ps1` lists the addon folders (`$addons` - add a module there and
to `D.MODULE_ADDONS` when it is ported), `package.ps1` builds `dist\DeckUIForever-<version>.zip` with the
folders at the top level, `bump-version.ps1 <version> [-Interface 16002]` raises the `.toc` headers,
`changelog.ps1` takes the `## <version>` section of `CHANGELOG.md`. The workflow
(`.github/workflows/release.yml`) uploads on a `v*` tag through `upload-curseforge.ps1`; it needs the
secret `CF_API_TOKEN` and the repository variable `CF_PROJECT_ID`. The repository is
`https://github.com/JonasAudren/DeckUIForever` (public, made 2026-11-05, `origin`); the CurseForge project
is `https://www.curseforge.com/wow/addons/deckuiforever`, id **1784984** (`## X-Curse-Project-ID` in the
hub's toc, made 2026-11-05); the secret and the variable in the GitHub repo are the owner's to set. The tag's suffix decides the release type (`-beta`, `-alpha`, none = full release).

## Open, in order (DECKUIFOREVER_BERICHT.md section 7)

0. The probe ran on 2026-11-05 (build 70790, PC, keyboard style): section 8 of the report has the
   answers, `tools/probe_2026-11-05.json` the raw data. Still open from it: the Deck in the gamepad
   style, secure wrap scripts (the probe's test was inconclusive), professions and currencies on a
   higher character. To run it again: `..\DeckUI\tools\forever\DeckUI_Probe` is a junction in the
   client; log in, `/reload`, then `python ..\DeckUI\tools\forever\readprobe.py <scratch>` with
   `foreverscan.json` in that scratch folder (made by `foreverscan.py`, needs the two UI source trees).
1. Hub - done and loaded in game on 2026-11-05 without Lua errors (settings window, nameplates, loot,
   server info ticked by the owner). `auction.lua` and `auctionstyle.lua` hook `Blizzard_AuctionHouseUI`,
   and **that is Forever's auction house** (retail's frame, a Camelot `Blizzard_AuctionData.lua` for the
   categories); the probe's nil `AuctionHouseFrame` was the load-on-demand addon not loaded yet, and
   `IsUsingLegacyAuctionClient` is a Classic global nothing reads here. The first reading of 2026-11-05
   ("legacy auction house, dead weight") was wrong. The scan button at an auctioneer is untested in game.
2. Orbs, Map, Nav, Tooltip - done and tested in game 2026-11-05 (PC; the Deck and a rogue's combo
   points still untested).
3. Spec, Bags, Quests - done and tested in game 2026-11-05 (PC, a low-level priest: bags, keyring,
   bank bag slots, tracker; a timed quest and dual talents not yet seen).
4. Cross - after the style decision; totem bar, Forever's default bindings. **The Deck run (the probe in
   both interface styles) is postponed until the owner says so (2026-11-05) - do not ask for it.** The
   keyboard-style path (Cross as in retail, the PC's own bindings) can be ported before that; only what
   the Deck does with Blizzard's gamepad style waits.
5. Week - done and tested in game 2026-11-05 (level 6: Legacy 0/90, PvP rank 0/14, four factions).
   Still to see on a higher character: currencies, lockouts, dailies; world bosses by `/week record`.
6. **Released**: v1.0.0 on 2026-11-05 (tag, Release workflow, CurseForge file id 9452977, game version
   1.60.1 id 17053 / type 88568). Next versions: `bump-version.ps1`, a `## x.y.z` section in CHANGELOG.md,
   commit, tag. Then the Deck test.
   **Released**: v1.1.0 on 2026-11-05 (the stance, pet and totem bars, the Classic helpers, the group
   listing, five debuffs; tag push, Release workflow run 42079272178, CurseForge file id 9456774). The bars,
   the helpers and the listing window were not yet seen in game (the priest has no forms, pet or totems).
   **Released**: v1.2.0 on 2026-11-06 (your HoTs, the kept columns, the idle and preview switches; tag
   push, Release workflow run 42253563550, CurseForge file id 9477126). The HoT window, the idle switch
   and the "forbidden hook" fix were seen in game by the owner that day ("seems to all work"); the kept
   columns were not yet.
   **Released**: v1.3.0 on 2026-11-07 (the Pad module, the D-pad in our windows, the party HoT window with
   round icons, click to cast, the controller glyphs, the debuff icon mode, the simpler settings window; tag
   push, Release workflow run 42391059063, CurseForge file id 9495157). Seen in game before the release: only
   the HoT window's round icons ("viel besser"); Pad, the D-pad windows, the healer mode, the glyphs, the
   debuff icon mode and the new menu were not.
   **Released**: v1.4.0 on 2026-11-08 (the Questing module with the compendium, own quest data, the scanner and
   the Questie import, the dock, the map level ranges, the HoT window's raid order and the stranger switch,
   the fixes for the kept columns, the parchment ink beside the map and the healer mode's self-target line;
   tag push, Release workflow run 42503430872, CurseForge file id 9513060, game version id 17053). Seen in game before:
   Questie's start with the module on, the import, the compendium with and without Questie, the light quest
   details, the transparent self-target line. Not seen: the guided import's dialogs, the NPC dialog autopilot,
   the reward marks, zone tracking, the quest item key, the dock, the map level range.
   **Released**: v1.4.1 on 2026-11-10 (the HoT window's optional parts - health capsule, status words, range,
   removable debuffs, missing buffs, heal/cure/resurrection buttons, own spells, cooldown timers, MP5 line, pet
   lines, raid table, the HoT warning -, the Bars recast timer, the sync switch, the bank fix, the auction scan's
   longer wait; tag push, Release workflow run 42851899671, CurseForge file id 9543697, game version id 17053).
   Seen in game before by the owner (screenshots): the health capsule, the pet lines, the cure and resurrection
   conditions ("schon sehr gut"), the MP5 line. Not seen: the MP5 five-second clock's last fix (mana drop / cached
   costs), the cooldown timers, the auction scan's wait, the sync switch.
   **Released**: v1.5.0 on 2026-11-11 (Deck Heal, the "Hidden settings" page, the camera button, friendly
   FFXIV nameplates, the highest rank on the HoT window's cast buttons, the bank's UseContainerItem fix, the
   party/raid frame setup after a fight; tag push, Release workflow run 43055679670, CurseForge file id 9559840,
   game version id 17053). Seen in game before by the owner: only the friendly nameplates (a screenshot). Not
   seen: Deck Heal, the hidden settings (`/df cvars` says which Forever knows), the camera limit, the bank's
   own deposit on a right click (and withdrawing with a nil bank type), the rank fix (`/orbs hots` prints the
   rank), the late frame setup.
   **Released**: v1.5.1 on 2026-11-12 (the guided settings window - Start page with presets, important options
   first, search, short sidebar -, the HoT window's tank/healer/damage order and the new buff check, friends as
   names only in instances, the bank's bag-cost error, Deck Heal on the friend-targeting button, the Deck test
   on the PC; commit 41c3f7d, Release workflow run 43247349313, CurseForge file id 9575565). Seen in game before
   by the owner: the settings window opens and looks right (after the `insert` fix). Not seen: the presets, the
   search, "All options" on every page, the bank fix, the name-only plates, the role order (does Forever hand
   out roles?), the buff check.
   **Released**: v1.5.2 on 2026-11-12 (Deck Heal's second set of spells on R, the heals weakest first; commit
   83f5891, Release workflow run 43319871985, CurseForge file id 9582528). Seen on the Deck before by the owner:
   Deck Heal itself ("scheint gut zu gehen", 1.5.1). Not seen: the second set, the new order.
   **Released**: v1.5.3 on 2026-11-16 (Deck Heal by role, the second set on by default, aiming at friends, the
   cockpit bar, the spell icon feedback, the buff and resurrection round, the HoT window in place of the party
   list, the mana line, `/df vibrate`; commit 51674cc, Release workflow run 43904280958, CurseForge file id
   9650419). Seen in game before: nothing of it - the owner played a dungeon with 1.5.2 on the Deck ("läuft gut")
   and asked for these. Not seen: all of the above; the open questions stand in the Deck Heal section.
   **Released**: v1.5.4 on 2026-11-17 (GitHub issue 1: switches for the player and the target frame, incoming
   heals on the health bar; the buff window in place of the HoT window's buff slots, the HoT slot order,
   repeatable quests left alone, the eight fixes of MODUL_CHECK_BERICHT.md, the mana line by class where the
   maximum is secret; commit b41dfec, Release workflow run 44124404587, CurseForge file id 9668846). Seen in
   game before: nothing of it; the owner reported the mana line missing for the party the same day and the
   class fallback is a guess at the cause (`/orbs hots` prints the mana answers per member).
   **Released**: v1.5.5 on 2026-11-22 (profiles, the Combat module, totem timers (issue 2), Blizzard's Cooldown
   Manager in our look, the debuff window's two Cooldown Manager options, the HoT window's bar sizes, incoming
   heals and anchor fix, the loot roll window's move fix and the heal bar's second source (issue 1); commit
   3a24222, Release workflow run 45039031647, CurseForge file id 9753081). Seen in game before by the owner:
   everything except the totem timers (owner plays a priest) and, unreported, whether the capsule look of
   Blizzard's buff bars pleases. Replies posted the same day on issue 1 (issuecomment-7081412212) and issue 2
   (issuecomment-7081412460); both issues stay open until the reporter has tested.
   **Released**: v1.5.6 on 2026-11-25 (the Chat module with tabs, quick phrases and whisper windows, the auction
   watch, auction values on loot, the junk guard, the bags' auction group, the bank as one grid, the auction
   scan and storage fixes, the profile reload fix, the bank deposit fixes, the loss-of-control fixes; commit
   feb132c, Release workflow run 45651388415, CurseForge file id 9811677). Seen in game before by the owner: the
   chat tabs ("jetzt gehts"), the phrase bar in a group, the small auction watch window, the fuller auction scan,
   Blizzard's loss-of-control alert gone. Not seen: the time on our loss-of-control display, "All" without
   whispers, the phrase bar's short words / dock / width, the whisper windows, the broker's desk, the junk
   guard, the bank grid, the auction value on loot, the profile reload dialog.
   **Released**: v1.6.0 on 2026-11-26 as a FULL release, at the owner's word ("Volles Release" - a beta was
   recommended and declined): the heals on the party list (partyheal.lua), the debuffs on the enemy list, the
   HoT window and the debuff window removed (commit 8c911d8, Release workflow run 45849133911, CurseForge file id
   9828801). **Nothing of it had run in the game at release, not even a login** - only the static checks
   (every file parses, no undefined `ns.` name, the audit). The first /df errors after this release are the
   first evidence there is; the open questions stand in the three sections of 2026-11-26.
   **Released**: v1.6.1 on 2026-11-30 at the owner's word ("Ja, veröffentlichen"): the missing buffs on the
   party rows (the buff window removed), enemy casts on the enemy list, the action bars' drag fix (a CurseForge
   comment), the raid layout's login error, the battleground target name error, the navigation target under a
   battleground's score, the dispel frame on raid tiles (commit 235c685, Release workflow run 46406030188,
   CurseForge file id 9929533). Seen in game before by the owner: the drag fix ("Getestet, passt"). Not
   recorded as seen: the buff icons on the rows, the enemy casts, the four other fixes.
   **Released**: v1.6.2 on 2026-12-02 at the owner's word ("Release 1.6.2 machen"): the whisper window's invite
   button and the quality check's seven steps (fixes, dead code and Cross removed, hub building blocks, Orbs kit,
   shared slot look with recast numbers on the totem bar and Pad, compendium speed, panel.lua split; commit
   3c02599, Release workflow run 46841742367, CurseForge file id 9964557). Seen in game before by the owner: every
   step ("Getestet, alles passt" after each) and the invite button. Release comment at
   dist/release-comment-1.6.2.md.
   **Released**: v1.7.0 on 2026-12-03 at the owner's word ("als 1.7.0 veröffentlichen"): the Stats module with
   the "This week" tab, the consumables row (best of each kind, Conjure Water/Food, buff slots), quest items in
   the tracker only, the /df errors load-time fix; click-to-target on the enemy list was tried and removed before
   (commit 0799899, Release workflow run 47159344019, CurseForge file id 10014579). Seen in game before by the
   owner: all of it. Release comment at dist/release-comment-1.7.0.md.

## Consumables row (2026-12-03, owner: "ein kleines Consumable-Fenster ... immer das beste Consumable einer Art ... als Mage ein extra Knopf zum Wasser herzaubern"; for 1.7.0, untested in game)

- `DeckUIForever_Bars/consumables.lua` (toc after totem.lua; a new file, the client needs a restart), option
  `consumables` (off, live, `ns.ApplyConsumables`; Bars page under "Other bars"; Move name "Consumables"; follows
  bar scale and opacity through `ns.ApplyBars`/`ns.extraRows`). Six SecureActionButtons (type item, `item:ID`) for
  food, drink, health potion, mana potion, healthstone, bandage - only the kinds you carry show - and for mages
  `DeckUIForeverConjureWater` (type spell, the highest "Conjure Water" rank in the spell book by subtext).
- **Kinds are read from the English tooltip** (`C_TooltipInfo.GetBagItem`, "Use:" lines with "Restores", once per
  item ID in `known`): seated + health = food, seated + mana = drink, health/"life" unseated = potion (or healthstone
  by name), mana unseated = mana potion (mana gems too), "Heals N damage" = bandage. Best = most restored within your
  level, ties: conjured first, then the smaller stack. A non-English client would find nothing.
- Choice and layout out of combat only (`pending`, PLAYER_REGEN_ENABLED); in a fight counts and cooldowns update,
  an empty slot greys. Bag events scan once per 0.3 s. `/df bars` prints the picks (`ns.PrintConsumables`).
- **First test (same day): no row, a "Lua error was caught" line, `/df errors` empty.** Two bugs: (1)
  `D.SlotLook(b, { glows = true })` hooked `SetChecked`, which a plain Button lacks - the error stopped
  consumables.lua at its first slot; SlotLook now hooks only when `b.SetChecked` exists. (2) errors.lua: errors
  raised while core.lua's ADDON_LOADED loads the modules (before errors.lua's own ADDON_LOADED) were saved with no
  session and pruned at once; they now get the current session. **Errors at a module's file load were invisible
  in `/df errors` before this fix.**
- **Second round (same day; owner: food shows after the reading fix, "conjure food nicht ... Tränke, Flasks, Essen
  etc einbinden")**: "Use:" is found anywhere in a line, an item without a Use line is not remembered (read again
  next scan); `/df bars` lists every consumable with what was read. `SPELLS` = Conjure Water and Conjure Food
  (`spellSlots`, `TopRank`). Buffs (`kinds.buff`): elixir/flask/scroll by `Enum.ItemConsumableSubclass` or by name,
  a potion that restores nothing, food whose Use line says "well fed"; one slot each (`buffSlots`, eight at most,
  by name, the best food not twice), option `consumablesBuffs` (on). Three groups with a wider gap: best, spells,
  buffs. Seen working in game the same day (owner: "funktioniert").
- **Open, only the game answers**: Forever's exact tooltip wording (healthstone "life"?), whether mana gems should
  count as mana potions, the default place (bottom centre, 260 right of the middle, 130 up).


## Quest item in the tracker only (2026-12-03, owner: "wir haben doppelte quest items", then "bitte andersrum das questitem in die liste integrieren damit wir weniger fenster haben"; untested in game)

- The Questing module's quest item button (`DeckQuestingItem`, questitem.lua) is no window any more: alpha 0, no
  mouse, no Move entry ("Quest item" left `D.PAGE_FRAMES.Questing` and `MakeMovable`; the per-device `itemScale`
  slider is gone, the key stays in the defaults table unused). It still picks the item and the CLICK binding "Quest
  item: use it" still clicks it. The items stand on the Quests tracker's lines as before; `ns.QuestItem` (Quests
  core.lua) now carries `questID`, and the tracker button of the key's quest shows the key's name top left
  (`b.key`, `D.QuestItemKeyLabel(questID)`). The key calls `D.QuestsRequestUpdate` when its quest or its key
  changes. Option `questItem` reads "Quest item key". An interim build the same day did the opposite (the tracker
  left the key's item out) - the owner wanted fewer windows.
