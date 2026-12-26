# Release to players

From the finished folder to the shop, and what comes back from the players. `examples/coins` has the achievements and the saves of this page.

| What | How |
| --- | --- |
| A finished game | `tools/bit pack coins`, on Windows `tools\bloodbit.ps1 bit pack coins`, for browsers `tools/bit web coins` |
| Achievements, statistics, best scores | `app.awards("awards")`, `app.award("first")`, `app.count("coins")`, `app.score("round", 43232, true)` |
| Things for money, on phones | `app.offers("offers")`, `app.buy("golden_hat")`, `app.owns("golden_hat")` |
| Saves on each computer of a player | nothing to do: `app.save` and `app.save_game` go to the cloud of the shop |
| Reports after a crash | `bloodbit.Window { version: "1.0", reports: "https://..." }` |
| Signed programs | `SIGN=...` for `pack` |
| Name, ID, icon and version of an app | `bloodbit.Window { title: "Coins", id: "com.example.coins", version: "1.0" }`, `assets/icon.png` |
| Upload, small updates | `tools/bit ship coins itch USER/PAGE`, `tools/bit ship coins steam APP linux=DEPOT`, `tools/bit ship coins testflight`, `tools/bit ship coins play` |

## Achievements

`assets/awards.toml` has them. The names in `[ ]` must be the same as the "API Name" in the shop.

```toml
[all_coins]
title = "All mine"
about = "Find every coin of a round"

[hundred]
title = "Collector"
about = "Find 100 coins"
count = "coins"
goal = 100.0
```

- `app.awards("awards")` in `start` reads the file. `app.award("all_coins")` gives one; only the first time counts, so a game can say it in each turn. A wrong name is a fault that says the right one.
- `app.count("coins")` adds to a statistic, and gives the achievements that wait for it. `app.score(board, points, true)` keeps the best result of a leaderboard; `true` means that less is better.
- `app.standings()` is the list for a menu: title, words, done or not, and how much of it. An achievement with `hidden = true` has no words until it is done.
- The game keeps all this in its saves, also without a shop. A shop that comes later gets all that was done before. A new achievement shows at the top of the picture; with Steam, Steam shows it.
- The words of other languages stand in the file of the languages: `[de.award]` with `all_coins = "..."` and `all_coins_about = "..."`.

## Steam

