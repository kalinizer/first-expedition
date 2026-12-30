# Benchmark

The game itself is the benchmark scene. Pictures: `../art/visual_overhaul/` (five seeds, all moods, before and after, all facilities).
The layered material is `render/shaders/world.gdshader`: colour, normal, roughness, variation, edge wear, dirt, moss, wetness, snow. The moods follow the clock (`data/daylight.json`).

Frame cost, draw calls and memory for each quality level: `../DEVICE_PROFILING.md`.

## Stress, 8 against 20 people at home
Seed 707, first terrace, everything built, 1600×900, RX 470, one window at a time.

| Level | 8 people | 20 people | Calls |
|---|---|---|---|
| low | not read (the counter gave 0) | 3.0 ms | 20 + 0 |
| medium | 5.6 ms | 5.6 ms | 20 + 7 |
| high | 8.8 ms | 8.8 ms | 20 + 7 |
| ultra | 11.9 ms | 12.0 ms | 20 + 9 |

Twelve more people cost nothing that can be measured on the card: they are drawn in one call. **No phone has been measured.**

## Thirty days at home
`tests/Days.gd`, 12 accounts (seeds 1 to 12), day 5 to day 30, averages of each three:
gold 3,300 to 5,250, rations 30 to 52, people 6.7 to 9 at day 5 and 10.7 to 11.7 at day 30. Nothing runs away or runs dry, so no number was changed.
The bot of this report climbs no further than floor 3, so it says nothing about the balance of later floors.

## Gear
Quality shows in shape and material (`ui/parts/GearPlate.gd`, `gear.jpg`): rag, board, riveted iron, stepped steel, a pointed plate edged in gold. A red seal means it has killed a boss.
