class_name Session
extends RefCounted
## What carries over from one scene to the next.

## The hero the player picked on the title screen: "man" or "woman".
static var build: String = "man"
## The shift whose job sheet the player has already been shown, so that
## starting the same shift again does not show it a second time.
static var briefed: String = ""
