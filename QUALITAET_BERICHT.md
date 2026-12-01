# Qualitäts- und Zusammenlegungs-Check DeckUIForever (01.12.2026)

Gelesen wurde jede Lua-Datei des Hubs und der 13 Module, rund 38.000 Zeilen ohne `libs`. Vier Leser liefen parallel. Drei Funde habe ich danach selbst im Code nachgeprüft, die anderen stammen nur aus deren Bericht. **Im Spiel lief nichts davon.**

Kennzeichnung:
- **bestätigt:** im Code zu sehen (mit ✔ = von mir nachgeprüft)
- **vermutet:** wahrscheinlich, aber nicht sicher

Punkte aus `MODUL_CHECK_BERICHT.md`, die noch offen sind, stehen am Ende von Teil 1 nur als kurze Liste.

---

## Teil 1 – Fehler

### Sofort beheben (klein)

| # | Wo | Was | Status |
|---|---|---|---|
| 1 | `panel.lua:431` | **„Defaults“ auf der Nav-Seite löscht alle gespeicherten Wegpunkte.** `PAGE_RESET.Nav` hat kein `keep = { waypoints = true }`. | bestätigt ✔ |
| 2 | `Orbs/layout.lua` DEFAULTS | Der Standardwert für **`hotExclude`** fehlt. Die Checkbox zeigt deshalb „aus“, obwohl die Funktion aktiv ist (heals.lua:184 liest nil als an). Auch der Standardwert für `buffBarCombatKeep` fehlt. | bestätigt ✔ |
| 3 | `Orbs/party.lua:423-445`, `raid.lua:458-473` | `partyHolder:SetSize`/`SetScale`, `raidHolder` und `LayoutTest` laufen **ohne Kampfschutz**. Die Holder sind durch die sicheren Header geschützt. Bei einer Layoutänderung im Kampf droht daher „Aktion blockiert“. `ApplyPartyLayout` kann auch von selbst über SPELLS_CHANGED anlaufen (partyheal.lua:1029). | bestätigt ✔ |
| 4 | `mail.lua:120`, `restock.lua:34` | Beide rufen das globale `GetCoinTextureString` auf, das es in Forever nicht mehr gibt. Beträge erscheinen deshalb als „12345c“. | bestätigt ✔ |
| 5 | `merchant.lua:54-67` | `SellJunkFromBags` ruft `C_Container.UseContainerItem` auf. Laut Zeile 78 derselben Datei ist das in Forever geschützt. Der Ausweg ist damit tot oder kaputt. | bestätigt ✔ |
| 6 | `Questing/compendium.lua:603` | Der Wegpunkt aus dem Kompendium geht verloren, wenn Nav im Routenmodus läuft oder schon 50 Punkte hat. Außerdem heißt er dann „Zone 45.2 67.8“ statt wie der NPC. **Fix:** mit Nav `D.AddWaypoint(map, x, y, name)` aufrufen, nur ohne Nav den Pin direkt setzen. | bestätigt |
| 7 | `Orbs/core.lua:400` | Ein automatischer Aufruf im Kampf schreibt „takes effect after combat“ in den Chat, obwohl der Spieler nichts geändert hat. Auslöser sind padheal (GROUP_ROSTER_UPDATE, SPELLS_CHANGED, Stilwechsel) und partyheal (`Relayout`). **Fix:** `ns.OutOfCombat` bekommt einen Leise-Schalter. | bestätigt |
| 8 | `Bags/bank.lua:156` | Bei einer Bank-Tasche pro Seite bleibt die Überschrift leer, weil `tab.name` in Forever leer ist. **Fix:** `TabTitle` verwenden, wie im Raster. | bestätigt |
| 9 | `Week/window.lua:608-637` | Das Dock-Abzeichen liest `snap.vault`, das kein Forever-Sammler schreibt. Es bleibt daher immer leer. | bestätigt |
| 10 | `Tooltip/lines.lua:16` vs `extras.lua:443` | Zwei gleichnamige Listen für „gestaltete Tooltips“. Die Vergleichs-Tooltips bekommen dadurch den Rand, aber keine AH-, Ruf- oder Quest-Zeilen. | bestätigt |
| 11 | `Orbs/partyheal.lua:187` | `PetUnit` kennt nur `player` und `partyN`. Listet die Gruppenleiste im Raid `raidN`, erscheint die Pet-Zeile nie. | vermutet |
| 12 | `Combat/mirror.lua:206` | Blizzards Atem- und Erschöpfungsbalken werden nur einmal auf `SetAlpha(0)` gesetzt, ohne Hook. Das ist derselbe Fehler, den control.lua schon hatte („Asleep“ doppelt). | vermutet |
| 13 | `Chat/tabs.lua:182` + `text.lua:128` | Beide überschreiben `ChatFrame1.AddMessage`. Je nach Reihenfolge läuft `Rewrite` beim Wiederholen zweimal, sodass sich die Farbcodes verschachteln. | vermutet |
| 14 | `Combat/threat.lua:401`, `control.lua:273`, `Map/minimap.lua:196`, `Bars/stance.lua:82`, `pet.lua:268` | Vergleiche auf Werte, die im Kampf geheim sein können, ohne `Secret`-Prüfung davor. | vermutet |
| 15 | `merchant.lua:90-93` | Ein graues Item mit beliebigem AH-Preis wird behalten, solange sein Händlerpreis noch nicht geladen ist. | bestätigt |
| 16 | `dock.lua:155` | Meldet sich ein Dock-Knopf erneut an, bleiben Icon und Ausschnitt veraltet. | bestätigt |

