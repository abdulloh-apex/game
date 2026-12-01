# Powder Rush

**Made by Abdulloh and Henry**

Powder Rush is a 3D sledding game that runs in your browser. You ride down an endless mountain in first person, dodging obstacles, launching off ramps, landing tricks and collecting gifts and coins to buy new sleds. There are two maps: a snowy forest and a desert full of cactuses.

## Play

Open `index.html` in a modern browser, or play online at **https://abdulloh-apex.github.io/game/**.

## Controls

| Action | Keyboard | Phone |
|---|---|---|
| Steer | ← → or A / D | Hold the left or right side of the screen |
| Hop | Space | Swipe up |
| Backflip (after a ramp) | Space in the air | Swipe up in the air, or the Flip button |
| Spin | X in the air (Q / E pick the direction) | Swipe sideways in the air, or the Spin button |
| Grab | C in the air | Swipe down in the air, or the Grab button |
| UFO powers | G ghost · B ultra speed · F fly | Buttons on the right |
| Pause | P or Esc | Pause button |
| Mute | M | Sound button in the menu |

Stack several tricks in one jump for a big combo, but finish every trick before you land.

## Features

- Two maps, picked at the top of the menu. The game remembers your choice.
  - **Snow Peak:** pine forest, rocks, stumps, snowmen and cabins. You collect gifts.
  - **Desert Dunes:** a big sun, saguaro and prickly pear cactuses, Joshua trees, agave, yucca, ocotillo, rolling tumbleweeds, red rocks, hoodoos, mesas, cow skulls, palm trees, adobe houses and windmills. You collect coins.
- Tricks: backflips off ramps, spins and grabs off any jump, combos and stacked-trick bonuses
- Missions that pay bonus gifts or coins, with harder ones as you go
- A garage on each map: 10 snow sleds bought with gifts and 8 desert sleds bought with coins (Sandboard, Cardboard Box, Cactus Cruiser, Sand Rail, Magic Carpet, Golden Scarab, Pharaoh's Barge, Sun Chariot)
- A legendary UFO for both maps with ghost mode, ultra speed and fly mode. It costs 10,000,000 coins, or you can unlock it with a secret code in the Codes menu.
- First-person rider view, crash camera, sound effects, falling snow, sand spray and sled tracks
- Saves your best scores, gifts, coins, sleds and missions in your browser. Saves from older versions carry over.
- Online leaderboard with Snow Peak, Desert, Gifts and Coins tabs. UFO scores get a UFO badge.
- Player names: everyone starts as "Player N" and can pick their own name. Names are one per person (look-alike copies count as the same name) and rude words are blocked.
- A blue verified checkmark for players who redeem a secret code

## Leaderboard setup

The leaderboard and names use a free [Supabase](https://supabase.com) database. Players never sign in.

1. Create a Supabase project, open the SQL Editor, paste in `supabase/leaderboard.sql` and run it.
2. Put the project URL and the publishable (anon) key into the `LB` line near the top of the game script in `index.html`.

Until that's done, the game works normally and the online parts stay hidden. This copy of the game is already connected to its Supabase project.

## Built with

[three.js](https://threejs.org/) (loaded from a CDN), plain HTML, CSS and JavaScript. Everything is in a single `index.html` file, so there's no build step.

## Links

- Instagram: [@dreaming_silent_guy](https://www.instagram.com/dreaming_silent_guy/)
- GitHub: [abdulloh-apex](https://github.com/abdulloh-apex)
- YouTube: [@AbdullohDovlatboev](https://www.youtube.com/@AbdullohDovlatboev)
- Email: abdulloh.apex@gmail.com
