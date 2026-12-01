# Three visiting foes and Ash Bloom

Codex reviewed the Ink & Cel build on the 11-inch iPad Pro (M5) simulator running iPadOS 26.4 on 30 November 2026. The portrait captures use seed 54 and the default accessibility settings. The three new ordinary enemies use the studio’s existing spider, beetle and weathercock performances at a smaller scale. Their ordinary encounter roles, attack timing and counters are new. [Registered drawings and pose order](../../ArtSource/InkCel/JourneyCast/pose-orders.json) · [Three full room views](visiting-foes.jpg)

| Gameplay recording | Observation |
| --- | --- |
| 0.0–2.9 s · Bobbin Spider, room 3 | The legs tuck before the spider drops. The silk pays out from the underside of the same ledge and draws the spider back up more slowly. The first capture crowded its pale abdomen against the foliage. The revised rest position clears the painted stone and leaves the suspension visible. |
| 2.9–5.4 s · Gilt Mender, room 8 | The small royal beetle holds its fans shut beside the first relay lamp, then opens them toward the wounded Herald below. The warning and recovery stay with the beetle. Its gold fans share a hue with the lamp, so their separation in silhouette matters here. |
| 5.4–8.6 s · Vane Finch, room 13 | The copper bird braces on the upper-right ledge, turns out its wing and releases one low bolt. That bolt crosses the same tier on its return from the right wall. |
| 8.6–10.7 s · Ash Bloom, room 1 | The ordinary needle defeats the floor sentry. Coral-and-honey embers separate from the sentry’s location while the two collected sparks return to Loom. The travelling flame shapes remain visible against both blue wall and brass. |

The film preserves simulation speed. The DEBUG setups position Loom for a spider drop or a finch warning and wound the mender’s ally. A separate last-sentry setup equips Ash Bloom and delays the first needle. Actual collision, projectile motion, enemy decisions and death events run through the ordinary simulation. The full-room stills show their standard spawn positions. The low finch bolt can be harder to follow once several rooftop enemies have fired. [Gameplay recording](foes-and-embers.mp4)

The encounter tests exercise first appearances over 64 seeds, the spider’s return to its attachment, a mender interrupted by its target’s death, and the finch bolt’s single rebound. A workbench test equips Ash Bloom, restores the round with five embers in flight, then verifies that one can kill a second enemy before another needle fires. No runtime image was added or re-exported for these changes. [Encounter tests](../../Tests/RushCoreTests/CombatContinuityTests.swift) · [Workbench tests](../../Tests/RushCoreTests/WorkbenchTests.swift)
