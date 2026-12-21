---
toc: 4 - Writing the Story
summary: How to use the DTU.
aliases:
- dtu
- pro
- dragon talk
---
#DTU
Sending projections from one dragon to another.

> Learn how the system works in the [Pro Tutorial](/help/pro_tutorial).

## Projections from the Web-Portal
There is a "Pro" button on any active scene in the web-portal. Projecting into a scene will send a message in-game, if the character is connected. By default, projecting on the portal will send a pro to all participants of the scene.

`<name>=<message>` - Send a message to a specific person from the webportal. Adds recipients to scene if not already a participant. You may use character name or dragon name.

>  **Note:** Someone who's not logged in may not know they've been texted unless they notice their notifications!

## Commands
`pro/newscene <name> [<name> <name>]=<message>` - Starts a new scene + sends a message to those names + the scene.

`pro <name> [<name> <name>]=<message>` - Send a message to name(s) outside of a scene.
`pro <name> [<name> <name>]/<scene #>=<message>` - Send a text to name + add it to a scene. Adds recipients to scene if not already a participant.
`pro [=]<message>` - Send a message to your last target + last scene.
`pro all=<message>` - Send a message to all connected dragons.
`pro local=<message>` - Send a message to all connected dragons that share your affiliation.

`pro/reply` - See who last texted you.
`pro/reply <message>` - Reply to the last text (including all recipients + scene, if there is one)

>  **Note:** If you do not wish to receive txts (in general, or from a specific person), the `page/ignore <name>=<on/off>` and `page/dnd <on/off>` commands will block txts as well.
