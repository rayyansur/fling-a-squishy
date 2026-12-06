# Throw a Squishy: design brief (v2, squishy factory tycoon)

The v1 throw-valley design is archived in `docs/DESIGN_v1_throw_valley.md`. Internal names
(`Fling*` modules, the repo name) stay; everything player-facing says **throw**.

## The idea (Rayyan's words, 2026-11-30)
> - The throwing mechanic is not fun enough and needs to have a significant change in order to add
>   some sense of hype when each throw happens, its sort of spammable right now and not fun.
> - I want the squishies to exist in a sort of tycoon like environment where you get all your
>   squishies and they go down a pipe and get squished and you make money from the squish,
>   eventually you can get bigger faster squeezers and more belt upgrades and storage upgrades and
>   make more money and just scale up to a point the game has big numbers and you have big squishies
> - make each players plot bigger and make a nice area that the players can build by buying stuff
>   (for reference look into the sell lemonade game on roblox)
> - The throwing is not going to be the big focus of the game anymore, it will be a manual task
>   done in the start and then eventually it will be automated too in the whole tycoon pipeline.
>   You can then further go into aspects of upgrading your automatic throwers.
> - very nice bright aesthetic with many saturated colors but not to an overwhelming extend
> - The tycoon floor you make must contain good buildings
> - Each new thrower you make must look different, throws differently, and in a different area and
>   they all catch different types of squishies (dumpling -> butter -> popping -> etc.) [...] Make
>   sure each new thrower feels more powerful and grand than the last.
> - each type of squishie as it's own stage and the money scales immensely but we still want to
>   make all previous levels still feel valuable so they keep upgrading them ad infinitum.
> - Make the UI friendly and not too overwhelming, we want the gameplay to be the main focus.
> - Add popups for robux purchases like 2x money or whatever but do not make them too predatory yet.
> - There will be no coop in this game each player works on their own plot.
> - Each type of squishie will have different colors or subtypes with rarity that make more money
>   so add a whole squishdex [...] whenever a player gets all the subtypes for a type they will earn
>   1.25x from that type of squishie.
> - each type of squishie will also have its own tycoon pipeline [...] a butter squishies squeezer
>   will be different and more grand than it's previous counterpart [...] different machines for fun.
> - Make the world generation be likable and identical for all players.
> - Make each types pipeline slowly climb up on like a mountainous terrain so they can see their
>   whole factory from the top slowly.
> - buttons on the floor that auto buy [...] throwers use interaction Es with time of 0.5 seconds to
>   upgrade (make sure the upgrade interaction E has unique UI).
> - satisfying sounds of squishies when you go near squeezers or just around squishies [...] ASMR.

## Round 89 (Rayyan, 2026-12-06): no manual throwing
> remove the manual throwing completely, instead for the start make the player begin with enough
> money to create the first thrower and go from there; make the money/sec static based on earning
> not a derivative of earning; the throwers aren't able to be upgraded, fix that.

- There is no power throw any more. Every stage starts with no thrower: its first pad (the stage's
  thrower, $20 on stage 1 = the starting cash) builds it, and it throws on its own from then on.
  Older text below about manual throws, the Golden Patch and the throw camera is history.
- **$/sec** is the factory's steady rate: per stage min(belt+squeezer rate, catch rate) × expected
  squishy value × multipliers. It only moves when you buy or upgrade something.
- **Super Throw** pass: every thrower catches 50% more and throws 25% faster.
- Quests count catches instead of throws.
- The upgrade card bug: the card waited for your first manual throw, and clicking it started a
  throw charge that hid it again. Both are gone with the throw.

## Round 89 part 2 (Rayyan, 2026-12-06): machines
> make all the final smashers/squishers look good, most of them are floating; make each belt carry
> the squishies through clean, remove the circles on the turns; each upgrader needs to visually
> change the squishies (like the sugar one for gummies should add sugar particles)

- **Squeezers stand on the ground.** They sat at the yard's edge, with the tank, lamps or jaw out
  over the bank or the street. Lines 3, 4, 7 and 8 now end further in, the crystal and galaxy
  families are drawn smaller (`Map.SqueezerFit`), and anything still past the yard's flat ground
  stands on a deck of the yard's floor over a sandstone footing down into the hill. A cloud test
  checks every tier.
- **Belt corners** are flat squares where two runs meet, with the inside rail stopping short and
  the outside rail making an L. The spinning round turntables are gone.
- **Upgraders change the squishy** (`Client/Coating`): each of the 24 has its own treatment (a tint,
  a gloss, specks stuck all over it, or a light particle trail), and they stack. Dumpling: steamed
  white + steam, sesame specks, gold glaze. Butter: churned cream, honey drip, toasted. Boba: tea
  drips, syrup gloss, polished shine. Mochi: petals, kinako dust, lantern glow. Gummy: sugar
  coat, sour bubbles, gloss. Cloud: rainbow, wisps, lightning sparks. Crystal: polish, glow,
  prism. Galaxy: stardust specks, orbit sparkles, nebula pink. Only upgraders you own apply.

