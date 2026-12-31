class_name PlayerCommand
extends RefCounted
## One physics tick of player intent. The motor only ever reads this, so a
## command can come from the keyboard, the network or a test.

## x: right, y: forward. Length is at most 1.
var move := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
## True only on the tick the key went down.
var jump_pressed := false
## Held. Only has an effect while moving forward.
var sprint := false
## Wants to slide as soon as there is ground.
var slide_pressed := false
