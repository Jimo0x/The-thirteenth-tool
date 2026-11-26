class_name MotorInput
extends RefCounted

var left := false
var right := false
var up := false
var down := false
var jump_pressed := false
var jump_held := false
var roll_pressed := false
## A crouching or rolling body has no room to stand up.
var blocked_above := false