## Pitch
Catch squishies, send them down the pipe and SQUISH them for cash. Build your squishy factory up
the mountain, from Dumpling Dell to the Galaxy Summit.

## Art direction
Bright, saturated, friendly low-poly ("big-sim" look, HANDBOOK section 1), turned down one notch
from v1's candy neon: saturated accents on mid-tone ground, never neon floors.

- **Palette** (also `art/palette.json`; models and UI use only these):

  | Name | Hex | Use |
  |---|---|---|
  | grass | `#5CC95A` | terrace ground (mid-tone) |
  | grass_dark | `#3E9E4A` | checker second tone, hedges |
  | rock | `#E0976A` | cliff faces between terraces (warm peach rock) |
  | rock_dark | `#B56F4E` | cliff shading, footings |
  | path | `#F2D3A0` | walkways, stairs |
  | cream | `#FFF1DA` | building walls |
  | coral | `#FF5C7A` | roofs, Dumpling accents |
  | pink | `#FF4FA3` | Mochi, buy buttons (affordable glow is lime) |
  | lemon | `#FFD23F` | Butter, money, gold |
  | sky | `#3EC5FF` | Boba, Cloud, UI secondary |
  | grape | `#9B5CFF` | Crystal, headers |
  | lime | `#7CF25A` | Gummy, "affordable" |
  | orange | `#FF8A3D` | accents, Legendary |
  | steel | `#5E6F94` | machines, belts |
  | steel_light | `#A9BAD6` | machine trim, rails |
  | night | `#2E2468` | Galaxy |
  | ink | `#2B1B4A` | outlines, text strokes, eyes |
  | white | `#FFFFFF` | highlights |

  Rarity colours (UI only): Common `#B8C4D6`, Uncommon `#4CD964`, Rare `#3EC5FF`, Epic `#9B5CFF`,
  Legendary `#FF8A3D`, Mythic `#FF2E88`.
- **Shape rules:** squishies are soft and round (16 sides, smooth shading, no hard edges), with the
  same face on every one (two ink oval eyes with a white dot, blush, tiny mouth). Machines are
  chunky and toy-like: 10-12-sided cylinders, 0.2-stud bevels, oversized bolts and handles, steel
  bodies with one stage-colour accent. Buildings have real construction (footing, overhanging
  roof with thickness, framed windows on every side, a door). Cliffs are big faceted low-poly rock
  (6-8 facets per piece). Each stage's machines are **bigger than the last** (squeezer height
  ~8 studs at stage 1 up to ~40 at stage 8).
- **Lighting** (`game/settings.luau`): ClockTime 14, Brightness 2.4, Ambient `#A898D8`,
  OutdoorAmbient `#CFC6F0`, ShadowMap. Atmosphere Density 0.12, Haze 0.15, Color `#FFE9F4`,
  Decay `#BFD4FF`. ColorCorrection Saturation +0.22, Contrast 0.06. Bloom Intensity 0.3,
  Threshold 1.6. ExposureCompensation −0.2. Sky: a bright default with drifting low-poly clouds.

## Reference games
- **Sell Lemons** (BloxByte): floor buttons that buy on touch; the base fills in as you buy and new
  buttons rise next to what you just bought; automation upgrades; reset loop with permanent
  boosts. Take: button flow, the reveal, the "one more button" pacing.
- **Miner's Haven**: dropper → conveyor → upgraders → furnace, all visible. Take: items riding
  belts and visibly passing through upgraders, the money pop at the end.

## Players
**6 per server.** Plots are big (a whole mountainside each) and there's no co-op, so 6 keeps the
part budget safe (about 1,900 parts per fully built plot) while the server still feels busy.

## Core loop
- **Every 30 s:** squishies get caught, ride the belt through the upgraders and get squished;
  cash ticks up. Walk onto the next floor button you can afford, or hold E on a thrower to level it.
- **Every 5 min:** a new machine (upgrader, belt tier, storage, squeezer tier) or a building;
  a thrower milestone (×2 output); a new subtype in the Squishdex.
- **Every session:** unlock the next stage (a new terrace higher up the mountain, with its own
  squishy type, thrower, machines and building); finish a type's Dex set (×1.25); Re-Squish
  for permanent boosts once Stage 6 is open.

### The pipeline (every stage has one, each with its own machines)
`Thrower → catch field → zipline to Hopper (Storage) → Pipe → Belt → 3 Upgraders → Squeezer → cash`

- **Thrower:** catches squishies in its own catch field next to the terrace. Manual at first: you
  stand at it and power-throw (below). Buying its first automation level ("Auto") makes it throw
  on a timer; levels add catch size, speed and luck, forever, with diminishing returns (catch
  grows like a square root, the interval eases toward 1 s) while each level costs 15% more.
