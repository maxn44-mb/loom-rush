# Loom Rush

An offline, native iOS arcade roguelike. Follow Loom across the tarn to a castle with one window still alight. Its entrance hall opens into the Lumen Works. Move, jump, stomp and assemble a different lamp each round. The route spans five worlds, with rounds of up to six rooms in the current world. Each world has its own score, enemy and guardian.

[Watch Loom’s arrival on the unfolded Duo](Evidence/Castle/arrival.mp4) · [Transparent Loom Rush logo](ArtSource/LoomRush-wordmark.png)

## Ink & Cel

Loom Rush opens in Ink & Cel. To use the original pixel artwork, choose **Settings → Art style → Classic** in the castle. Either choice follows the same round, wardrobe and journal. The paper finish and chamber arrangement have their own switches.

The scenery moves as Loom moves. In **Settings → Background movement**, Subtle gives the painted layers a small drift and Active gives them a longer sweep. Off and Reduce Motion hold them still. The Bellkeeper’s overture opens the first guardian fight in room six. Each guardian finishes its entrance before combat begins. Four later worlds carry the music from a court dance to the rhythm of a sluice gate. A completed twelve-leaf window sends a light down to a shrine under the hall. The three shrines light from left to right. Completing the trio takes Loom to the next world and its own walkable landing.

[Watch the Bellkeeper](Evidence/InkCel/Bellkeeper/encounter.mp4) · [Watch the first shrine light](Evidence/InkCel/Release9/shrine-flight.mp4) · [Compare the backgrounds in play](Evidence/InkCel/Release9/in-game-comparison.jpg) · [Art direction](ArtSource/InkCel/Direction.md) · [Verification](TESTING.md)

## The five-world journey

| Rooms | World | Signature enemy | Guardian |
| --- | --- | --- | --- |
| 1–6 | The Lamp Works | Rivet Crawler | The Bellkeeper |
| 7–12 | The Royal Castle | Herald Beetle | The Gilt Regent |
| 13–18 | The Castle Rooftops | Gutter Hopper | The Vane Warden |
| 19–24 | The Cloud Sea | Lantern Moth | The Nimbus Weaver |
| 25–30 | The Dungeons | Lock Sentry | The Sluice Keeper |

Enter the lit arch in the castle to play. A guardian can end the round and send Loom home. Light all three shrines to travel onward; the final dedication in the Dungeons completes the journey. Save & return leaves the round at its arch. End round banks the result and returns directly to the hall. World path beneath the hall opens the illustrated route in the castle ledger.

**Development builds only.** In Debug, open **Testing lab → One firefly short** to rehearse the third dedication in your current world. Approach the sentry and clear the room to see the last pane light, the third shrine receive its firefly, and the destination open. For another world, select **Rooms** beside its name and choose **One firefly short** there. Tapping a world name opens its walkable main menu. Practice runs and purchases use a separate temporary journal.

**Firefly windows.** Each world has its own twelve-pane fixture on its landing. A cleared room sends one firefly home. On arrival, the glass sounds a note from the world where the light was earned. Tap the hall window to browse the five designs, check their counts or choose **Sound the glass** to hear one.

[Watch the journey with its music](Evidence/Journey/journey-preview.mp4) · [See all five worlds side by side](Evidence/Journey/five-worlds.jpg)

## Run

Open **RoomRush.xcodeproj**, choose the **RoomRush** scheme and choose an iOS 17 or later simulator. Press **Run**. The project uses the installed Apple SDK and local Swift packages. It needs no network downloads.

For an iPhone or iPad, pair the device with Xcode, enable Developer Mode if requested, select the existing development team under the RoomRush target’s **Signing & Capabilities**. The existing installation uses `games.lumenworks.roomrush`. Keeping its identifier and team lets Xcode update that installation in place. Select the device and run. For a distribution build, use **Any iOS Device** and **Product → Archive** after configuring signing.

[Watch the first hunt on iPhone](Evidence/arcade-hunt.mp4) or view [the revised bell chamber](Evidence/arcade-bellkeeper.png).

## Controls

- Each cold launch opens with a skippable eight-second flight across the tarn and through the castle’s watergate. The hall’s short, playable lesson introduces the controls, hearts, sparks and fittings. Both the flight and the lesson can be skipped. Replay the flight in Settings or practise again from the ledger.
- Walk through the illuminated arch to begin or resume a round. Tapping it or activating its VoiceOver button also works. Examine the ledger, lamplighters’ stand or star globe to open the journal, choose a pilot or visit the daily route.
- Record a first round to open the sanctuary. Discovering fittings and bringing bells home restores the hall and Loom’s nest. Spend unspent sparks at the hall wardrobe to dress a lamplighter, change a Rush trail or furnish the sanctuary.
- Four continuous regions cover the lower safe area. From left to right they move left, move right, Rush and jump. Slide within the left half to change direction. Hold one thumb there while using the other to act. Tap jump for a short hop, hold it for a full-height jump, and land on enemies to stomp.
- Tap Rush to cut through a foe or turn incoming fire back on its source. A stomp immediately recharges Rush. The needle fires automatically at close range.
- Light three lamps in relay rooms, hunt the marked guard in warden rooms and face the Bellkeeper in room six. After each even room through room 28, tap one of the three illustrated power-ups to equip it and start the next room. You can spend five sparks to redraw once before choosing. The final guardian completes the journey.
- Keyboard controls are A/D or the arrows to move, space/W/up to jump, X or Shift to Rush, and P to pause or resume. Escape also toggles pause while the playfield has keyboard focus. An extended controller uses the D-pad or left stick, A to jump, X to Rush and Menu to pause. E or controller Y examines a nearby castle object.
- The pause menu can save a run for later. Settings include a live touch-layout preview, control placement, independent audio levels, haptics and motion options.
- When the final heart goes out, Loom’s spark rises and the room fades to black before the results appear. Play Again starts a fresh round from the results, and Return Home takes you to the castle with the sparks you banked.

## Project

- `Sources/RushCore` holds deterministic movement, combat, room generation and validation.
- `Sources/RushSave` holds the versioned local journal and checkpoints.
- `App/Play` renders the simulation with SpriteKit and owns input.
- `App/Interface` connects SwiftUI menus, HUD and run lifecycle.
- `App/Media`, `App/Art` and `ArtSource` contain the audio, artwork and original production sources.
- See [testing and evidence](TESTING.md), [design](GAME_DESIGN.md), the [permanent Ink & Cel art direction](ARTWORK.md), [provenance](ASSET_LICENSES.md) and [release path](ROADMAP.md).