### Leistung

- **Kompendium:**
  - `Own.Stats()` läuft jede Sekunde über alle Quests, nach dem Import also über Zehntausende (compendium.lua:130,162, questdata.lua:66).
  - Dazu zeichnet jedes QUEST_DATA_LOAD_RESULT das ganze Fenster neu.
  - Die Kette wird bei jedem Schritt neu sortiert, mit zwei `Data.Quest`-Tabellen pro Vergleich (chains.lua:475).
- **Buff-Abfrage:** `BuffState` (heals.lua:279) liest bis zu 40 Auren pro Buff-Eintrag. buffcheck macht das alle 0,5 s pro Zeile und Eintrag, padheal noch einmal zweimal pro Sekunde. Ein Durchlauf pro Einheit würde reichen.
- **Gegnerliste:** enemies.lua:449 fragt alle 0,15 s 40 Namensplaketten ab, auch außerhalb des Kampfs.

### Noch offen aus dem ersten Check

- **Hub:**
  - errors.lua:64 baut die lokalen Variablen vor der Doppel-Prüfung.
  - Ein Gerätewechsel greift sofort.
  - Die Rahmen werden bei Kampfbeginn nicht gesperrt.
  - Ein Dialog ersetzt einen anderen still.
  - Die UI-Skala geht bis 0,5.
  - Die Suche baut ihren Index bei jedem Tastendruck neu.
- **Bars:** Tastenbelegung ohne Kampfschutz (config.lua:236).
- **Tooltip:**
  - `UnitIsUnit` ungeschützt.
  - `ipairs({prof1, prof2})` bricht ab, wenn prof1 nil ist.
- **Questing:**
  - `/questing track` beachtet die Einstellung nicht.
  - Der Scan setzt nicht von selbst fort.
  - Die Questie-Abfrage läuft für immer.
  - Gruppen-Quests umgehen die Ignorierliste.
- **Map:** `questLogOpen` wird bei jedem Login erzwungen.
- **Nav:** Die TomTom-Prüfung läuft beim Laden der Datei.
- **Orbs:**
  - EXP-Balken ignoriert `showPlayer`.
  - buffs.lua:188 `SetSize` auf einem sicheren Rahmen.
  - `PlayerInCombat` im Snippet ungetestet.

---

## Teil 2 – Toter Code und Reste

**Reste der entfernten Fenster (HoT, Debuff, Buff):**
- Orbs core.lua:
  - `ns.HealPieces`/`ns.HealPaint` ✔ haben keinen Aufrufer mehr.
  - Damit sind auch `PaintCalc`, `healCalc`, `healOff` und `WatchCasts(everyone)` tot.
- config.lua:
  - `loaded.hotHealer` (26).
  - Texte, die auf nicht mehr vorhandene Seiten verweisen (88, 324).
- Kommentare in padheal, partyheal und heals, die noch vom Fenster sprechen.
- Hub:
  - cdmanager.lua:249-334 (Scan, `shown`, `stamp`) füttert nur noch eine Debug-Ausgabe.
  - `D.CooldownManagerStamp` ungenutzt.

**Cross-Gerüst:** Das Modul gibt es nicht. Trotzdem stehen Platzhalter in core.lua (36, 50, 55, 529, 772, 842, `migratedCrossPC`) und an rund 15 Stellen in panel.lua. → Entscheiden, ob Cross noch kommt, sonst raus.

**Week:** rund 330 Zeilen Retail-Code, der nie läuft:
- `core.lua:40-273` (außer `Locks`, `Currency`, `Done`, `Weeklies`)
- die MythicPlus-Anfragen
- Teile von window.lua
- `ns.Fmt.Square/Count/Duration/QuestTitle`
- `PREY`/`DELVES`/`PROFESSIONS`