- **Storage (hopper):** holds caught squishies until the belt takes them. Capacity is a floor
  button chain. Full storage pauses auto-throws and shows "Storage full" on the hopper. A manual
  catch that overflows sells straight away at 50% with a toast (never an error).
- **Belt:** carries squishies at its tier's speed (floor buttons; each tier recolours and speeds
  the belt). Belt speed caps how many reach the squeezer per second. **Belt levels** (Rayyan
  2026-11-30: upgrade belts ad infinitum, diminishing returns): hold E on the belt (or R for ×10)
  to speed the whole line, ×(1 + 0.6 ln(1 + L/4)): +13% at level 1, ×1.75 at 10, ×3 at 100, while
  each level costs 16% more, so past ~100 it isn't worth it.
- **Upgraders:** 3 per stage, each a floor button, each a different themed machine the squishy
  visibly passes through (×1.5, ×2, ×3 value).
- **Squeezer:** 5 tiers per stage, each a new, bigger model (×1, ×2, ×4, ×8, ×16 value, and
  faster). The slam is the payoff: squelch, goo splat, "+$" pop.
- Throughput = min(catch rate, belt rate, squeezer rate), so every part is worth upgrading.
- **Every line is its own shape** (Rayyan 2026-12-01: "they're all straight ... looks SLOP"): each
  stage's belt follows its own route through the yard (hook, U-turn, zig-zag, hump bridge, C,
  raised loop, N, big sweep; `Config/Map.Lines`), with spinning turntables on the corners, legs
  under raised runs, chevrons that run with the flow, and the buy buttons placed clear of it.
  Upgraders sit on straight flat runs: tier 1 a hood tunnel, tier 2 a gantry with spinning
  sprinklers, tier 3 a portal ring; squishies sparkle as they pass. Each stage's squeezer is its own
  machine family (steam press, waffle iron, boba plunger, mochi mallet, gummy roller, cloud
  wringer, crystal jaw crusher, galaxy press); each tier adds gears, tanks, chimneys, a star.
  Every press winds up, strikes hard as the squishy sits on the plate, holds, and eases back;
  the squishy squashes flat, then squelch, goo, steam and "+$" (`Client/Works`).
- Squishies on belts are drawn by each client from the server's flow (seed + start time on server
  time, HANDBOOK section 2 "Moving things without network traffic"); the server only pays.

## The 8 stages (squishy types)
Each stage is a terrace one level higher up the plot's mountain. Each thrower throws differently,
and each is bigger and louder than the last. Squishies get physically bigger each stage.

| # | Stage | Type | Squishy size | Thrower (how it throws) | Squeezer line (tier 1 → 5) | Building |
|---|---|---|---|---|---|---|
| 1 | Dumpling Dell | Dumpling | 1.5 | Bamboo Slingshot: pull and snap, one net on a lob | Hand Press → Rolling Pin → Steamer Lid Press → Bamboo Crusher → Grand Steam Press | Steam House |
| 2 | Butter Bluffs | Butter | 2 | Churn Catapult: arm flips over, a butter-dish net | Butter Knife Slicer → Toast Press → Waffle Iron → Griddle Stamp → Golden Waffle Works | Toast Barn |
| 3 | Boba Bay | Popping Boba | 2.5 | Straw Cannon: a straight blast, pearl splash | Straw Squeezer → Cup Sealer → Shaker Press → Pearl Popper → Bubble Tower | Tea Pavilion |
| 4 | Mochi Mountain | Mochi | 3.2 | Mallet Trebuchet: huge high arc | Mallet → Twin Mallets → Pounding Mill → Mochi Stamper → Festival Hammer | Blossom Pagoda |
| 5 | Gummy Gorge | Gummy | 4 | Gummy Bow: three flat fast shots at once | Gummy Roller → Mold Press → Jelly Extruder → Twin Rollers → Gummy Megamill | Candy Workshop |
| 6 | Cloud Peaks | Cloud | 5 | Tornado Fan: no throw, a vortex sucks squishies in | Cloud Wringer → Mangle → Fluff Compactor → Storm Press → Thunder Wringer | Sky Station |
| 7 | Crystal Caverns | Crystal | 6 | Rail Launcher: a glowing bolt along a rail, chain catches | Gem Clamp → Facet Cutter → Diamond Compactor → Prism Crusher → Crystal Forge | Geode Lab |
| 8 | Galaxy Summit | Galaxy | 8 | Rocket Silo: launches, the net drops from orbit | Moon Press → Comet Crusher → Star Compactor → Nebula Mill → Black Hole Press | Observatory + summit lookout |

