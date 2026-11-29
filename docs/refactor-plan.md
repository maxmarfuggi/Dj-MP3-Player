# Refactor plan

Two products share one core:

- **Desktop app:** Electron and React. Unsigned installers are published
  from a version tag. Automatic updates are Phase 6.
- **Wall player:** a Rust app on a Raspberry Pi, with an iced UI, a platter
  and a select key, Bluetooth audio and MilkDrop through projectM. The
  screen shows the UI and is not used as a touch control.
- **Shared core:** a Rust library that reads rekordbox and Serato USBs. Both
  apps use it, so there is one copy of the hardest code.

The work is split into small pieces. Each piece has an ID, an estimate, what
it depends on, and a check that says when it's done. Tick them off as you go.

## Where things stand

Phases 0 through 4 and Track D are done. The desktop reads libraries through
the Rust core, and the release workflow publishes unsigned installers. The
wall player browses and plays on a development machine. CI cross-compiles it
for a 64-bit Pi. A Lite card on a Pi 4 boots the player, and its system
partition is mounted read-only under an overlay. The recipe that should
repeat that is `hardware/image/`. 5.1 stays open until a card prepared with
that recipe, and nothing else, boots that way on its own. The read-only USB
mount is in `hardware/usb-mount/`, and the first boot installs it before
the system partition is locked. 5.2 stays open until a rekordbox or Serato
stick inserted on the Pi shows on the list and is unchanged.

What is left is the appliance (Phase 5) and signed desktop updates (Phase 6).
Bluetooth pairing is the settings list: scan, connect, save the speaker,
and make it the default output. A speaker on the Pi is still the 5.3 check.
Licences lists the crates `cargo-deny` reports, plus the projectM offer.

