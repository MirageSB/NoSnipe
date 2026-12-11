
![Logo](https://i.imgur.com/sg3QFkE.png)


# NoSnipe

Anti Stream-sniper plugin for Rocket League.

## OBS version (2026)

BakkesMod no longer works online, so `nosnipe.lua` does the job from OBS instead. It covers, on
stream only, what the game's Stream Safe settings leave visible: the playlist and search screens
(covered whole, so viewers cannot tell when you queue), the queue bar, the server ID, the friends
list, loading screens, the ready list and everything after a match. The top strip is covered only
while the queue bar shows; to cover it all the time outside matches, so viewers cannot see a search
start, tick that option in the script's settings. The game is muted only when a match is found.
Your own name is left showing.

1. In Rocket League, turn on everything under **Settings > Stream Safe**.
2. In OBS, open **Tools > Scripts**, press **+** and choose `nosnipe.lua`.
3. In its settings, pick your game capture and the source that carries game sound.
4. Add the **NoSnipe Mask** source to your game scene, above the game capture.

Give the game its own audio source (Game Capture with "Capture Audio", or Application Audio
Capture), or the mute will silence your whole desktop on stream.

Capture card: pick the card (Video Capture Device) as both the game capture and the game audio.
Plug your mic into the streaming PC, so that muting the card never cuts your voice.

Limits: the game capture must fill a 16:9 canvas at the default interface scale. The screens were
measured with a controller connected. Not yet checked: a capture card, other languages.

The sections below describe the old BakkesMod plugin.



## Authors

- [@SoulDaMeep](https://github.com/SoulDaMeep) - Plugin Dev

- [@mirage](https://github.com/MirageSB) - System Setup

- [@BryceXD](https://www.twitch.tv/brycexd) - Commission 

## Features

- Randomizes names of the entire lobby
- Hides clubs
- Removes titles
- Covers Ranks and Reward Level on queue screen
- Instant leave match to avoid post match podium (*Can result in rank shown*)
- Removes queue and Join sounds


## Screenshots

**Rank Covers**
![](https://i.imgur.com/wnWrCJB.png)
**Anonymizer**

![](https://i.imgur.com/pvhhvzq.jpeg)

More Soon.

## FAQ

#### How can I make this plugin work best?

- Disable Chat entirely, and if possible use an alt account nobody knows about.
- Disable friend requests entirely. Here's a [tutorial](https://www.youtube.com/watch?v=N3I7NlqyS44).
- Change your name to Japanese characters. They appear as boxes in game, making it much harder to search on [Tracker](https://rocketleague.tracker.network/). Try [this website](https://generator.lorem-ipsum.info/_japanese) for random Japanese characters.

#### Can I show my rank occasionally?

I heavily discourage this. People who snipe generally have multiple accounts in different ranks. **Don't expose yourself.**
If you need to, check your rank off-screen using the toggle in the plugin settings.


## Support
***CHECK ABOVE FAQ FIRST. I WONT HELP YOU IF YOU HAVEN'T READ IT.***

For support, DM miragesteezyboi on Discord or Create an issue.


## Installation

- Download the latest release in [Releases](https://github.com/MirageSB/NoSnipe/releases)
(If your browser blocks and or deletes the file, disable your antivirus or use a different browser.)

- Close any instance of Rocket League

- Put the file you downloaded in: **C:\Users\YourUsername\AppData\Roaming\bakkesmod\bakkesmod\plugins**

- Open Rocket League

- Open Bakkesmod with F2

- Navigate to Plugins Tab then Plugin Manager
- ![](https://i.imgur.com/Spzuyle.png)

- Enable Anonymizer Overlay 
- ![](https://i.imgur.com/i6yIwhJ.png)

- Done!

Best of luck! O7

## License


 **This plugin is *FREE* and will always be free. If you paid for Nosnipe, Contact your bank.**