Each type has **6 subtypes**, one per rarity, with its own colour and garnish (e.g. Dumpling:
Plain, Pork Pleat, Shrimp Pink, Matcha, Golden Har Gow, Rainbow Bao). Base odds Common 55 /
Uncommon 25 / Rare 12 / Epic 6 / Legendary 1.8 / Mythic 0.2 %, value ×1 / ×2 / ×5 / ×15 / ×60 /
×300. Thrower luck levels and the Golden Patch (below) shift the odds; the Dex always shows the
real current odds. **Giant** (1 %, a separate roll): 2.5× size and ×5 value, rides the belt
sparkling. The full 48-subtype list lives in `Shared/Squishies` and is shown in the Dex.

## Feel (every player action)

| Action | Input | Anticipation | Impact (sound, VFX, tween, camera) | Payoff (number pop, toast, progress) |
|---|---|---|---|---|
| **Power throw** (manual) | Hold THROW (mouse / Space / tap button) at a thrower; aim with the cursor on the catch field | Wind-up spin with the net: a ring under the feet fills in 3 stages (green → gold → rainbow, ~0.6 s each), a whoosh that climbs a semitone per stage, FOV 70 → 60, a little shake at rainbow. Holding rainbow > 1 s fizzles back to gold. A tap throws nothing (hint). | Whip crack, the stage's own launch (slingshot snap, catapult flip...), the camera eases after the net for 0.6 s (move to cancel), landing SLAM shockwave, wild squishies squeak and bounce into the net | "CATCH ×7!" ticking up one squishy at a time with a rising chime; the net zips home along the zipline into the hopper. Rainbow = ×2 catch radius + luck. ~4 s per throw: no spam. |
| Auto throw | none (bought) | the thrower winds up its own way (1 s) | its launch sound + landing thump, quieter than a manual throw | squishies zip to the hopper; small "+5" over the hopper |
| Buy button | walk onto it | affordable pads light up in their colour and bob; a hologram shows the item's name and price | button squashes down, ka-ching, the machine/building assembles (parts drop in staggered, Back easing), dust puff | cash drops, the next buttons rise out of the floor, small toast with the item name |
| Can't afford | walk onto it | the hologram price reads "$X more" | soft bonk, the hologram shakes | none (not an error popup) |
| Thrower upgrade | Hold E 0.5 s (custom prompt) | custom prompt: round stage-coloured badge with the level, a ring that fills around the E key, "Catch 4 → 5 · $1.2K" | the thrower hops and flexes, gear clank + level chime, spark burst | level pops; at 10/25/50/100/200/300/400/500 a "×2 OUTPUT!" banner (×3 at 100s) |
| Squeeze (watched) | none | squishy wobbles under the press, the press rises | slam: squelch (3D, ±6 % pitch, short range), goo splat, the press bounces | "+$1.2K" in the stage colour over the press; wallet ticks |
| Stage unlock | walk onto the big gate button | 1.5 s drumroll, the gate shakes | gate bursts open, stairs and jelly pad slide in, confetti, fanfare, the camera pans up to the new terrace for 2 s | "BUTTER BLUFFS UNLOCKED" title card; the new type appears in the Dex |
| Rare catch | (from a throw) | none | Rare/Epic: a card slides in with a squeak; Legendary/Mythic: full-screen reveal (dim, rays, spin-in, "1 in N" counting up) | Dex entry fills; a finished set → "BUTTER SET! ×1.25" banner |
| Climb | walk the road up beside the yard to the next street | the road winds on up the hill | the next yard's hologram title comes into view | none: it's travel, kept short |

**ASMR:** every squeezer has a 3D squelch on each slam (RollOff 10-60 studs, a few takes, pitch
±6 %); squishies on belts and in fields squeak now and then (≥ 2.5 s apart, own pitch per type,
short range); a soft looped machine hum per active stage. Sounds only from ProSoundEffects /
APMOfficial, load-checked (HANDBOOK section 5, Audio).

## Progression
- **Money only** (one currency: Cash) plus **Squish Stars** from Re-Squish.
- **Stage value:** squishy base value ×30 per stage (stage 1: $5, stage 8: ~$110B before
  multipliers). Next-stage unlock costs ≈ 20 min of a well-built current stage.
- **Thrower levels never end:** cost × 1.12 per level; milestones double that stage's output
  (AdVenture-Capitalist style), so cheap old-stage levels keep paying. **"Older stages matter":**
  each stage's milestones also give +5 % to every stage above it, shown on the thrower badge.
- **Squishdex:** a finished type set = ×1.25 that type's value, forever (kept on Re-Squish).
- **Re-Squish** (open from Stage 6): resets cash and machines, keeps the Dex, passes and
  buildings' looks; gives Squish Stars (+10 % all income each, and a starting-cash boost).