The repository has no file of Steam. Get the [Steamworks SDK](https://partner.steamgames.com/doc/sdk) with your partner account, version 1.58 or newer, and unpack it.

1. `STEAMWORKS=~/sdk tools/bit pack coins` puts the library of Steam beside the program. The game finds it there; without it the game runs as always, so one build is good for all shops.
2. In the settings of your game on Steam: make the achievements, the statistics (type FLOAT or INT), and turn on Steam Cloud with some megabytes and at least 20 files.
3. To try it before the game is on Steam, put a `steam_appid.txt` with the number of your game beside the program, and start Steam. `ship` refuses a folder with this file.

`BLOODBIT_SHOP=folder` puts a folder in the place of a shop: `deeds.txt` has what the game told, and `cloud/` is the cloud. Two games with two files in `BLOODBIT_SAVES` and one such folder are two computers of one player.

**The cloud:** each write of the saves counts. When the game starts and the cloud has a higher number, its saves are taken, and those of the computer stay beside them as `.before`. The game gives its saves to the cloud each 10 seconds
at most, and at its end. When somebody played on two computers without a network, the one with more writes wins.

**A phone** falls asleep and may never wake, so the saves also go up when the player leaves the game. A game that slept while somebody played on another device does not write over the newer saves; its next start takes them.

## Game Center and iCloud

On an iPhone the same calls reach the shop of Apple, and the game stays as it is. `app.shop()` is then `Apple`.

1. On [the page of Apple](https://developer.apple.com/account/resources) switch on Game Center and iCloud (key-value storage) for the ID of the game, and make its profile again. `tools/bit pack NAME ios` reads there what the app may use. Without these rights the game keeps all itself and asks the player nothing.
2. In App Store Connect make the achievements and the leaderboards, with the names of `awards.toml` and of `app.score` as their IDs. A leaderboard says there whether less is better.

- The game shows a new achievement itself, also when the player has no Game Center. What Game Center could not take waits, and all achievements go there again at the next start.
- Game Center has no statistics: `app.count` stays in the game and gives its achievements.
- iCloud takes one megabyte for a game. Larger saves stay on the phone, and the log says so.
- On a new phone the first start waits up to 2 seconds for the saves of the old one.
- `BLOODBIT_SHOP=folder` is the stand-in for tests here too.

**Tried:** the simulator with these rights and without an account. **Not tried:** a player who is signed in, and two devices.

## Play Games

On Android the same calls reach Google, and the game stays as it is. `app.shop()` is then `Google`.

1. In the Play Console, Play Games Services, Setup and management: connect the game, with the package name and the certificate of Google Play (and that of `.tools/android/debug.jks` for tests), and add yourself under Testers.
2. Make the achievements and the leaderboards there. A leaderboard says there whether less is better. In "Edit properties" switch on Saved Games; it can take a day until it works.
3. On the page of the achievements, "Get resources" gives a file for Android. Put it beside the game as `examples/coins/games-ids.xml`, or as `assets/games-ids.xml` in a repository of its own. Its names must be `achievement_` or `leaderboard_` and the name in the game: `achievement_all_coins`. The log says which one is missing.

- Only a game with this file has the library of Google in it.
- A player whom Google does not know plays on. What they did goes there when they sign in, and all achievements go there again at the next start.
- Google shows a new achievement too, below that of the game.
- `app.count` stays in the game and gives its achievements.
- On a new phone the first start waits up to 2 seconds for the saves of the old one. Google takes three megabytes for each save.

**Tried:** the emulator without Play Games: the game starts and goes on. **Not tried:** a true player and two phones; there was no account.

## Things for money

The App Store and Google Play sell for a game. `examples/bazaar` sells a golden hat. `assets/offers.toml` names what there is, with the product IDs of App Store Connect and the Play Console in `[ ]`:

```toml
[golden_hat]
title = "Golden hat"
about = "The hero wears it for ever"

[gems]
title = "100 gems"
again = true
```

- `app.offers("offers")` in `start` reads the file. `app.wares()` is the list for a menu: title, words, price, owned, and whether the shop still thinks. `app.price("gems")` is in the money of the player, and empty as long as the shop does not sell it, so show the button only with a price.
- `app.buy("golden_hat")` opens the question of the shop. The game goes on, and the answer comes in a later turn: `app.owns("golden_hat")` is true from then on, also after a new start.
- With `again` it can be bought many times. `app.collect("gems")` says how many came since the last call: `gems += 100 * app.collect("gems")`, and keep `gems` with `app.save` in the same turn.
- **A crash loses no sale.** The shop hears that a sale has arrived only when it is in the saves on the disk; until then it tells it again, and the game counts it once.
- Who changes their mind sees nothing. When the shop refuses, its reason shows at the top of the picture. A child may have to wait for the yes of a parent: `waits` in `app.wares()`.
- The pause menu has "Restore purchases" when something stays with the player, because Apple asks for it. A game with a menu of its own calls `app.restore_bought()`. Things with `again` do not come back.
- Other languages: `[de.offer]` with `golden_hat = "..."` and `golden_hat_about = "..."`, and `[de.pause]` with `restore`.

**On the iPhone:** make each thing in App Store Connect under In-App Purchases, "Consumable" for `again` and "Non-Consumable" for all others. The ID of the game needs no further right. Apple wants a signed contract for paid apps before it tells any price.

**On Android:** make each thing in the Play Console under Monetise with Play, Products, One-time products, and activate it. Google needs a payments profile and a first bundle in a test track with the library in it. The packer puts the library into a game with an `offers.toml`, so keep this name. Under Setup, License testing, name the accounts that pay nothing. Google gives the money back after three days when the game never took the sale, and what a player has comes back at each start by itself.

**For tests** `BLOODBIT_SHOP=folder` sells what stands in `folder/offers.txt`, one in a line: `golden_hat 2,99 €`. `bought.txt` and `settled.txt` have the sales, and those that the game took.

**Not here:** subscriptions, money back (the game keeps the thing), and a server that checks the sale. **Tried:** the whole way with the folder, and in the simulator the App Store answers that it does not sell the hat, and on an emulator without Google Play the hat has no price. **Not tried:** the sandbox of Apple, the test accounts of Google and a true purchase; there was no account.

## Reports after a crash

With `reports` in `Window`, a normal run writes a tape beside the saves: what computer it is, the saves at the start, and what the player does in each turn. A good end removes it. When it is still there at the next start, the game asks
the player, and says what is in the report, also that it has all that was typed. The game stands still for so long. Nothing goes out without a click on "Send"; "Never ask again" also ends the tapes.

- It goes as a `POST` with plain text to the address. Any answer from 200 to 299 says that it arrived. A phone sends it by itself. On Windows, macOS and Linux the program `curl` does, which most of them have; without it the player gets the path of the file.
- A phone may end a game that sleeps. That is no crash, and nobody asks.
- An Android app has the right to use the network only with `reports`. Phones refuse `http://`, so the address of a game for players begins with `https://`.
- **Play it again:** `tools/bit coins "load /path/of/the.report"`. The game starts with the seed and the saves of the player and comes to the same turn, when the code is the same version. A crash then happens before your eyes.
- `app.reports.words` changes the words in `start`, and `[de.reports]` in the file of the languages: `title`, `about`, `send`, `not_now`, `never`, `thanks`, `failed`.
- `BLOODBIT_REPORTS=address` takes another address, for a test on your own computer. From the Android emulator it is `http://10.0.2.2:PORT/`: `adb shell am start -n org.bloodbit.coins/org.bloodbit.Game --es BLOODBIT_REPORTS http://10.0.2.2:8734/`, and `adb shell run-as org.bloodbit.coins kill -SEGV PID` is a crash.
- The tape has up to 32 MB, some hours; after that a session goes on without one. A saved game that the player loaded by its name is not in the report.
- A report holds what a person did and typed. Say in your privacy notes what you keep and for how long.

## Signed programs

| System | How | Without it |
| --- | --- | --- |
| macOS | `SIGN="Developer ID Application: ..." NOTARY=profile tools/bit pack coins`; make the profile once with `xcrun notarytool store-credentials` | signed for this computer only: others must allow the first start by hand |
| Windows | `$env:SIGN = "thumbprint"` before `tools\bloodbit.ps1 bit pack coins`; needs `signtool` of the Windows SDK | SmartScreen warns the player |
| Linux | nothing | |

A game that comes through Steam needs no signature on Windows.

## Upload and small updates

`tools/bit ship` shows what would go out; the same words with `now` at the end send it. It takes each folder that is there: `dist/coins-linux`, `-windows`, `-macos`, `-web`. The version comes from `Window`.

- **itch.io:** get [butler](https://itch.io/docs/butler/), and `butler login` once. `tools/bit ship coins itch USER/PAGE now`. Players see it at once.
- **Steam:** get [steamcmd](https://developer.valvesoftware.com/wiki/SteamCMD). `STEAM_USER=account tools/bit ship coins steam 480 linux=481 windows=482 now`. It asks for the password itself. The new build is not live until you say so on the page of the game.
- **Google Play:** see [below](#google-play). It takes only `dist/coins-android/coins.aab`.
- **TestFlight:** see [below](#testflight). It takes only `dist/coins-ios/coins.ipa`.

itch.io and Steam get only the parts of files that changed, and players also load only these. So the engine has no updater of its own.

## Name, ID, icon and version

An app needs more than a title, and all of it stands in one place:

```blood
fn window() -> bloodbit.Window { bloodbit.Window { title: "Coins", id: "com.example.coins", version: "1.0" } }
```

- `id` begins with a domain of yours, turned round. It can never change after the first upload. Only letters, digits, `-` and `_`; Apple takes no `_`, Google no `-`. Without it the app is `org.bloodbit.NAME`, and no store should get that.
- The icon is `assets/icon.png`, or the file that `icon` names: a square picture, best 1024 pixels, without round corners: each system cuts them itself. `pack` makes all sizes from it. Android shows it whole in the middle of its own shape, on the colour of the upper edge. Apple takes no clear pixels, so they become white.
- `version` is for players: `1.2.3`. The stores also want a number of the build that is higher each time. `pack` takes the minutes since 1970, and `BUILD=17` says another one.

`tools/bit pack` leaves what the app says of itself in `dist/coins-android/app.txt`.

## Pictures for the stores

`tools/bit coins turns 60 hold Right 1 store` plays to a moment and makes all pictures of it in `dist/coins-store`: `apple/` for the iPhone and the iPad, `google/` for phones, tablets, phones that fold, and the icon. They have the sizes that both stores ask for, the notch, the buttons for the thumbs, and no clear pixel.

- `store as jump` gives the pictures a name; without one it is the turn. Google wants at least 2 moments, 3 of phones that fold and 4 of tablets, and Apple 1: `tools/bit coins turns 60 store as start hold Right 2 store as run`.
- `store tall` and `store wide` choose how the phone is held. Without a word it is as the window is.
- `language de` before it makes them for another language.
- `google/banner` is the wide picture at the head of the page (1024 x 500). It shows the game with its menus; most games want a painted one there.
- The pictures of the iPhone Duo have no notch, because Apple names no numbers for it. Apple asks for them from April 2027 on.

## Privacy and age

Both stores ask what an app knows of its player, and both want the address of a page with a privacy policy, also when the answer is "nothing". What the engine does:

| Part | What leaves the phone | Say to Google (Data safety) | Say to Apple (App Privacy) |
| --- | --- | --- | --- |
| Saves, settings, `app.count`, `app.remind`, `app.rumble` | Nothing. A backup of the system can hold the saves. | Nothing | Nothing |
| `reports` in `Window` | After a crash, and only when the player says "Send": version, system, graphics card, size of the window, saves, all keys and touches of that session, also what was typed. No name and no number of the phone. Your server sees the IP address. | Collected, optional: "Crash logs" and "Other actions"; "Other user-generated content" when players type | "Crash Data" and "Gameplay Content", not linked to the player, no tracking |
| Achievements, scores and saves at Play Games, Game Center and iCloud | They go to Google or Apple for the account of the player. You see the lists of the best. | Google has [its own answers](https://developer.android.com/games/pgs/data-collection) for its library | What Apple alone collects is not yours to name |
| Things for money | Google or Apple sells. The game keeps what the player has on the phone. | See the [answers of Google](https://support.google.com/googleplay/android-developer/answer/10787469) for its library | Nothing, as long as you send no sale to a server |
| `app.share`, `app.open_page`, `app.ask_review` | What the player sends or opens | Nothing: the player does it | Nothing |

- There are no advertisements, no statistics for you and no number that follows a player. A library or a server that **you** add changes the answers.
- **Encrypted on the way:** yes, because phones refuse `http://`. **Can a player ask you to delete it?** That is a promise of yours: name an address in the policy.
- `pack` writes the paper for Apple into the app (`PrivacyInfo.xcprivacy`): it collects nothing, or with `reports` the two kinds above.
- **The rights on Android:** vibration, notifications (asked only at the first `app.remind`) and the start of the phone, for reminders; the network only with `reports`. The libraries of Google for money and Play Games bring their own.

**The age** comes from a list of questions, and nearly all are about your game: violence, fear, words, drugs, gambling. For the engine the answers are:

- No browser in the app: `app.open_page` opens the one of the phone. No chat, no content of other players, no advertisements, no place of the player.
- "Purchases in the app": yes with `assets/offers.toml`. A thing for money with a content by chance is a loot box, and both stores ask for it.
- Google asks who the game is for. With children among them its rules for families apply: do not use `reports` there without a lawyer, because a report has what was typed.

This is what the code does, not advice of a lawyer. The forms change; read them when you fill them in.

## Google Play

You need an account of the [Play Console](https://play.google.com/console), once 25 dollars, and the tools of [Android](platforms.md#phones).

1. Make a key, and keep it with its password in two safe places: `keytool -genkeypair -keystore upload.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000`
2. `SIGN=upload.jks SIGN_PASSWORD=... tools/bit pack coins android` makes `dist/coins-android/coins.aab`. `SIGN_KEY` names a key that is not `upload`, and `SIGN_KEY_PASSWORD` a password of its own. `SIGN=-` tries the bundle with the key for tests.
3. In the Play Console: a new app, and the first bundle **by hand** in Testing, Internal testing. Google learns the ID of the app from it.
4. For all later ones: a service account in the Google Cloud Console with a key as JSON, and "Google Play Android Developer API" switched on there. In the Play Console, Users and permissions: invite its address, with the right to release to test tracks.
5. `tools/bit ship coins play` shows the ID, the version and what Google would refuse. `PLAY_KEY=key.json tools/bit ship coins play now` sends it to the internal test; `alpha`, `beta` and `production` name another track. As long as the app was never public, Google wants the word `draft` too, and you press the button in the console.

- **A personal account made after 13 November 2023** may publish only after a closed test with [12 testers for 14 days](https://support.google.com/googleplay/android-developer/answer/14151465). Begin it early. An account of a company needs none.
- The app targets Android 16 (API 36), which [Google asks for](https://developer.android.com/google/play/requirements/target-sdk) since 31 August 2026, and runs from Android 9 on.

## TestFlight

For the iPhone and the App Store. You need Xcode 26 or newer, which Apple asks for since 28 April 2026, and an account of the Apple Developer Program.

1. On [the page of Apple](https://developer.apple.com/account/resources): a certificate "Apple Distribution", the ID of the game, and a profile of the kind "App Store Connect". In [App Store Connect](https://appstoreconnect.apple.com): a new app with this ID.
2. There, in Users and Access, Integrations: a key with the role "App Manager". Put its file `AuthKey_....p8` into `~/.appstoreconnect/private_keys`.
3. `PROFILE=~/store.mobileprovision SIGN="Apple Distribution: ..." tools/bit pack coins ios`
4. `tools/bit ship coins testflight` shows the ID, the version and what Apple would refuse.
5. `APPLE_KEY=... APPLE_ISSUER=... tools/bit ship coins testflight now` sends it. After some minutes it stands in TestFlight.

What the app says of its player stands in [Privacy and age](#privacy-and-age). A game that sends more of its own must add it to `tools/mobile/PrivacyInfo.xcprivacy`. Apple takes no app without an [icon](#name-id-icon-and-version), so `now` stops without one.

## Not tried

This was built from the documents of the shops, with a stand-in for the library of Steam and for `butler`. Nobody has yet tried it with a real game on Steam, with a real upload, with TestFlight, with Google Play (its answers came from a server on this computer), with a purchase, or with a real certificate of Apple or Microsoft. Epic, GOG and consoles are not in it.
