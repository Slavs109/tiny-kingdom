# Roadmap, Godot game

Measured against the expansion brief. **Tested** means automated tests cover it. **Partly** says what is still missing. **Planned** means nothing is there yet.

| # | Brief | State | What is missing |
| --- | --- | --- | --- |
| 3 | Art direction | Partly | A second look, paper craft, can be chosen in Settings and waits for approval. Figures bend, step, wind up and strike from single paintings. Separate faces and expressions are still missing |
| 4 | Walkable town | Tested, partly | Town seen from above with roads, drag, pinch and a whole-valley view. Dungeons have interiors; houses do not |
| 5 | Citizens with their own lives | Tested, partly | Work, marriage, children, aging, death, moving away. They do not yet buy property or found their own businesses |
| 6 | Relationships | Tested, partly | Friendship, feuds, marriage, memories. Rumors do not spread or change yet |
| 7 | Dialogue | Tested | Branching talks: six topics, three tones, answers by nature, trust, mood and real events, with lasting effects. Neighbors also chat with each other in bubbles |
| 8 | Animals and pets | Tested, partly | Six companions grow from baby to legend by fighting, with bonds and three abilities each. Farm animals and wildlife keep to their own places. No breeding |
| 9 | Building | Tested | 24 buildings with materials, crews, time and upkeep. No free placement or decoration |
| 10 | Economy | Tested, partly | Production chains, three firms, wages, food prices. No inflation or rent |
| 11 | Law and morality | Partly | Taxes, law, crime, four factions. One legitimacy score, not a many-sided reputation |
| 12 | Court | Partly | Factions, claims, mutiny, spies. No appointed ministers |
| 13 | Dynasty | Tested | Courting, dates, a proposal and a wedding with a citizen (adults only), marriage, heirs, succession, regents, rival claims |
| 14, 15 | World and lore | Tested, partly | 20 seeded regions, three realms that trade and fight. The history of the valley is told by three embers |
| 16, 17 | Heroes and classes | Tested, partly | 13 classes, 26 specializations. The ruler starts as a peasant; rank and armor change how they look. Heroes do not change clothes yet. No visual skill tree |
| 18, 19 | Magic, alchemy, items | Partly | Mana, spells, enchantments. No potions or crafting table |
| 20 | Combat | Tested | Real-time field battles steered by hand (stick, strike combo, block and perfect block, dodge, fury) or left to the ruler; eight ways enemies fight, warned ground, a Queen with three attacks; plus animated turn-based duels |
| 21 | Monster contracts | Planned | |
| 22 | Quests | Partly | Petitions and a royal trail. A long story in six chapters |
| 24 | Storytellers | Tested | All six, 30 events, two answers each |
| 26 | Seasons and weather | Tested | |
| 27 | Culture and religion | Planned | Faiths exist as a label only |
| 28 | Chronicle | Tested | |
| 29 | Delegation | Planned | Observer mode governs by itself, but officials cannot be appointed |
| 30 | Endings | Tested | Three, chosen at the end of the long story, with an epilogue built from the kingdom |
| 31 | Interface | Tested, partly | Every page opens on a picture. No search or family-tree drawing |
| 32 | Sound | Done | Eight tracks, three ambiences, effects, three volume controls |
| 33, 35 | Saves, tests, Android | See PROJECT_STATE.md | |

The screen starts almost empty. A goal card at the top says the next thing to do and the world marks where it is; Build, World and Kingdom appear when there is a use for them, and Kingdom leads to the market, company, court, journal, ruler and companions. A new reign opens with four short pictures that can be skipped.

New kingdoms start with nothing: no goods, buildings or people. Settlers arrive by themselves once there is a roof and food.

Controls in the town: seen from above, nobody to steer. Drag, pinch or the stick move the view; a tap opens the choices around a thing; holding lifts people, crates and lost animals. In the wilds: tap or joystick to walk, and one round action button that uses whatever is nearest (trees, rocks, bushes, river, people, animals, fires, doors, monsters). Doors, fights and journeys share one transition, `passage()` in `theatre.gd`; dungeon fights begin and end where everybody stands.

Citizens are cut out of the owner's own figures by `tools/godot-art/citizens.py` (12 figures of the paper-craft pack; skin, hair and clothes are recolored), so each has their own look, and children take after their parents. They carry what they are using. Buildings go from humble to settled to grand (level 1, 2 and 5) and gather lamps, paving, banners and more around them; tapping one explains what it does now and at the next level, and who works there.

The town runs on its own hours. Trades keep their own shifts, guards patrol at night, shops open and close, buildings wear out and can be entered. Herds breed and pass on traits, six beds take eight crops, and the shops turn both into goods whose price follows season and supply. Jobs appear as things in the world (crates, fires, foxes, quarrels), and what is decided there is remembered and comes back days later.

Families inherit savings and a trade, caravans come and go by the south road, and hail can flatten a bed. Still open from the god-view design: buildings are seen from the side when entered rather than walked through freely.

Battles: `battle.gd` holds the rules in fixed steps of a thirtieth of a second and never looks at the screen; `theatre.gd` glides between the steps, moves the camera and draws. The player's thumbs reach it through `steer`, `block()` and the commands Strike and Dodge. Four seconds without a touch and the ruler fights by himself again, which is also how every fight in the tests is settled.

The pages of state are in `scrolls.gd`: an animated picture (`tableau.gd`), cards with a figure and a line of text, and strips for news.

The long story lives in `saga.gd` (words, conditions, consequences) and `world.saga` (what has happened, optional in saves). `world.gd` lets a scene break in when nothing else is going on; `book.gd` shows it. Corvin Vale fights three duels and learns from whatever the player did most. Losing never blocks the story. Each dungeon has its own warden, with one of three ways of fighting. `world.trial` holds the difficulty.
