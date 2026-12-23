class_name Gen3BattleCommands
extends RefCounted # `gBattleScriptingCommandsTable`: every battle script command by its byte, with the sizes of its operands after the colon.

const COMMANDS: Array[String] = [
	"attackcanceler", "accuracycheck:42", "attackstring", "ppreduce", "critcalc", "damagecalc", "typecalc", "adjustnormaldamage", "adjustnormaldamage2", "attackanimation",
	"idle", "healthbarupdate:1", "datahpupdate:1", "critmessage", "effectivenesssound", "resultmessage", "printstring:2", "printselectionstring:2", "waitmessage:2",
	"printfromtable:4", "printselectionstringfromtable:4", "seteffectwithchance", "seteffectprimary", "seteffectsecondary", "clearstatusfromeffect:1", "tryfaintmon:114",
	"dofaintanimation:1", "cleareffectsonfaint:1", "jumpifstatus:144", "jumpifstatus2:144", "jumpifability:114", "jumpifsideaffecting:124", "jumpifstat:11114",
	"jumpifstatus3condition:1414", "jumpiftype:114", "getexp:1", "checkteamslost:4", "movevaluescleanup", "setmultihit:1", "decrementmultihit:4", "goto:4",
	"jumpifbyte:1414", "jumpifhalfword:1424", "jumpifword:1444", "jumpifarrayequal:4414", "jumpifarraynotequal:4414", "setbyte:41", "addbyte:41", "subbyte:41",
	"copyarray:441", "copyarraywithindex:4441", "orbyte:41", "orhalfword:42", "orword:44", "bicbyte:41", "bichalfword:42", "bicword:44", "pause:2", "idle",
	"healthbar_update:1", "return", "end", "end2", "end3", "jumpifaffectedbyprotect:4", "call:4", "jumpiftype2:114", "jumpifabilitypresent:14", "endselectionscript",
	"playanimation:114", "playanimation_var:144", "setgraphicalstatchangevalues", "playstatchangeanimation:111", "moveend:11", "typecalc2", "returnatktoball",
	"getswitchedmondata:1", "switchindataupdate:1", "switchinanim:11", "jumpifcantswitch:14", "openpartyscreen:14", "switchhandleorder:11", "switchineffects:1",
	"trainerslidein:1", "playse:2", "fanfare:2", "playfaintcry:1", "endlinkbattle", "returntoball:1", "handlelearnnewmove:441", "yesnoboxlearnmove:4",
	"yesnoboxstoplearningmove:4", "hitanimation:1", "getmoneyreward", "idle:1", "swapattackerwithtarget", "incrementgamestat:1", "drawpartystatussummary:1", "hidepartystatussummary:1",
	"jumptocalledmove:1", "statusanimation:1", "status2animation:14", "chosenstatusanimation:114", "yesnobox", "cancelallactions", "adjustsetdamage", "removeitem:1",
	"atknameinbuff1", "drawlvlupbox", "resetsentmonsvalue", "setatktoplayer0", "makevisible:1", "recordlastability:1", "buffermovetolearn", "jumpifplayerran:4",
	"hpthresholds:1", "hpthresholds2:1", "useitemonopponent", "various:11", "setprotectlike", "tryexplosion", "setatkhptozero", "jumpifnexttargetvalid:4",
	"tryhealhalfhealth:41", "trymirrormove", "setrain", "setreflect", "setseeded", "manipulatedamage:1", "trysetrest:4", "jumpifnotfirstturn:4", "idle",
	"jumpifcantmakeasleep:4", "stockpile", "stockpiletobasedamage:4", "stockpiletohpheal:4", "negativedamage", "statbuffchange:14", "normalisebuffs", "setbide",
	"confuseifrepeatingattackends", "setmultihitcounter:1", "initmultihitstring", "forcerandomswitch:4", "tryconversiontypechange:4", "givepaydaymoney", "setlightscreen",
	"tryKO:4", "damagetohalftargethp", "setsandstorm", "weatherdamage", "tryinfatuating:4", "updatestatusicon:1", "setmist", "setfocusenergy", "transformdataexecution",
	"setsubstitute", "mimicattackcopy:4", "metronome", "dmgtolevel", "psywavedamageeffect", "counterdamagecalculator:4", "mirrorcoatdamagecalculator:4",
	"disablelastusedattack:4", "trysetencore:4", "painsplitdmgcalc:4", "settypetorandomresistance:4", "setalwayshitflag", "copymovepermanently:4",
	"trychoosesleeptalkmove:4", "setdestinybond", "trysetdestinybondtohappen", "remaininghptopower", "tryspiteppreduce:4", "healpartystatus", "cursetarget:4",
	"trysetspikes:4", "setforesight", "trysetperishsong:4", "rolloutdamagecalculation", "jumpifconfusedandstatmaxed:14", "furycuttercalc", "friendshiptodamagecalculation",
	"presentdamagecalculation", "setsafeguard", "magnitudedamagecalculation", "jumpifnopursuitswitchdmg:4", "setsunny", "maxattackhalvehp:4", "copyfoestats:4",
	"rapidspinfree", "setdefensecurlbit", "recoverbasedonsunlight:4", "hiddenpowercalc", "selectfirstvalidtarget", "trysetfutureattack:4", "trydobeatup:44",
	"setsemiinvulnerablebit", "clearsemiinvulnerablebit", "setminimize", "sethail", "trymemento:4", "setforcedtarget", "setcharge", "callenvironmentattack",
	"cureifburnedparalyzedorpoisoned:4", "settorment:4", "jumpifnodamage:4", "settaunt:4", "trysethelpinghand:4", "tryswapitems:4", "trycopyability:4", "trywish:14",
	"trysetroots:4", "doubledamagedealtifdamaged", "setyawn:4", "setdamagetohealthdifference:4", "scaledamagebyhealthratio", "tryswapabilities:4", "tryimprison:4",
	"trysetgrudge:4", "weightdamagecalculation", "assistattackselect:4", "trysetmagiccoat:4", "trysetsnatch:4", "trygetintimidatetarget:4", "switchoutabilities:1",
	"jumpifhasnohp:14", "getsecretpowereffect", "pickup", "docastformchangeanimation", "trycastformdatachange", "settypebasedhalvers:4", "setweatherballtype",
	"tryrecycleitem:4", "settypetoenvironment:4", "pursuitdoubles:4", "snatchsetbattlers", "removelightscreenreflect", "handleballthrow", "givecaughtmon",
	"trysetcaughtmondexflags:4", "displaydexinfo", "trygivecaughtmonnick:4", "subattackerhpbydmg", "removeattackerstatus1", "finishaction", "finishturn",
	"trainerslideout:1",
]
const ENGINE_COMMANDS: Dictionary = {&"firered": {0x5D: "getmoneyreward:4"}} # Where a build's command reads something else.


static func table(engine: StringName) -> Array: # Rows of [handler, operand sizes].
	var out: Array = []
	for index: int in COMMANDS.size():
		var words: PackedStringArray = String((ENGINE_COMMANDS.get(engine, {}) as Dictionary).get(index, COMMANDS[index])).split(":")
		var sizes := PackedByteArray()
		if words.size() > 1:
			for digit: String in words[1]:
				sizes.append(int(digit))
		out.append([StringName("_c_" + words[0]), sizes])
	return out