**Quests und Nav:**
- Quests: Hunt-, Guide- und Journey-Reste (quests.lua:180, config.lua:315, scenario.lua:261).
- Nav:
  - Mists-Zweige und die Umleitung über `ns.ST/UW/NAV`.
  - `ns.ActivateWaypoint`, `ns.RemoveWaypoint`, `D.AddWaypoint` ohne Aufrufer. Letzteres wird durch Fix 6 wieder gebraucht.

**Unbenutzte Exporte und Schlüssel:**
- Hub: `D.MODULE_TITLES`, `D.ProfileCodec`, `D.ModuleState`.
- Orbs: `ns.BlizzardRaidHidden`.
- Questing: `ns.OutOfCombat`, `Own.Line`, `Chains.Count`/`Before`, `Data.Trivial`.
- Chat: `ns.PickChatTab`, `ns.OutsideLinks`.
- Bags: `ns.BUTTON`, `ns.SyncBags`.
- Bars: `ns.bars`, `clickOnDown` (LAB liest es nie).
- Spec: `ns.HINT`.
- ffstyle: `XIV_PLAYER_W`/`XIV_TARGET_W`, `DeckBelow`/`DeckAbove`.

Geschätzt **600–800 Zeilen**, die ohne Funktionsverlust wegfallen können.

---

## Teil 3 – Was man zusammenlegen kann

### A. Fehlende Grundbausteine im Hub (größter Hebel)

Jedes Modul baut dieselben Kleinigkeiten selbst nach:

| Neuer Baustein | Ersetzt | Kopien heute |
|---|---|---|
| `D.Secret(v)` / `D.Plain(v)` / `D.Ask(v)` | eigene Prüfungen auf geheime Werte, teils mit `false`, teils mit `nil` als Rückgabe | **Secret 12×, Plain 11×, Ask 5×** |
| `D.ModuleInit(addon, dbName, DEFAULTS, fn)` | Startblock (`IsLoggedIn` → ADDON_LOADED/PLAYER_LOGIN) plus Standardwerte-Abgleich | in fast jedem Modul (≈11) |
| `D.AfterCombat(key, fn, quiet)` | Merker plus PLAYER_REGEN_ENABLED | Hub 6×, Orbs 5 eigene Systeme (core `deferred`/`lateRows`, partyheal `pending`, buffcheck `pendingRows`/`pendingSpells`) |
| `D.HoldFaded(frame, on)` | Blizzard-Rahmen per SetAlpha-Hook auf 0 halten, Maus aus (`NoMouse` 5×) | lootroll, mainmenu, infobars, nameplates, Bars, Chat, Combat, Pad |
| `D.Outline(...)`; `D.FlatBox` bekommt einen `around`-Parameter und gibt die Linien zurück | handgebaute 1-px-Ränder | loot (exakte Kopie), lootroll, damagemeter, dock, gamepad, cdmanager, Week (exakte Kopie), Tooltip, Chat, Nav-Kompass (exakte Kopie), party, ffstyle, enemies |
| `D.Text(parent, size, justify)` | FontString + SetFont | dutzendfach |
| `D.Money(copper)` | Geldtext (behebt Fehler 4) | 4× |
| `D.GOLD` | eine Goldfarbe statt fünf | 5× |
| `D.GamepadStyle()` exportieren | | 3× |
| `D.Window{name,w,h,title}` | Fenster mit flachem Look, Schließknopf, ESC, Ziehen, D-Pad | errors, profiles, dialog, ahwatch, loot. Das Fehlerfenster bekäme dadurch auch den flachen Look und D-Pad-Steuerung. |
| `print`-Feld bei `D.RegisterModule` | fest verdrahtete `D.PrintX` im `/df`-Befehl | panel.lua:1579-1623 |

### B. FFXIV-Slot-Look: drei Kopien

`Bars/core.lua:181-260`, `Bars/totem.lua:352-406` und `Pad/core.lua:104-186` bauen Maske, Schatten, Umriss und Leuchten jeweils selbst. Die Maske liegt zweimal als Textur vor.

→ Daraus wird `D.SlotLook(button, opts)` mit einer Textur im Hub. Totem-Leiste und Pad bekommen dann den Abklingzeit-Timer gleich mit.

### C. Orbs: ein gemeinsamer Heil- und Icon-Baukasten

| Logik | Liegt heute in |
|---|---|
| `SpellName`, `SpellIcon`, `Known`, `ListKey`, `RankIDs` (wortgleich) | heals.lua und debuffs.lua; `HotTopRank` geht das Zauberbuch ein drittes Mal durch |
| Spell-Liste lesen | heals `CustomList` und padheal `ReadSpells`; die beiden Eingabefelder in config.lua sind kopiert |
| Abklingzeit abfragen | heals `EntryCooldown` und padheal `SlotCooldown` |
| runder Cooldown-Rahmen | 3× |
| Gamepad-Tastenbild | 4× (partyheal `Glyph`/`KeyPicture`, padheal 2×) |
| D-Pad- und Face-Tasten | in zwei Tabellen (`KEYS` bzw. `PICKS`/`CASTS`) |
| sicherer Knopf auf einer Zeile (`useparent-unit`, AnyDown/Up, Tooltip) | partyheal `CastButton`, `PetTarget`, buffcheck `BuildSlots` |
| Gruppen-Token-Listen | 3× |
| Dispel-Filter | 2× |

