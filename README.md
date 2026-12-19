# 3D Archery Duel

A Connect IQ watch app for scoring 3D archery courses on Garmin watches, alone or as a live duel between two watches.

Supported devices: fēnix 6S Pro (Solar) and Enduro 3.

## Features

- Score each target with 3-arrow, 2-zone scoring (kill and body)
- Open number of targets: finish the round whenever the course ends
- Peg color per target (red, blue, yellow, white)
- Live display: current target, total, average per target, last score
- Correct any earlier target
- Live duel between two watches over ANT, without a phone
- Records a Garmin activity (sport: archery) with one lap per target and custom FIT fields
- History on the watch: recent rounds, best scores per course, average trend, duel record
- Detects the course automatically by GPS (500 m radius)
- Crash safe: the round is saved after every target and resumes on restart
- Optional upload of every round to your own [3D Archery Duel server](https://github.com/bpredota/3d-archery-duel-server)
- English and German

## Scoring

| Arrow | Kill | Body |
|---|---|---|
| 1st | 20 | 16 |
| 2nd | 14 | 10 |
| 3rd | 8 | 4 |
| Miss | 0 | |

## Usage

| Button | Action |
|---|---|
| START | Mark the peg of the next target, then enter the hit |
| MENU (hold UP) | Correct, peg color, start or join a duel, name, history, finish, discard |
| UP / DOWN | Move through menus |

The color of the "Target N" title shows the GPS status: red (no position), yellow (poor), green (good).

### Duel

1. On the first watch, open the menu and choose **Start duel**. The watch shows a 4-digit code.
2. On the second watch, choose **Join duel** and enter that code.
3. Both watches show the opponent's score live. Each shooter scores on their own watch.
4. After both choose **Finish**, the watches compare the final scores and show the winner. If the other watch is out of range, START finishes without the final sync, and the result is marked as provisional.

A duel can only be started before the first target.

### Settings

In the Connect IQ app on the phone you can set your name (shown to the opponent in a duel) and your default peg color. The name can also be changed on the watch from the menu.

### Upload to a server

1. Enter the address of your [3D Archery Duel server](https://github.com/bpredota/3d-archery-duel-server) in the app settings, for example `https://archery.example.com`.
2. On the watch, open the menu before the first target and choose **Connect server**. The watch shows a six digit code.
3. Enter the code in the Android app under **Account → Connect browser or watch**.

From then on the watch sends every finished round through the phone to the server. Rounds that cannot be sent wait on the watch (up to five) and go out on the next start. If the same round later arrives through the Garmin Connect sync, the server only adds the GPS track to it.

Watches only connect to servers with HTTPS and a valid certificate. In the simulator you can switch this off under **Settings → Use Device HTTPS Requirements**.

## FIT fields

The activity contains these developer fields:

| # | Name | Message | Content |
|---|---|---|---|
| 0 | `target` | lap | target number |
| 1 | `points` | lap | points for this target |
| 2 | `hit` | lap | hit code: 1 1st kill, 2 1st body, 3 2nd kill, 4 2nd body, 5 3rd kill, 6 3rd body, 7 miss |
| 3 | `peg` | lap | peg color (1 red, 2 blue, 3 yellow, 4 white) |
| 4 | `sum` | lap | running total |
| 5 | `opp_sum` | lap | opponent's running total (duel only) |
| 6 | `total` | session | total points |
| 7 | `avg` | session | average per target |
| 8 | `kill_rate` | session | kill rate in % |
| 9 | `first_rate` | session | first-arrow rate in % |
| 10 | `misses` | session | number of misses |
| 11 | `targets` | session | number of targets |
| 12 | `result` | session | duel result as text, in the watch language (duel only) |
| 13 | `opp_total` | session | opponent's total (duel only) |
| 14 | `cumulative` | record | running total over time, for the chart |
| 15 | `outcome` | session | 1 win, 2 loss, 3 tie (duel only) |

Garmin Connect shows these fields only for apps installed from the Connect IQ Store. Sideloaded apps still write them into the FIT file.

## Build

Requirements:

- [Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/) with the `fenix6spro` and `enduro3` devices installed through the SDK Manager
- Java 17
- A developer key:

```sh
openssl genrsa -out developer_key.pem 4096
openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out developer_key -nocrypt
```

Keep the key safe. The Connect IQ Store only accepts updates signed with the same key.

Build one device:

```sh
monkeyc -d enduro3 -f monkey.jungle -o bin/enduro3.prg -y developer_key -l 3
```

Build the store package for all devices:

```sh
monkeyc -e -r -f monkey.jungle -o bin/ArcheryDuel.iq -y developer_key
```

## Install without the store

1. Connect the watch by USB. On macOS you need an MTP client such as [OpenMTP](https://openmtp.ganeshrvel.com/).
2. Copy the `.prg` for your device into `GARMIN/APPS`.
3. Disconnect the watch. The app appears in the activity list (START button).

The watch deletes the `.prg` from `GARMIN/APPS` after installing it. Use the same file name for every update so the app keeps its settings and data.

## Tests

```sh
monkeyc -d fenix6spro -f monkey.jungle -o bin/test.prg -y developer_key --unit-test
connectiq &
monkeydo bin/test.prg fenix6spro -t
```

## Support

Report bugs and ask questions in the [GitHub issues](https://github.com/bpredota/3d-archery-duel-connectiq/issues). This is a hobby project, so answers may take a few days.

## Privacy

The app sends no data to the developer. See [PRIVACY.md](PRIVACY.md) for what it stores on the watch, what it sends in a duel and what it sends to a server you set up.

## Translations

English is the default (`resources/strings/strings.xml`). German is in `resources-deu/strings/strings.xml`. To add a language, create `resources-<ISO 639-2 code>/strings/strings.xml` with the same string ids, and add the language to `manifest.xml`.