- **Target pace** (simmed before merging the economy PR): Stage 2 at ~10 min, 3 ~30 min,
  4 ~1 h, 5 ~2.5 h, 6 ~5 h, 7 ~9 h, 8 ~15 h. Numbers format up to decillions. Re-simmed with
  belt levels (`sim/economy_sim.py 2.2e5 2.85 10 1.15`): 9 min, 29 min, 1.1 h, 2.3 h, 4.7 h,
  8.7 h, 16 h.
- **Free hooks (`Kit.Rewards`):** 7-day login, playtime gifts, codes, 3 daily quests + 1 weekly
  (catch N, squeeze N, level a thrower N times, unlock a stage, find a new subtype). Rewards are
  "minutes of your income" so they scale. Offline earnings stay (50 % for up to 6 h).
- **Goo Rain** stays: every 12 min for 90 s, catches ×2 for everyone in the server.
- **Golden Patch:** a glowing circle wanders each catch field every 20 s; a manual throw landing
  on it gets ×3 luck. It's the reason to throw by hand even late on.
- **Leaderboards:** all-time cash earned, Dex completion.

## Monetization (medium, see GUIDELINES)
Existing pass and product ids are reused with new effects (v1 was never public, so nobody owns
anything to protect).

| Key | Item | Type | What it does | Price (R$) |
|---|---|---|---|---|
| coins_2x | 2x Cash | pass | ×2 all squeeze cash, forever | 299 |
| auto_fling | Super Throw | pass | manual throws catch ×2; every thrower +25 % speed | 199 |
| auto_squeeze | Turbo Squeezers | pass | every squeezer ×1.5 speed | 149 |
| rainbow_trail | Rainbow Factory | pass | rainbow belts, net trail and plot sign; looks only | 79 |
| coin_jar | Cash Jar | product | 45 min of your income | 149 |
| coin_tub | Cash Tub | product | 3 h of your income | 399 |
| squish_party | Squish Party | product | ×2 cash for everyone in the server, 5 min (stacks to 30) | 99 |
| egg_star | Star Egg | product | hatch one pet: Epic 55 %, Legendary 35 %, Mythic 10 % (odds on its sign and in the Store) | 99 |

Round 90: the Star Egg (Rayyan: "add a robux one") took the Cash Bag's slot (GUIDELINES: at most 4
products).

**Offer popups:** a friendly in-game card (not a native prompt) with a clear "No thanks": "Double
your cash?" right after unlocking Stage 2, and Turbo Squeezers after buying the first tier-3
squeezer. Never in the first 5 minutes, never on join, at most one per session (GUIDELINES;
Rayyan confirmed 2026-11-30), and a Settings toggle turns them off.

## Map
- **The avenue** (Rayyan 2026-11-30: "line them up on like a road instead of a circle"): one main
  road runs straight through the valley with **Squish Square (hub)** in the middle (spawn,
  fountain, leaderboards, Dex wall, shop stall, Re-Squish machine). The 6 plots line it, 3 on
  each side, each with a driveway up to its name arch.