Dazu kommen **fünf eigene Timer** (partyheal, buffcheck, padheal ×2, enemies), die man zu einem gemeinsamen zusammenführen kann.

Wenn party, raid und ffstyle auch noch einen einheitlichen Balken, eine Testmodus-Hilfe und einen Zauberleisten-Bauer nutzen und `BuildBoss`/`BuildBossXIV` zusammengelegt werden, fallen geschätzt **rund 300 Zeilen** weg.

### D. Quest-Module

- **Questlevel-Farbe und Tag-Kürzel** gibt es dreimal: `D.DecorateQuestTitle`, `Data.Suffix` und Map `LevelColor`, mit zwei verschiedenen Tag-Tabellen. → `D.QuestLevelColor`, `D.QuestTagSuffix`.
- **Questitem wählen:** Questing `ItemOf` und Quests `ns.QuestItem` sind dieselbe Logik, beide mit eigenem sicherem Knopf.
- **Spielerposition** wird dreimal bestimmt (record, Nav, Map), Kartennamen zweimal.
- **Innerhalb von Questing:**
  - Der Zieltext wird dreimal ausgelesen (record, scan, import).
  - Eine Quest wird dreimal umgeformt (Questie → lange Namen → Kurzschlüssel → lange Namen).
  - **Vorschlag:** Questie nur noch für den Import nutzen, dann bleibt eine einzige Form.

### E. Doppelte Listen und Einstellungen

- Die „Daten-Schlüssel, die ein Reset nicht löschen darf“ stehen zweimal: in `PAGE_RESET.keep` (panel.lua) und `MODULE_SKIP` (profiles.lua). Sie widersprechen sich schon (Fehler 1). → eine Tabelle `D.DATA_KEYS`.
- `PAGE_FRAMES`/`PAGE_RESET` für Bars, Map und Tooltip stehen im Hub **und** im Modul. Das Modul überschreibt den Hub. → nur noch im Modul.
- Zwei Schalter für dieselbe Sache: die Checkbox „Key bindings“ und der Sync-Knopf schalten beide `synchronizeBindings`.
- Die Week-Blase im Hauptmenü verdoppelt den Week-Knopf im Dock.
- Chat: zwei Hüllen um `AddMessage`. → eine Hülle mit Kette (erst umschreiben, dann einsortieren); behebt Fehler 13.

### F. Module zusammenlegen?

| Vorschlag | Empfehlung |
|---|---|
| Quests + Questing | **Nein.** Questing ist schwer (Questie, 2 MB Daten), Quests leicht. Besser: Titel-Level und Questitem nach Quests oder in den Hub. Eventuell Questing aufteilen in „Questing“ (Dialog, Belohnung, Zone, Item) und „Kompendium“. |
| Map + Nav | **Nein.** Map ist anfällig für Taint, Nav läuft ohne Map. Nur die Helfer teilen. |
| Pad in Bars | **Erst den Look teilen (B).** Zusammenlegen nur, wenn du weniger Modulschalter willst. Bars lädt immer LibActionButton, Pad ist Deck-only und standardmäßig aus. |
| Spec in den Hub | Möglich (223 Zeilen), aber kaum ein Gewinn. Es fielen der eigene Schalter und `/spec` weg. |
| Combat | Bleibt. Nur `ns.Bar` und `TimeText` wandern in den Hub. |

---

## Teil 4 – Reihenfolge

1. **Schnelle Fehler (S):** Teil 1 Nr. 1–9, plus `PetUnit` und der Mirror-Hook. Einzeln testbar.
2. **Toten Code löschen (S–M):** Teil 2. Vorher entscheiden, ob Cross kommt.
3. **Hub-Grundbausteine (M):** Teil 3A, danach die Kopien in allen Modulen ersetzen. Das ist der größte Gewinn: weniger Code, und die Prüfungen auf geheime Werte verhalten sich überall gleich.
4. **Orbs-Baukasten und ein einziges Warten-auf-Kampfende (M):** Teil 3C, dazu Nr. 7.
5. **Slot-Look teilen (M):** Teil 3B.
6. **Kompendium beschleunigen und Questing-Datenschicht vereinfachen (M–L):** Teil 1 Leistung und 3D.
7. **panel.lua aufteilen (L):** 1.665 Zeilen, Slash-Befehl als if-Kette.
