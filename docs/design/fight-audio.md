# Sounding a card collision

Listen for one action. The edge skims, the faces bend, and the table answers. Cover the picture and count the attacks. If the answer sounds like another card striking, soften its leading edge or remove it.

## How to make another take

1. **Pick the material first.** Cut several real contacts from a deck. Level-match short excerpts of leather, wood and paper alongside them. The deck should still be recognisable when the bass and room are muted. Early synthetic tests sounded hollow. Adding bass or widening a single transient did little to change that.
2. **Build one complete gesture.** Put a crisp face at contact, leather underneath and a slower, centred wood response behind it. Use a separate band of saturated low mids to carry weight on a small speaker. Cut the middle by ear. Two irregular paper creases fill the gap between Riffle’s bright front and the table. A steady bed of noise obscures the card.
3. **Let the space arrive late.** Place quiet reflections between 8 and 37 ms and open a diffuse stereo tail after contact. Keep the dry centre strong in mono. Try a single dark, softened return. Mute it again while watching recoil. Riffle has a return about 67 ms in. Flick uses another edge recording there. A distinct echo easily suggests an extra attack.
4. **Vary the performance before pitch.** Change the source cut, pressure and release. Riffle rolls in, Palm starts on padded leather, Flick has two short pickups and snaps back. Keep the room and loudness comparable. Three edits with the same rise and different tails sounded repetitive in a fight.
5. **Match, then mix.** Use light linked compression. Match a fixed 400 ms window starting 60 ms before contact to −21 LUFS. Measure oversampled peaks and compare the opening 30 ms separately. Palm’s exposed start stood out even at equal loudness. Trim it 1.5 dB through 35 ms and ease back to full level by 80 ms. Keep this exception in the render so every platform hears it.

Keep PCM imports lossless for these five short files. The [source ledger](../../assets/audio/sfx/SOURCES.md) has the recordings, hashes, exact rebuild and checks. The [renderer](../../tools/sound/card_contact.py) contains each cut and envelope. Keep outside game audio out of the bank.

## Put it in the fight

The audition master has 160 ms before contact. Riffle and Flick split off the first 155 ms as a pickup. Palm needs none. The [replay](../../src/sound/fight_audio.gd) can reserve a take and play just its pickup with 90–160 ms left. Skip a missed pickup. Trigger the body on the collision frame. The contact marker is 5 ms into that file, and damage numbers appear two frames after collision. Ability damage keeps its own time. Pausing during travel must never cause a later impact on a still board.

Use one pool across damage weights to avoid immediate repeats. The [cue table](../../assets/audio/cues.json) gives light, medium and heavy hits −5, −3.5 and −2.5 dB before small contextual changes. A heavy exchange keeps the natural pitch apart from 1% jitter. The result cue used to rise about 8 LU above a light hit during the return to the shop. Trim win, loss and tie by 5.5, 4.5 and 4 dB respectively. Try a fourth sound only if a large exchange is hard to distinguish in context.

[Hedge Run and Bracken March](../../tools/sound/fight_score.py) reuse Orchard Light’s instruments. Regenerate with `python3 -B tools/sound/fight_score.py` using NumPy, SciPy, pyloudnorm and FFmpeg with libvorbis. Hedge Run has a 90 BPM dotted-quarter pulse in 6/8 over 32 seconds. Bracken March has a 108 BPM quarter in 4/4 over 35.56 seconds. Both loops measure about −24 LUFS and play at −7 dB before the shared volume.

Start with Hedge Run and alternate on fights with a scheduled collision, including replays. Cue the opening bar so a beat falls on the first scheduled contact. Let the cards keep their own rhythm from there. A long trigger, pause or speed change can shift the alignment. Orchard Light keeps playing underneath at zero gain and fades back over 360 ms at the result.

## Check the mix

- Use the same board, attack order, audio seed and volume under both scores. Watch normal speed through the acceleration. Compare a quiet passage with a busy one. Include a blocked hit, cleave, death and result before changing the overall gain.
- Record the engine’s stereo output together with the picture. Log the replay clock at frame draw and the chosen file, gain and pitch. Correlate the pitch-adjusted waveform against that capture. Add the file’s marker offset when measuring contact. Device latency and listening fatigue need a separate check on speakers. The [browser mix](../orchestration/web-operations.md#browser-audio) also needs a separate listen because its samples bypass native panning and limiting.
- Try Pause mid-swing, Skip during a cleave and Watch again while the result is fading. Check the seams on a long fight. Return to a shop, then test mute and volume.
- Compare reference games at normal speed. In two gameplay excerpts the low band peaked about 70–80 ms after the bright band. An older Bramble hit already had a similar gap. A mixed recording can include music and other actions. It cannot tell us the number of source tracks, and separate sound files cannot establish picture sync.

[Blizzard’s audio team](https://hearthstone.blizzard.com/en-us/news/23964694) describes designing around gameplay beats. [Stradal Audio](https://stradal-audio.com/en/tutorials/sound-design/layering-sounds-for-a-huge-impact/) covers giving layers distinct jobs. [iZotope](https://izotope.com/community/blog/how-to-eq-bass) covers audible bass harmonics and [MusicRadar](https://www.musicradar.com/tuition/tech/advanced-effects-an-in-depth-look-at-reverb-123778) explains reflection timing. The cuts, levels and playback choices here are Bramble experiments.
