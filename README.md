<p align="center"><img src="assets/tern/header.png" alt="Tern: a white bird above the name, in front of a dark station with a planet outside its windows"></p>

Tern is a first-person shooter for the Garmin fēnix 9 Pro.

<p align="center">
  <strong><a href="https://sbrown345.github.io/watch-games/tern/">▶ Play it in your browser</a></strong> (45 MB)<br>
  <a href="https://sbrown345.github.io/watch-games/playthrough/">Watch all of it played</a>, in 19 minutes. That gives away the story.
</p>

<p align="center">
  <img src="assets/tern/clips/portal.webp" width="440" alt="Walking towards a blue ring on a wall of screens, through it, and out at the other end of the same room, with the ring ahead again">
  <br>
  <sub>The linker joins two walls. Here they face each other, so you walk in at one and come out opposite it. Filmed in the simulator, like the clips below.</sub>
</p>

You work nights on a space station, also called Tern, where the other twelve of the crew are asleep. On night 61 there's a bang. Your mug slides along the bench into Wren's, the lights drop, and the door out of the stores has lost its power.

The gun is lying on the floor by the racks. You pick it up and shoot the fuse box with it, which puts out what light there was. Then red emergency lamps come on, one after another, down the aisle behind you, and two machines are standing in it. A sign on the wall says *Stay where you are*.

The way on from there is through a cracked wall and into the garden, which nobody has cut back for a long time. Beside the lake you find a gardener's visor. With it on you see the same room 214 days ago, when the painted sky was still blue and you could see the two lamps that are now under the ivy. You need both of them to get the vines off the gate.

<p align="center">
  <img src="assets/tern/garden-now.png" width="40%" alt="The garden now: dark, overgrown, with panels of the painted sky fallen off">
  <img src="assets/tern/garden-then.png" width="40%" alt="The same view through the visor, marked 214 days ago: blue sky, trimmed beds and a lamp shining across the lake">
</p>

Under the lake is the drain, where there's a machine on four legs, a lot taller than you. To begin with it only walks while you aren't looking at its lamp. The Keeper, which runs the station, would like you to stop all this. It speaks up now and then to say things like *Do not open*.

There are six drums for the gun. One throws lightning that jumps between machines, and another fires five rivets at a time. The linker does no damage. You shoot it at two bare walls and it joins them, so you can walk in at one and out at the other, or stand where you are and fire through.

<p align="center">
  <img src="assets/tern/stores.png" width="32%" alt="An aisle between tall racks, lit red by one lamp, with two machines at the far end">
  <img src="assets/tern/drain.png" width="32%" alt="The legs, claw and round lit lamp of a machine much taller than you, under the words Don't look away">
  <img src="assets/tern/linker.png" width="32%" alt="A bare wall with an orange oval in it, and through the oval a different part of the workshop">
</p>

The story runs to twelve levels and has an ending.

## Clips