- **Each plot is a natural hill** ("like a real life hill"; round 2, 2026-11-30: "the hills are
  not great, do some research and make them look natural"): smooth Roblox Terrain written at
  server boot from a height map (`Util/Hill`, `Server/Terrain`). A broad ridge climbs from the
  avenue into the mountains (about 16 studs per stage, ~170 at the crest), its flanks falling to
  a valley half way to the next plot. The ground is fractal Perlin noise (fBm, 4 octaves) on a
  domain-warped grid plus broad knolls, so spurs and gullies wander like a real hillside; the
  yards and roads are cut in level and blend out as grassy banks. Materials follow the ground:
  grass with real blades, leafy-turf patches, bare earth and rock where it's steep or on
  outcrops, snow on high peaks; yards, streets and the avenue are plain turf (no blades poking
  through the floors). The edge mountains are ridged noise with sharp crests. A hilltop lookout
  (flag in the owner's colour, telescope) and woods of trees (placed in noise clusters) on the
  slopes.
- **Big stone walls between plots** (Rayyan 2026-11-30): a battlemented stone wall with towers
  runs half way between neighbouring plots, from the avenue's verge up the valley into the
  mountains, following the ground. The outer plots are closed by the mountains. The avenue is
  open, so you can still walk to anyone's arch.
- **Round 3 (2026-12-01, "still looks unnatural"):** the hill is a smooth rounded mound (a
  cosine bell with a lobed outline, softly swelling grass, the back falling faster), with rounded
  hills at the edge instead of sharp peaks. Grass and leafy turf, earth and rock only where steep;
  no snow.
- **The road you build** ("a path along it that u slowly make as you go through all the
  factories"): the 8 factory yards are cut into the hill one above the other, each offset sideways
  and turned a few degrees so the climb winds, each with a street along its front. The road climbs
  beside each yard to the next street, switching sides every
  stage, so it winds up the hill past every factory. Buying a stage's gate button (on the street
  where the road climbs) builds the next stretch: the pieces drop into place one after another
  with dust puffs. Until then, road-works cones wait there and "LOCKED: <stage>" floats over the
  next yard.
- **It looks like a real factory as you climb:** each stage's building is grander and more
  industrial than the last (red barn workshop → sawtooth warehouse → glass works with a tank →
  brick mill with chimneys → modern block with a cantilevered glass floor → glass tower → tank
  refinery with a catwalk → rocket silos), and from Stage 2 the machine area is a paved concrete
  floor with yellow safety lines.
- Every plot is built once and cloned (identical for everyone). Unbought machines and buildings
  wait in ServerStorage; their floor buttons appear when the previous item is bought.
- Terrain mountains close the edge; four invisible walls inside them. The avenue, hub and
  driveways are sunk 1.2 studs into the ground so their slabs never z-fight it.
- **Models** (Blender): scripted for parametric pieces (belts, pipes, hoppers, presses, rollers,
  terraces, cliffs, stairs, gates, buttons, buildings); **sourced** (CC0/CC-BY, `art/sources/`) for
  the hero throwers (catapult, cannon, trebuchet, rocket) and organic
  scenery (trees, bamboo, blossoms, clouds, crystals), then recoloured to the palette. Faces are
  scripted on top. Old v1 models stay only where reused (clouds, jelly pad).
- **Squishies** (2026-12-01, "make them look better"): one smooth Blender model per type
  (`art/models/sq_<type>.py`: soft bao with pleats and a twist, butter block with a melting pat,
  glossy pearl with syrup, slumped daifuku with a blossom, gummy bear, puffy cloud, cut gem with a
  gold band, ringed planet), the same face ray-cast onto each (ink eyes with shines, blush, a
  small smile). "Body" and "Accent" are recoloured per subtype; the client squashes and stretches
  them about their base keeping their volume. Until CI uploads them the part-built shapes stand in.
- **Machines, buildings and decor** (2026-12-01, "make the machines look better", "decoration
  more than a tree and a house", "open house built step by step with decoration inside"): every
  squeezer is a Blender frame + moving head per family (`art/models/_sqz.py`; motion numbers in
  `art/specs/squeezers.json`, tiers scaled about the plate top), plus gears, tank, chimneys and a
  star as it tiers up. Upgraders, the hopper, the thrower stand and the catch field (a bounce pad
  with an inflatable striped rim, round tufts, a bullseye and a back banner) are Blender too.
  Each stage's building is an open-front workshop (`_bld.py`) with a themed inside (steamers and
  counters, butter churns, boba bar, tea room, gummy moulds, cloud lounge, crystal lab,
  observatory), made in four steps (floor, walls, roof, inside) that drop in one after another
  when bought. Each yard gets about 60 Blender props (`_decor.py`): its own lamp and plant, a
  fountain, flowerbeds, flowers, bushes, rocks, benches, picnic tables, a cart, crates, barrels,
  planters, a signpost and picket fences, scattered on free ground (`10_plots.luau` `decorate`).
- **Critic round 3** (2026-12-01, "implement all of them", "remove the 2x sign, show it when
  buying"): stage-colour stepping stones lead from each yard's street step to the thrower, with an
  arrow on the lawn pointing into the catch field. The catch field is a padded bowl (flat quilted
  floor with a bullseye, a soft bank up to a striped inflatable rim), about 15% smaller, on lawn;
  throws land on its floor (`Map.AimMargin`). Terrain grass is a softer, muted green so stage
  colours and machines stand out. Upgraders are whole Blender machines (steam boiler towers with
  portholes and stacks, a candy-striped sprinkler gantry with a domed tank, a column-and-arch glaze
  gate) with no multiplier sign: the buy button's hologram says what it does ("x2 value") above
  the price. From stage 3 the stage's lamps stand round the squeezer (four from stage 6, taller
  each stage), so later stages read grander.
- **Critic round 4** (2026-12-01, "do them ALL"): a guide for the first minute (a bouncing arrow
  over the cheapest pad you can afford, a glowing line to it, the goal pill saying "Step on the
  glowing pad: ..."); the squishy reveal card is a small slide-in at the right edge. Wider belts and
  a per-stage size bonus on squeezers; walkways and streets narrower and the yards closer together
  (Map.StreetDepth 11, BankDepth 20). Yards have mowed two-tone grass stripes and every stage's
  machine area is a paved apron tinted its colour. Decor is a few landmarks, not a scatter: each
  stage has its own tall landmark (steamer tower, butter windmill, boba cup, pagoda, gumdrop stack,
  cloud column with a rainbow, crystal spire, rocket) with its golden squishy on top as a statue,
  a fountain corner, a themed gate with the stage's name over the yard entrance, butterflies and
  hopping squishy mascots (Client/Ambient). Buy signs show what an item does only up close.
  Busier belts (at least ~12 squishies riding), quicker "+$" pops, stage-colour sparkles on every
  squeeze, "+$" floating up from the cash box, and a View button that flies the camera over the
  whole factory.
- **Animations** (`generate_animation` → `Kit.Anims`): power-throw wind-up + release, cheer
  (stage unlock), net pull.

## UI
Friendly and sparse; the factory is the show.
- **Bottom-left:** Cash (huge) and $/s under it.
- **Top-centre (one thing at rest):** next goal pill, e.g. "Unlock Butter Bluffs $3.2K / $5K".
- **Left grid (2 columns, icons + labels, one colour each):** Dex, Shop, Rewards (daily, gifts,
  quests, codes), Settings. A "!" badge when something's ready.
- **THROW** button (mobile) only while you stand at a thrower.
- **Upgrade card** (throwers and belts): custom ProximityPrompt UI, one card per machine: a
  stage-coloured level badge, what the next level does, and two hold buttons: **E +1** and
  **R +10** (both fill while held 0.5 s; tap or click them on mobile/mouse).
- **Floor buttons:** bright pads colour-coded by what they build (thrower yellow, upgraders
  purple, belts sky, squeezers coral, storage orange, buildings lime, decor pink, gates the next
  stage's colour), lit up and bobbing when affordable, with a faint hologram beam and the
  item's name and price floating above as **hologram words** (no physical boards).
- **Squishdex:** tabs per type (locked ones shown as "?"), subtype cards sorted by rarity with
  odds, value and "found"; a set progress bar and the ×1.25 badge.
- Catch counter, rare card, full-screen reveal, offer card, toasts. Everything in one Theme.

## Tests
- Economy: unlock costs, stage values, milestone maths, throughput = min(catch, belt, squeeze),
  number formatting to decillions (plain tables, no players).
- Odds: subtype weights sum to 100 per type; luck shifts only Rare+; Giant is separate.
- Dex: the ×1.25 applies to exactly the finished type.
- Plots: 6 plots, each with 8 terraces, every buy button tagged with an existing item, invisible
  edge walls counted.
- Buttons: buying deducts once, refuses when broke, reveals the next buttons; touching someone
  else's button does nothing.
- Lines: each stage's route differs and turns; upgraders on flat straight runs; no button on a
  belt; every squeezer tier has a Motion with moving parts; the yards wind up the hill; every
  squishy type has a template.
- Thrower prompt: HoldDuration 0.5, Style Custom, on every thrower; level-up through the real
  remote path.
- Save: a fresh profile in the new `FAS_Factory_v1` store has every default field.
- Rewards: Config.Rewards valid, onGrant pays scaled cash.
- Passes/products: every monetization.json key has a grant handler.

## Build order
1. **Slice** (PR 1): new map (hub + 6 plots, terraces 1-2 built, 3-8 as terraces with locked
   gates), plot claim, the whole Stage 1 pipeline (power throw, Bamboo Slingshot + auto levels via
   the custom E prompt, storage, belt, 3 upgraders, squeezer tiers 1-3), floor buttons, cash HUD,
   ASMR sounds, Stage 2 unlock. v1 systems removed (valley, jelly-pad bounces, shelf, merge,
   inventory, gloves, goo, slingshot tiers, old Re-Squish, old Daily). New save store.
2. **All stages** (PR 2): stages 2-8 (throwers, machines, buildings, catch fields), squishy models,
   Squishdex + ×1.25 sets, rare reveals, Giant, summit lookout, economy sim.
3. **Return hooks** (PR 3): `Kit.Rewards` (login, playtime, codes, quests), offline earnings, Goo
   Rain, Golden Patch, leaderboards, Re-Squish + Squish Stars, music.
4. **Monetization + polish** (PR 4): remapped passes and products, shop, offer cards, page art.

Each PR: Studio pass, critic pass, CI.

## Open questions / risks
Decided 2026-11-30: offer popups stay at one per session (above). Saves: a clean rewrite, no
migration and no veteran gift (v1 was never public); the factory saves to a new store
`FAS_Factory_v1`.

1. **Blender MCP isn't connected** in this Claude Code session (`claude mcp list` doesn't list
   it), so sourced models (squishies, hero throwers, trees) can't be downloaded yet.
2. Part budget: 6 fully built plots ≈ 11,500 parts + hub. Belt squishies are client-only visuals,
   capped per belt. Checked by `validate.luau` every build.
3. Physics/feel of throws and belts can only be proven in Studio playtests (no physics in the
   crash test).

### Round 89 part 3 (Rayyan, 2026-12-06): every decoration its own buy, on the lawn
- The building goes up in three steps (floor, walls, roof with its lights). Its furniture is three
  separate buys after it (`in1..in3`, Config/Factory `inside` names): the centrepiece, a second
  station, then the shelves and plants corner. Every stage furnishes differently (art `bld<k>_in<g>`).
- Outside: four separate buys (`out1..out4`, `outside` names): the landmark tower with its golden
  squishy, a grove of the stage's own plant with hopping squishies and butterflies, the stage's own
  lamps, and one feature per stage (koi pond, hay bales, beach umbrella, zen garden, lollipop garden,
  rainbow arch, glow mushrooms, satellite dish). The generic props shared by every stage are gone.
- They all stand on the lawn corner behind the catch field, never on the factory floor or its rim.
- Each decoration ×1.03 (7 per stage ≈ ×1.23, was 2 × 1.05). Old saves: decor1 → out1, decor2 → out2.

### Round 89 part 4 (Rayyan, 2026-12-06): pets and eggs
- (Round 90 moved the eggs to the hub plaza; see below.) Three eggs, hold E to hatch.
  Prices sit on the ramp of the furthest stage you've opened (Basic p 2.2, Fancy p 5.6, Royal p 9).
  - Basic: Common 64%, Uncommon 28%, Rare 8%.
  - Fancy: Uncommon 48%, Rare 34%, Epic 15%, Legendary 3%.
  - Royal: Rare 44%, Epic 34%, Legendary 18%, Mythic 4%.
  Any egg can come out Golden (7%, ×1.6) or Rainbow (1.5%, ×2.5).
- A pet is one of the 8 squishy species in one of the 6 rarities, e.g. "Mythic: Butter Pet Tier III".
  Each species has its own buffs:
  - Dumpling: cash. Butter: luck. Boba: squeeze speed. Mochi: throw speed. Gummy: catch.
  - Cloud: walk speed and luck. Crystal: cash and luck. Galaxy: a bit of everything.
  Strength = rarity (×1 to ×12) × tier (I ×1, II ×3.4, III ×11) × mutation. Each kind of buff is capped.
- Equip 3. Three of the same pet (species, rarity, tier, mutation) merge into the next tier, up to III.
  Bag of 60. Delete to make room. Equipped pets float after you, and other players see them.
- The hatch: the screen dims to a vignette, the egg wobbles slowly then faster, then cracks with a
  flash, rings, rays and confetti, and the pet pops out with its name and buffs.
  Loudness (PetMath.drama) goes up with the egg, the mutation, and Legendary/Mythic.
  Loud hatches get a tinted vignette, screen shake, a held breath before the crack, extra rings,
  and rainbow rays.
- HUD: Pets is the fourth big menu button. Settings moved to a small pill beside Home.

### Round 90 (Rayyan, 2026-12-06): eggs in the middle, a Robux egg, nerfed buffs, Tier III specials
- Rayyan: "eggs should be in the middle not per player, and add a robux one, and make the animation
  more dramatic. Nerf the eggs... grant the tier IIIs for each pet a special effect".
- The egg stands moved from every plot's yard 1 to the hub plaza: four stands round the fountain
  on the diagonals (clear of the avenue and the driveways), each on its own round stage with a big
  egg, a held prompt and its price + odds sign. The Pets panel has **Go to Eggs** (teleports you
  in front of the Basic Egg).
- **Star Egg** (Robux, product `egg_star`, 99 R$): Epic 55%, Legendary 35%, Mythic 10%; mutations
  as usual. Its prompt opens the purchase; the receipt hatches the pet (even past a full bag).
- **Nerf:** rarity ×1 / 1.5 / 2.2 / 3.2 / 4.6 / 6.5, tiers I ×1, II ×3.2, III ×10 (a merge still
  beats the three it eats), Golden ×1.3, Rainbow ×1.7; bases cash 3%, luck 3%, others 2%; caps
  cash +150%, luck +100%, catch +50%, throw/squeeze/walk +40%.
- **Tier III specials:** each species' Tier III makes its own squishy pay more on its stage's line
  (+25% Common .. +150% Mythic, × mutation; capped at +400% a line): Dumpling Rush, Butter Glaze,
  Boba Burst, Mochi Pound, Gummy Bounce, Cloud Step (also +20% walk speed), Crystal Shine,
  Galaxy Pull. Cards show the special's name; the selected pet's actions show what it does (or what
  it will unlock at Tier III).
- **Hatch drama:** darker scene, a bigger egg, the shake in beats (wobble, still, harder wobble)
  with a crack drawn on the shell, a ring and a pop each beat; light leaks through the cracks on
  the last beat; a held breath (the egg swells); the world camera punches out and the screen jolts
  on the crack; Rare+ or mutated pets show as a dark silhouette with a "?" before their colours
  flash in; the rarity ("RAINBOW MYTHIC!") slams in big over the pet.
- Squeezers: uploaded models come back mirrored across X and `Assets:place` used the unmirrored
  bbox centre, so any model off-centre on X sat 2 × that offset away (the stage 2 waffle iron's
  griddle lay on the deck and its lid swung about the wrong end). Fixed in `build/lib/Assets`;
  squeezer art is turned half way round so the spec's hinge/tray/dial positions hold.