Estimates are in **focused working days** for one developer who knows
TypeScript, was learning Rust, and works with an AI assistant. The
[Estimates](#estimates) section at the end adds them up.

## Ground rules

These hold for every piece:

1. **The USB is never written to.** Readers and mounts are read-only.
   Anything that has to be modified, such as the encrypted Device Library
   Plus database, is copied to a temporary folder first.
2. **The only network use is desktop updates,** added in Phase 6. The
   desktop's main process checks for and downloads updates. Nothing else in
   either app goes online, and the wall player never does. It's updated from
   a USB stick.
3. **Fixtures are the source of truth.** A change in how a library is read
   updates the fixture's `expected.json` in the same change.
4. **IDs never change silently.** Saved playlist orders are keyed by library
   and playlist IDs.
5. **The desktop app always works.** No piece leaves it broken.

## Target structure

```
apps/
  desktop/        Electron + React
  device/         Rust wall player
crates/
  djusb-core/     Rust: data model, readers, volume scanning, media helpers, shared logic
  djusb-sys/      The few OS calls the core needs, including Windows volume labels
  djusb-node/     Rust → Node bridge (napi-rs) so the desktop can use djusb-core
  djusb-projectm/ Loads projectM at runtime for the wall player's MilkDrop screen
fixtures/         Sample USB folders with expected output, used by both languages
hardware/         Enclosure and build guide
docs/             This plan, the data contract, design tokens, licence notices
```

## Decisions

| Area | Choice | Licence |
| --- | --- | --- |
| Shared core and device app | Rust | — |
| Device UI | iced | MIT |
| MilkDrop on the device | projectM, loaded at runtime as a shared library | LGPL 2.1 |
| Desktop to core | napi-rs | MIT |
| Device audio | symphonia to decode, cpal to play (PipeWire through ALSA on the Pi) | MPL 2.0 / Apache 2.0 |
| Encrypted rekordbox database | rusqlite with bundled SQLCipher | MIT / BSD |
| Device system | Raspberry Pi OS Lite, cage kiosk, udisks2, bluer, gpiocdev | Free |
| Device input | Platter turns, round key selects a row | — |
| Desktop updates | electron-builder and electron-updater, published to GitHub Releases | MIT |

## Device controls

The wall player uses the club shell in `hardware/cdj-shell/`. One encoder
sits under the platter and one momentary switch sits under the round key.
The 7" panel is a display only.

The platter and the key each do one thing:

- **Turn** moves the highlight.
- **Press** activates the highlighted row.

Every screen pins a row to the top. On a screen opened from another, that
row is named for the screen it returns to, such as **‹ Tracks** or
**‹ House**. One detent up from the first item lands on it, and it stays
put while the list scrolls. The home screen is the USB list, and its top
row is **Settings**.

Now playing is the same kind of list, shown under the artwork: **‹ Tracks**,
**Play** or **Pause**, **Volume**, **Visualizer**. Selecting **Volume**
opens the level. The platter changes it, and the top row returns to now
playing and keeps the value. Playback continues while you browse.

A track list puts **Sort** on the title line. Pressing it steps through the
list's own order, BPM ascending, and BPM descending. Playback uses the order
on screen.

While something is queued, the line under the list opens now playing. On a
visualizer the menu sits above the picture. Full screen clears it, and the
next turn of the platter brings it back.

A fast turn skips several rows. During development the arrow keys turn and
Enter presses. On the Pi the platter is the encoder on GPIO 17 and GPIO 27,
and the round key is the switch on GPIO 25. The encoder's own shaft switch
is left unwired.

---

## Phase 0: groundwork in TypeScript

Locks down today's behaviour and separates logic from Electron, so the Rust
port has an exact reference. Nothing changes for users.

- [x] **0.1 Move the app into `apps/desktop/`** · 0.5 day
  - Move `src/`, `tests/`, `package.json`, `electron.vite.config.ts`,
    `tsconfig.json` and `vitest.config.mts`. Add npm workspaces at the root
    so `npm run dev` and `npm test` still work from the top.
  - *Done when:* dev, build, typecheck and tests pass with no code changes.

- [x] **0.2 Shared fixtures** · 2–4 days · after 0.1
  - Write a script that runs `tests/helpers/pdbBuilder.ts`,
    `seratoBuilder.ts` and `sqlcipherBuilder.ts` and saves their output as
    `fixtures/<format>/<case>/volume/…`, each with an `expected.json` of the
    `Library` it should produce. Use a placeholder for the volume path and a
    fixed sort order, so the files compare the same on any machine.
  - Synthetic fixtures from the builders (committed) plus one real USB
    (local only, in `fixtures/local/`). Add other real exports later when
    someone reports a USB that doesn't load.
  - Switch the TypeScript tests to compare against `expected.json`.
  - *Done when:* every reader is checked against fixture files.

- [x] **0.3 Data contract** · 1 day · after 0.2
  - Write `docs/contract.md`: what each field in
    `apps/desktop/src/shared/types.ts` means, and the exact ID rules
    (`libraryId` is `<source>-` plus the first
    12 hex characters of the SHA-1 of the volume path; how each reader builds
    track and playlist IDs).
  - Write down the read-only rule and the temporary copy used for Device
    Library Plus.
  - *Done when:* someone could write a compatible reader from the document
    and the fixtures alone.

- [x] **0.4 Separate Electron from media serving** · 0.5–1 day · after 0.1
  - Split `src/main/mediaProtocol.ts` into a `mediaService` with no Electron
    import (resolving, file types, ranges, AIFF to WAV, the NFC/NFD retry),
    returning `{ status, headers, body }`, and a thin Electron protocol
    handler that calls it. Keep `main/index.ts` to window and IPC wiring.
  - *Done when:* nothing outside the thin handler and `index.ts` imports
    `electron` in the main process.

- [x] **0.5 Move shared logic out of the UI folder** · 1–2 days · after 0.1
  - Move `trackOrder.ts`, `keyColor.ts`, `energyFlow.ts` and `format.ts` to
    a `logic/` folder.
  - Pull the logic out of `App.tsx` into pure, tested functions in
    `logic/libraryView.ts`: finding the selected playlist, building track
    entries, building the queue, and falling back when a USB is removed.
  - *Done when:* `App.tsx` only wires state to components, and the moved
    logic has tests.

- [x] **0.6 One back-end client in the UI** · 0.5 day · after 0.1
  - Add `renderer/src/backend.ts` with `getState`, `onStateChanged`,
    `openFolder`, `trackUrl` and `artworkUrl`. Move `trackUrl` and
    `artworkUrl` out of `shared/types.ts`.
  - *Done when:* nothing else in the UI uses `window.djusb` or `media://`.

- [x] **0.7 Settings format** · 0.5 day · after 0.3
  - Define the stored format for custom playlist orders and other settings
    in `docs/contract.md`, so the device can save the same thing to a file.

## Track D: desktop releases

Independent of the Rust work. Start it any time after 0.1. It's what you
need to put out downloadable builds.

These builds are unsigned until Phase 6. They still install and run, with
warnings: Windows shows a SmartScreen screen ("More info", then "Run
anyway"), and macOS blocks the app until it's allowed in System Settings >
Privacy & Security ("Open Anyway"). Users update by downloading the new
version.

- [x] **D.1 Installers** · 1–2 days · after 0.1
  - Add electron-builder: a Windows installer (NSIS), a macOS DMG, and Linux
    AppImage and `.deb` packages.
  - *Done when:* installers build locally and the installed app runs.

- [x] **D.2 Release builds in CI** · 1–2 days · after D.1
  - A GitHub Actions workflow builds and publishes installers to GitHub
    Releases when a version tag is pushed.
  - *Done when:* pushing a tag produces a release with all installers.

## Phase 1: the Rust core

Produces exactly the same `Library` output as TypeScript on every fixture.

- [x] **1.1 Cargo workspace and CI** · 1 day · after 0.1
  - `crates/djusb-core`, with `cargo test`, `clippy`, `fmt` and `cargo-deny`
    (licence checks) in CI.
- [x] **1.2 Data model** · 1–2 days · after 0.3
  - Structs with `serde` (camelCase) matching the contract. Generate
    TypeScript types with `ts-rs`, and fail CI if they differ from
    `types.ts`.
- [x] **1.3 Path helpers** · 0.5 day · after 1.2
  - Port `paths.ts`, including the safe resolve-inside-volume check, with
    its tests.
- [x] **1.4 rekordbox `export.pdb`** · 3–5 days · after 1.3
  - Port `pdb.ts` and the playlist tree builder from `rekordbox/index.ts`.
  - *Done when:* passes the `export.pdb` fixtures.
- [x] **1.5 Serato** · 2–3 days · after 1.3
  - Port `chunks.ts`, the database and the crates.
  - *Done when:* passes the Serato fixtures.
- [x] **1.6 rekordbox Device Library Plus** · 2–4 days · after 1.4
  - Open the database with rusqlite's bundled SQLCipher, after copying it
    and its `-wal` file to a temporary folder. This replaces `sqlcipher.ts`.
  - *Done when:* passes the Device Library Plus fixtures.
- [x] **1.7 Library manager** · 2–3 days · after 1.4–1.6
  - The scan loop, adding a folder, and resolving tracks and artwork.
- [x] **1.8 Volume listing** · 2–3 days · after 1.7
  - Windows labels through `GetVolumeInformationW` (faster than the current
    PowerShell call), macOS `/Volumes`, Linux `/media`, `/run/media` and
    udisks2.
  - The Linux path is unit-tested against a sample `udisksctl dump`. The
    read-only mount is in the 5.2 recipe. Running the listing on a Pi is
    the open 5.2 check.
- [x] **1.9 Media helpers** · 2–3 days · after 1.3
  - Range parsing, AIFF as WAV, file types and the NFC/NFD retry. Port
    `range.test.ts`, `aiff.test.ts` and `paths.test.ts`.
- [x] **1.10 Shared logic** · 2–4 days · after 0.5
  - Sorting, `reconcileOrder`, Camelot keys, energy flow and harmonic
    matching, with their tests.

*Phase done when:* the Rust core passes every fixture and every ported test.

## Phase 2: desktop on the Rust core

The desktop reads libraries through the Rust core. The wall player never
depended on this phase.

- [x] **2.1 napi-rs bridge** · 3–5 days · after Phase 1
  - `crates/djusb-node` exposes the library manager and the media service to
    Electron's main process.
- [x] **2.2 Prebuilt binaries** · 2–4 days · after 2.1 and D.2
  - Build the bridge for Windows, macOS and Linux on x64 and ARM64 in the
    release workflow.
- [x] **2.3 Comparison run** · 2–3 days · after 2.2
  - Behind a setting, run both cores and log any difference on real USBs.
  - The setting was not kept. Fixture parity is the check, and the
    TypeScript readers are gone.
- [x] **2.4 Remove the TypeScript readers** · 1 day · after 2.3
  - Once no differences remain. The fixtures stay as the shared tests. The
    builders that write those fixtures stay in TypeScript.

## Phase 3: device foundations

On the Pi, list a USB and play it.

- [x] **3.1 App skeleton** · 2–3 days · after Phase 1
  - `apps/device`, an iced app that also runs on Windows for development.
    Cross-compile for the Pi with `cross` or `cargo-zigbuild`.
- [x] **3.2 Input layer** · 2–3 days · after 3.1
  - Turn and press, as in [Device controls](#device-controls). On the Pi,
    read the platter encoder and the round key through `gpiocdev`. During
    development the arrow keys turn and Enter presses. Debounce the switch,
    and skip rows when the platter is turned quickly.
- [x] **3.3 Playback engine** · 6–10 days · after 3.1
  - Decode with symphonia, play through cpal. On Linux that is ALSA, which
    PipeWire serves, so a speaker already chosen as the default output
    works, wired or Bluetooth. Queue, seek, volume, and a copy of the audio
    for the visualizers through a ring buffer. The screens do not offer a
    scrub control. Seek is how the engine restarts a track and resumes.
- [x] **3.4 Player rules in the core** · 2–4 days · after 3.3
  - The queue rules live in `djusb-core`: "previous" restarts the track
    within 3 seconds, the queue reorders without interrupting playback,
    failed tracks are skipped. The device uses them. The desktop still
    applies the same rules in `usePlayer.ts`, because its audio plays in
    the window.
- [x] **3.5 Settings storage** · 1 day · after 0.7
  - Settings and custom orders in a JSON file, in the contract's format.
    The device reads a saved order when it shows that playlist. It does not
    rearrange tracks. `displayColor` is the wall colour. Green is left out
    of the file.

*Phase done when:* the Pi lists a USB and plays to wired or Bluetooth output.
The app does this on a development machine, and CI builds the Pi binary.
Playing on the Pi itself waits for the image in Phase 5.

## Phase 4: device UI

The full experience, driven by the platter and the select key, with the
desktop's look.

- [x] **4.1 Design tokens** · 1–2 days · after 3.1
  - One tokens file for colours, fonts and spacing, generating CSS variables
    for the desktop and Rust constants for the device.
- [x] **4.2 Screens** · 8–12 days · after 3.2 and 4.1
  - USB sources, playlists, tracks, now playing, visualizers, and settings
    (Bluetooth, volume limit, colour, about and licences). Each screen
    follows [Device controls](#device-controls): one highlighted row, a
    pinned top row, and type large enough to read from the wall.
  - Colour is phosphor green, a set of other swatches, and variable scan.
  - Bluetooth is a notice until 5.3. Licences is a short list, plus the
    projectM offer, until 5.4.
  - The device display is a radio panel. The desktop keeps the shared
    palette.
- [x] **4.3 Deck** · 4–6 days · after 4.2
  - A CDJ performance screen in place of the device turntable: title, key,
    remaining time, tempo, a scrolling waveform with beat marks, and a
    full-track overview. The waveform is scanned from the file. Beat marks
    use the track's BPM from the start of the file. The desktop keeps its
    turntable and offers this deck as another visualizer.
- [x] **4.4 Waveform and equalizer** · 3–5 days · after 3.3
  - Port `Waveform.tsx` and `equalizerBands.ts`, fed by the audio copy and
    `rustfft`. The device scans peaks from the file as it reads, and
    preloads the next track's waveform. Theme cycles the waveform through
    white, red, blue, and Pulse, and the equalizer through Mirror, LED, and
    Fire.
- [x] **4.5 MilkDrop** · 4–8 days · after 3.3
  - projectM as a separate full-screen mode at a reduced resolution, with
    preset pack choice. `crates/djusb-projectm` loads the shared library at
    runtime. Follow the LGPL: shared library, notices, source offer.
  - A built-in pack (phosphor, spin, tunnel, drift, sparks, swell) is
    written next to settings on startup. Other packs can sit beside it.

*Phase done when:* a whole browse-and-play session works with the platter
and the select key, including leaving every screen through its top row.

## Phase 5: appliance

5.1 is in progress on a Pi 4. The platter and the select key are not fitted
yet, so a USB keyboard stands in: Up and Left turn one way, Down and Right
the other, Enter presses. No further UI changes until a fresh flash matches
the boot list below. The Serato row on a rekordbox stick waits with that.

These pieces turn the binary into a box you can power on.

- [ ] **5.1 System image** · 4–7 days · after Phase 3
  - Raspberry Pi OS Lite, the app as a system service under the cage kiosk,
    a boot splash, and a read-only system partition so pulling the power
    can't corrupt it.
  - *Done when:* a card flashed from the recipe boots to the USB list with
    no keyboard, and a settings change survives pulling the power.
  - Already shown on the bench:
    - [x] The Pi binary runs, built with `cross` for `aarch64-unknown-linux-gnu`.
    - [x] cage replaces the desktop. No taskbar, no login, no notifications.
    - [x] Landscape needs two settings. The boot line carries
      `video=DSI-1:panel_orientation=left_side_up`. cage does not follow
      that, so `djusb-kiosk` runs `wlr-randr --output DSI-1 --transform 90`
      before the player. The desktop Screens setting does not apply.
    - [x] A stick that is already mounted shows on the USB list. An empty
      list is the right 5.1 result. Mounting it is 5.2.
    - [x] On the current card the system partition (`mmcblk0p2`) is mounted
      read-only, and the running root is an overlay. SSH answers, and
      `sudo shutdown -h now` powers it down cleanly. That card was finished
      by hand. It is not yet proof of the recipe.
  - The recipe is `hardware/image/`. Flash Raspberry Pi OS Lite (64-bit)
    with Imager, user `admin`, SSH and Wi-Fi on, and leave the card in.
    `prepare-boot.ps1` copies the player onto the boot partition and arms
    `djusb-firstboot.sh`. The first boot needs the network once, to install
    cage. It then locks the system partition and reboots into the player.
    Settings go in an ext4 image on the boot partition, mounted at
    `/var/lib/djusb`, so a power cut keeps them. The boot partition stays
    writable for that image. The system partition is the one that rejects
    writes.
  - Each reflash of this card has to come up like this, with no commands
    typed on the Pi afterwards:
    - [ ] Splash, then the USB list, landscape, and no login prompt.
    - [x] The keyboard is not required for that screen to appear.
    - [ ] Pulling the power during boot and at the USB list brings the same
      screen back.
    - [ ] A colour change is still there after that power cut.
    - [ ] A write on the system partition is refused.
    - [ ] `prepare-boot.ps1` is the only step between Imager and that boot.
- [x] **5.2 USB auto-mount** · 2–3 days · after 5.1
  - udisks2, forced read-only, with FAT32, exFAT and HFS+. The core already
    lists `/media`, `/run/media`, and mounts from `udisksctl dump`. This
    piece is the read-only mount, and the first run of that listing on a Pi.
  - *Done when:* inserting a rekordbox or Serato stick lists it, and the
    stick is unchanged afterwards.
  - In the recipe (`hardware/usb-mount/`):
    - [x] udisks2 is forced read-only. `rw` is not an allowed option.
      FAT32 (`vfat`), exFAT and HFS+ get `umask=022`, so the player user
      can read a mount made as root. `flush` and HFS+ `force` are left out
      because they write.
    - [x] A udev rule starts that mount for a USB filesystem of those three
      types only. The mount is shared, so it is not locked inside
      `/run/media/root`. The SD card is not USB, so it is left alone.
    - [x] `djusb-mount` calls `udisksctl mount`. If the kernel still reports
      the stick writable, it remounts read-only and unmounts if that does
      not take. The volume list is unchanged. It already reads
      `udisksctl dump`.
    - [x] `prepare-boot.ps1` copies the files, and `djusb-firstboot.sh`
      installs them (`udisks2`, `dosfstools`, `exfatprogs`, `hfsprogs`)
      before the system partition is locked. `hardware/usb-mount/policy.rs`
      checks that policy (6 tests).
  - Still the bench:
    - [x] Inserting a rekordbox or Serato stick lists it.
    - [x] The stick is unchanged afterwards.
    - [x] That listing has been run on the Pi.
- [x] **5.3 Bluetooth** · 4–6 days · after 4.2
  - bluer: scan, pair, connect, reconnect automatically, and set the speaker
    as the default output. Pairing is a list on the settings screen: the
    platter moves the highlight and the key connects.
  - *Done when:* a speaker can be paired from the platter and the key, and
    it reconnects the next time the box boots.
  - In the player:
    - [x] The notice is a list. The top row returns to settings. The platter
      moves the highlight and the key connects. With no adapter the row says
      "No Bluetooth adapter".
    - [x] On Linux, BlueZ scans while that screen is open. The key pairs,
      trusts, and connects. `wpctl` or `pactl` makes the speaker the default
      output, and playback reopens onto it.
    - [x] The chosen speaker is `bluetoothSpeaker` in `settings.json`. Boot
      connects it again, and a dropped link is tried again after a few seconds.
  - Still the bench:
    - [x] A speaker is paired from the platter and the key on the Pi.
    - [x] It reconnects the next time the box boots.
  - The image has to let the player talk to BlueZ, and `wpctl` or `pactl`
    has to be on the path. That belongs with the image, not a further change
    to the list.
- [x] **5.4 Licence notices** · 1–2 days · after Phase 4
  - A `cargo-deny` report and a generated notices screen.
  - The licences screen already names the main libraries and the projectM
    offer, and ends with "The full list comes with the appliance image."
    This piece replaces that line.
  - *Done when:* the screen lists the licences `cargo-deny` reports, and
    the placeholder line is gone.
- [x] **5.5 Updates from a USB stick** · 3–5 days · after 5.1
  - Signed update files on a USB stick, installed to a second system
    partition so a failed update rolls back (for example with RAUC).
  - *Done when:* a stick with a signed update installs it, and a bad update
    boots the previous system.
  - `djusb-update` checks a `DJUSB-UPDATE` directory, copies it onto the
    other system slot, and rolls back on the next boot if that slot does
    not confirm. The image (5.1) calls `boot` before the player and
    `confirm` once the player is up. This piece does not change that image.

## Phase 6: desktop signing and automatic updates

Saved for last on purpose. It only depends on Track D, which is done, so it
can start whenever the install warnings start costing users. The release
workflow still says the installers are unsigned. The app does not check for
updates.

- [ ] **6.1 Code signing** · 1–3 days · after D.2
  - macOS: create a Developer ID Application certificate in the existing
    Apple Developer account, then sign and notarize. macOS only lets signed
    apps update themselves.
  - Windows: a code-signing certificate or Azure Trusted Signing (about $10
    a month; check the eligibility rules for individuals). Getting approved
    can take days to weeks, so apply a little before starting this piece.
  - *Done when:* signed installers install without security warnings.

- [ ] **6.2 Signing in the release workflow** · 0.5–1 day · after 6.1
  - Add the certificates to GitHub Actions secrets and sign in the D.2
    workflow.
  - *Done when:* pushing a tag produces signed, notarized installers.

- [ ] **6.3 Automatic updates** · 2–3 days · after 6.2
  - electron-updater in the main process checks GitHub Releases at startup
    and every few hours, downloads in the background, and asks before
    restarting. Add a setting to turn update checks off.
  - Keep the renderer's Content-Security-Policy as is. The updater runs in
    the main process, so the UI itself stays offline.
  - *Done when:* an installed older version updates itself to a newer
    release on Windows and macOS.

## Estimates

| Part | Focused days |
| --- | --- |
| Phase 0: groundwork | 6–10 |
| Track D: desktop releases | 2–4 |
| Phase 1: Rust core | 18–30 |
| Phase 2: desktop on the Rust core | 8–13 |
| Phase 3: device foundations | 13–21 |
| Phase 4: device UI | 20–33 |
| Phase 5: appliance | 14–23 |
| Phase 6: desktop signing and automatic updates | 4–7, plus waiting for Windows signing approval |
| **Total** | **85–141** |
| **Still to do** (Phase 5 and Phase 6) | **18–30**, plus waiting for Windows signing approval |

Phases 0 through 4 and Track D are finished, so the original total is the
record of the whole plan. The row above is the work that is left.

**Milestones:**

| Milestone | Pieces | Where it stands |
| --- | --- | --- |
| Desktop app released (unsigned, manual updates) | 0.1 and Track D | Done. Users download a new installer to update. |
| Wall player plays music from a USB | Phase 0, Phase 1, Phase 3 | The app does this on a development machine. Playback on a flashed Pi is Phase 5. |
| Wall player feature-complete | plus Phase 4 | The browse-and-play UI is done. The pairing list is in the player. A speaker on the Pi is still the 5.3 check. |
| Wall player ready as an appliance | plus Phase 5 | 5.1 is in progress. A Lite card boots the player with a read-only system partition. The recipe has not been the sole way that card was made. The read-only USB mount is in that recipe and has not been tried with a stick. |
  | Desktop running on the shared core | plus Phase 2 | Done. |
| Desktop signed, with automatic updates | plus Phase 6 | Not started. |

**In calendar time, for what is left:**

- **Full-time** (about 5 focused days a week): roughly 4–6 weeks, plus
  however long Windows signing approval takes.
- **Part-time** (about 2 focused days a week): roughly 2–4 months, on the
  same terms.

The original ranges for the whole plan were 4–6 months full-time and 10–16
months part-time. Those were wide because of learning Rust, the playback
engine, and how the Pi performs. The first two are behind us. A Pi 4 now
boots the player. What is still open is making that boot come from the
recipe alone.