These were filmed in [monkeyjump](https://github.com/sbrown345/monkeyjump), the simulator Tern is built with. The frames keep the timing it predicts for the watch. The one where the lights go out has some of the darkness cut from it.

<table>
  <tr>
    <td width="50%" align="center" valign="top">
      <img src="assets/tern/clips/blackout.webp" width="300" alt="A shot puts out a lit fuse box and the room goes black. Red lamps come on, the furthest first, and show two machines standing between tall racks">
      <br>
      Shooting the fuse box puts the lights out. Then the red lamps come on.
    </td>
    <td width="50%" align="center" valign="top">
      <img src="assets/tern/clips/visor.webp" width="300" alt="A dark, overgrown garden changes from the top of the screen down into a bright one with a blue sky, then back">
      <br>
      Putting the visor on, and taking it off again.
    </td>
  </tr>
  <tr>
    <td width="50%" align="center" valign="top">
      <img src="assets/tern/clips/vines.webp" width="300" alt="Two beams of light meet on a wall of vines, which let go of a door with a round window">
      <br>
      Both of the garden's lamps on the vines over the gate.
    </td>
    <td width="50%" align="center" valign="top">
      <img src="assets/tern/clips/screens.webp" width="300" alt="Walking up to a security screen that shows a machine beside a canister. A press of the button under it blows the canister up on the screen">
      <br>
      A security camera shows another room as it is now. The button sets off the trap in there.
    </td>
  </tr>
  <tr>
    <td width="50%" align="center" valign="top">
      <img src="assets/tern/clips/giant.webp" width="300" alt="A machine on four tall legs in a dark hall. Its round lamp flickers and comes on">
      <br>
      The machine in the drain, as its lamp comes on.
    </td>
    <td width="50%" align="center" valign="top">
      <img src="assets/tern/clips/shutters.webp" width="300" alt="Shutters roll up from a row of tall windows. Outside are a planet with green northern lights, and then the sun rising over its edge">
      <br>
      The shutters going up on the Star Deck, and the sun coming up outside.
    </td>
  </tr>
</table>

## Playing it

UP and DOWN walk you forwards and back. Hold a finger on the left or right of the screen to turn. START fires, and when a hand appears in the corner it works whatever is in front of you. Swipe up for the next drum. BACK pauses, and from there you can look at a map or save.

You and the Keeper both have voices, with subtitles. The sound is off until you tap the speaker on the title screen.

The [notes on the game](game/README.md) have the rest of the controls and how it all works. The [plan](game/PLAN.md) gives away the whole story.

## Getting it running

Tern isn't in Garmin's store, so you have to build it. It only runs on the fēnix 9 Pro 51 mm. You need [Bun](https://bun.sh/), Java 21, Garmin's [Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/) with the files for that watch downloaded in the SDK Manager, and [monkeyjump](https://github.com/sbrown345/monkeyjump) (`mj`) installed and linked.

Install and link `mj` first so Tern's `bun install` resolves the `monkeyjump` package:

```sh
git clone https://github.com/sbrown345/monkeyjump.git ~/.monkeyjump/repo
cd ~/.monkeyjump/repo
bun install --frozen-lockfile
bun link
```

Then clone Tern, install its dependencies, and build:

```sh
git clone https://github.com/sbrown345/tern.git
cd tern
bun install --frozen-lockfile
bun game/art/getsounds.ts --standins
mj build game --release
```

Tern's own sound effects aren't in this repo, because ElevenLabs' terms don't let them be published as separate files. `--standins` makes **low quality** ones of the same length, only for trying the build. The game sounds much better with its own. The voices are the real ones.

The build needs a lot of memory. If Java runs out, put `JAVA_TOOL_OPTIONS=-Xmx16g` in front of the last command.

Plug the watch in and copy the game over. The watch installs it when you unplug it.

```sh
mj device push game/bin/release/Tern.prg
```

To make your own copy of the browser version, which starts with its sound on, build it and open `out/tern.html`:

```sh
mj build game --release --jungle game/web.jungle --out out/web/Tern.prg
mj web out/web/Tern.prg out/tern.html --page game/web.json
```

The app is 30 MB, mostly pictures and sound. Playing each level through in the simulator gives averages of about 10 to 16 frames a second, depending on the level. That is the simulator's prediction of the watch's speed.

## What else is in here

Tern began as a demo for [monkeyjump](https://github.com/sbrown345/monkeyjump), the watch simulator it is built and tested with. monkeyjump runs Garmin watch apps on a computer without a watch, draws what they would show, and predicts how long each frame would take. This repository uses the installed `monkeyjump` package and no longer carries a copy of monkeyjump or its other demos. The game is in [`game`](game) and its 3D engine is in [`engine`](engine).

The code is under the [MIT licence](LICENSE). The voices, sounds, fonts and some of the pictures have terms of their own, which [CREDITS.md](CREDITS.md) lists.

Tern is not affiliated with Garmin.
