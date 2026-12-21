---
toc: 4 - Writing the Story
tutorial: true
summary: How to send dragon projections.
---
# Texts

The pro plugin allows you to simulate dragon talk with other players.

It is generally considered fine to start a projection scene with someone without permission - as long as you recognize that they may not see or respond to projections in a timely fashion. Please don't take the length of time between texts to be IC; sometimes OOC factors delay someone's ability to respond.

[[toc]]

##Sending projections  without a Scene

On the game, you can bespeak characters online by sending a text without specifying a scene number. These projections are not added to any scene and will not be logged or saved unless you do so manually.

Do `pro <name>=<message>` to send a text without adding it to a scene.

> **Note:** Projections without an attached scene only works when all characters are logged in to the game via telnet; it will not work via the portal. Dragon talk via the portal requires a scene.

##Sending Projectionss in a Scene

###Starting a Scene

On game, you can start a new text scene in one easy step.

`pro/newscene <name> [<name}]=<message>`

This will start a new scene, set the location and scene type, emit the pro to all characters currently online, and add the pro to the scene.

On the portal, you will need to [start a scene](/help/scenes_tutorial#starting-a-scene) and set the location and type manually.

###Replying to Projections

####On Game
If someone sends a pro to you, you can quickly reply to the using `pro/reply=<message>`. This will send your projection to everyone in the recipient list and add it to the scene. To see who last projected  you, type `pro/reply`

On the game, the 'pro' command will remember the last character and scene you texted. If you continue to text the same person, you can simply do `pro <message>`.

If you're projecting to several different recipients or to several different scenes at once, you'll need to specify who you are projecting to and what scene it should be added to by doing `txt <name> [<name}]/<scene>=<message>`.

If you pro someone who was not previously in that scene, they will automatically be added to the scene.

####On the Portal
Projections  sent from the portal add the projection to the scene and emit to anyone who is online on the game.

Send texts by using the 'Pro' button next to the 'Add OOC' and 'Add Pose' buttons on the portal. By default, this button projects to everyone in the scene.

To send to a different recipient list, do `<name> [name]=<message>` and use the 'Pro' button.


###Ignoring or Blocking Texts

If you do not wish to receive txts (in general, or from a specific person), the `page/ignore <name>=<on/off>` and `page/dnd <on/off>` commands will block txts as well.
