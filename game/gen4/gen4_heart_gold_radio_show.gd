class_name Gen4HeartGoldRadioShow
extends RefCounted

## One programme of the radio, as [Gen4HeartGoldRadioShows] makes it up for [Gen4HeartGoldRadioTalk] to tell.

const END: int = -1

var title: String = ""
var host: String = ""
var song: StringName = &"" ## None leaves what is heard as it is.
var texts: PackedStringArray = []
var again: int = END ## The text everything goes back to after the last one.
var day: int = END ## Ends once the weekday is another, though it goes round.
var closing: String = "" ## Said over the station's jingle; a commercial follows then.
var stays: bool = false ## The last text is not scrolled away.
var told: Callable ## Called as the last text begins.
