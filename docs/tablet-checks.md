# Bloomville on iPad

Record the source commit, package SHA-256, iPad model, iPadOS version, orientation, Low Power Mode and whether the game opened in Safari or from the Home Screen. Keep results anonymous. Use a disposable game and profile for failure and recovery tests. Leave a player's website data intact.

## Save and play

1. Start on the previous build with a known test save. Note the houses, rooms, pet, decorated cake, artwork, stickers, coins and high scores. Keep a second tab open. After publication choose **Save & update** in the playing tab and compare the contents.
2. Wait for offline readiness, close Safari, disconnect, reopen the same address and compare again. Repeat the update and offline check in the Home Screen installation using its own test save. Record each storage context separately.
3. On two devices, test a profile transfer. Make divergent edits using the test profile, exercise each conflict choice in a separate trial, then test restoring a backup. Check that the expected copy and sync time survive a restart.
4. Open the profile keyboard. Expand and collapse Safari's bars, rotate both ways and try each handedness. Check that the action, map and close controls remain reachable. Rotate and switch apps while dragging a brush, furniture and a toy. A fresh press should be needed to continue. Repeat with Reduce Motion.
5. Listen to piano, Music Studio loops and the shell song with Instruments and Effects toggled independently. Mute all audio, switch apps and return. Check for duplicate notes, silence after unmuting or unexpected sounds.

## Timing a run

Open the game with `#performance` at the end of its address. If the game is already open, save and reload with that suffix. Tap **Measure 60s** and play. **Stop test** ends a run early. **Done** clears the result for another run. Loading the ordinary address without the suffix removes the panel. Results stay in memory in that tab.

For each cold run use a separate fresh test browser profile or a fresh test origin. For a warm run reopen with the offline cache ready in that same context. Never clear a player's data to simulate a cold start. Tap Play as soon as it appears and verify a response. Note retries and any visible delay. Start and stop a short measurement to see the first frame and first tap times.

| Run | First game frame (ms) | First tap to next frame (ms) | Response observed |
| --- | --- | --- | --- |
| Cold 1 | | | |
| Warm 1 | | | |
| Cold 2 | | | |
| Warm 2 | | | |
| Cold 3 | | | |
| Warm 3 | | | |

Run the following actions separately to help locate slow frames. Discard runs interrupted by backgrounding. Record each action's mean, 95th percentile, intervals over 33 ms, total intervals and tap p95 in milliseconds.

| Action | Mean | p95 | Over 33 / total | Tap p95 |
| --- | --- | --- | --- | --- |
| Walk by Library for 60 seconds, reverse and jump | | | | |
| Receive a gift | | | | |
| Open map and enter a room | | | | |
| Play Fetch | | | | |
| Play piano | | | | |

The first frame is measured from browser navigation to Godot finishing a draw. The tap measurement ends at the next draw after a pointer press reaches the canvas. A frame may precede the visible response. The panel cannot measure physical display latency or audio delay. It counts frame intervals, so a single long stall can span several missed refreshes.

## Compare the map with the street

Use the same starting progress and location each time. Alternate which mode comes first, then repeat with the other mode. Set direct entry or **Walk here** before handing over the game. Ask “Can you play with the blocks?” and “Can you play music at School?” Give no directions. Use the first block placement and first playable note as the finish points. Allow three minutes of free play after each mode and count spontaneous outdoor discoveries.

Record seconds to each activity, wrong taps, prompts and discoveries per mode. Leave the trial blank until someone plays. Do not record names, account identifiers, video or audio.

| Trial | First mode | Direct · blocks / music / wrong taps / prompts / discoveries | Walk · blocks / music / wrong taps / prompts / discoveries |
| --- | --- | --- | --- |
| 1 | Direct | | |
| 2 | Walk | | |
| 3 | Direct | | |
| 4 | Walk | | |
| 5 | Direct | | |

Look for at least four of five players reaching both activities unaided, a shorter median time to play and no drop in outdoor discovery. Check for an advantage from going second. Keep the street available during the trial. If discovery falls, try a gentle invitation to explore at room exits before changing the camera.
