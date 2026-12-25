class_name Gen3BattleAnimAssets
extends RefCounted # Battle animations by [Gen3Assets]' `battle_anim` section: the scripts, what they load and show, and the tables their callbacks read.

const SCRIPTS: Dictionary = { # `gBattleAnims_*`: where each game keeps its pointers, and how many of them stand for a script.
	&"move": [0x1C7180, 0x1C7110, 0x1C6964, 0x1C6940, 0x2C8D6C, 355], &"status": [0x1C7710, 0x1C76A0, 0x1C6EF4, 0x1C6ED0, 0x2C92FC, 9],
	&"general": [0x1C7734, 0x1C76C4, 0x1C6F18, 0x1C6EF4, 0x2C9320, 28], &"special": [0x1C7790, 0x1C7720, 0x1C6F88, 0x1C6F64, 0x2C937C, 7],
}
const HOENN_GENERAL: int = 23 # FireRed has five general animations more.
const SCRIPTS_END: Array[int] = [0x1D6C00, 0x1D6B90, 0x1D6640, 0x1D6620, 0x2D86D0]
const PICTURES: Array = [[0x37E17C, 0x37EA84], [0x37E10C, 0x37EA14], [0x3ACC78, 0x3AD580], [0x3ACC58, 0x3AD560], [0x524B44, 0x52544C]] # `gBattleAnimPicTable` and `gBattleAnimPaletteTable`.
const PICTURE_COUNT: int = 289
const BACKGROUNDS: Array[int] = [0x37F38C, 0x37F31C, 0x3ADE88, 0x3ADE68, 0x525D54] # `gBattleAnimBackgroundTable`.
const BACKGROUND_COUNT: int = 27
const BACKGROUND_RUNS: Array[String] = ["tiles", "palette", "map"]
const OPEN_BALL: Array[int] = [0xD030D0, 0xD030D0, 0xD022E8, 0xD022E8, 0xC02300] # `gOpenPokeballGfx`.
const CREATE_SPRITE: int = 2
const CREATE_TASK: int = 3
const END: int = 8
const RETURN: int = 0xF
const GOTO: int = 0x13
const CREATE_SOUND_TASK: int = 0x1F
const FORK: int = 0x11 # `choosetwoturnanim`, whose two branches leave nothing after it.
const LENGTHS: Array[int] = [2, 2, 0, 0, 1, 0, 0, 0, 0, 2, 1, 1, 2, 0, 4, 0, 3, 8, 5, 4, 1, 0, 0, 0, 1, 3, 1, 6, 5, 4, 2, 0, 0, 7, 1, 1, 4, 3, 6, 6, 1, 0, 1, 1, 1, 1, 1, 0] # Operand bytes by command.
const POINTERS: Dictionary = {0xE: [0], 0x11: [0, 4], 0x12: [1], 0x13: [0], 0x21: [3], 0x24: [0]} # Where in them a script is named.
const QUESTION_MARK: Array[int] = [0x3DA8A4, 0x3DA900, 0x3E7060, 0x3E6E9C, 0x596740] # `sAffineAnims_QuestionMark`, a table of its own.
const TABLE: Dictionary = { # C's own names.
	"gBallOpenFadeColors": [0x28, 0x40B4F0, 0x40B54C, 0x40C234, 0x40C070, 0x5E5310],
	"gBattleAnimBackgroundImageMuddyWater_Pal": [Gen3Assets.LZ, 0xE6A704, 0xE6A704, 0xE7BAB0, 0xE7BB30, 0xD8FB9C],
	"gBattleAnimBgImage_Attract": [Gen3Assets.LZ, 0xD2368C, 0xD2368C, 0xD234B4, 0xD234B4, 0xC232E0],
	"gBattleAnimBgImage_Sandstorm": [Gen3Assets.LZ, 0xE68054, 0xE68054, 0xE794D0, 0xE79550, 0xD8D58C],
	"gBattleAnimBgImage_ScaryFace": [Gen3Assets.LZ, 0xD24DA4, 0xD24DA4, 0xD24BCC, 0xD24BCC, 0xC249F8],
	"gBattleAnimBgImage_Surf": [Gen3Assets.LZ, 0xE6F620, 0xE6F620, 0xE809CC, 0xE80A4C, 0xD94AB8],
	"gBattleAnimBgPalette_Attract": [Gen3Assets.LZ, 0xD240FC, 0xD240FC, 0xD23F24, 0xD23F24, 0xC23D50],
	"gBattleAnimBgPalette_ScaryFace": [Gen3Assets.LZ, 0xD24D7C, 0xD24D7C, 0xD24BA4, 0xD24BA4, 0xC249D0],
	"gBattleAnimBgPalette_Surf": [Gen3Assets.LZ, 0xE70940, 0xE70940, 0xE81CEC, 0xE81D6C, 0xD95DD8],
	"gBattleAnimBgTilemap_Attract": [Gen3Assets.LZ, 0xD24124, 0xD24124, 0xD23F4C, 0xD23F4C, 0xC23D78],
	"gBattleAnimBgTilemap_Sandstorm": [Gen3Assets.LZ, 0xE67ED8, 0xE67ED8, 0xE79354, 0xE793D4, 0xD8D410],
	"gBattleAnimBgTilemap_ScaryFaceContest": [Gen3Assets.LZ, 0xE6E4C8, 0xE6E4C8, 0, 0, 0xD93960],
	"gBattleAnimBgTilemap_ScaryFaceOpponent": [Gen3Assets.LZ, 0xE6E2E4, 0xE6E2E4, 0xE7F690, 0xE7F710, 0xD9377C],
	"gBattleAnimBgTilemap_ScaryFacePlayer": [Gen3Assets.LZ, 0xE6E100, 0xE6E100, 0xE7F4AC, 0xE7F52C, 0xD93598],
	"gBattleAnimBgTilemap_SurfContest": [Gen3Assets.LZ, 0xE70F0C, 0xE70F0C, 0, 0, 0xD963A4],
	"gBattleAnimBgTilemap_SurfOpponent": [Gen3Assets.LZ, 0xE70968, 0xE70968, 0xE81D14, 0xE81D94, 0xD95E00],
	"gBattleAnimBgTilemap_SurfPlayer": [Gen3Assets.LZ, 0xE70C38, 0xE70C38, 0xE81FE4, 0xE82064, 0xD960D0],
	"gBattleAnimFogTilemap": [Gen3Assets.LZ, 0xE6DE48, 0xE6DE48, 0xE7F1F4, 0xE7F274, 0xD932E0],
	"gBattleAnimMaskImage_Curse": [Gen3Assets.LZ, 0xD20A14, 0xD20A14, 0xD2083C, 0xD2083C, 0xC20668],
	"gBattleAnimMaskImage_LightBeam": [Gen3Assets.LZ, 0xD2A9E0, 0xD2A9E0, 0xD2A808, 0xD2A808, 0xC2A634],
	"gBattleAnimMaskPalette_LightBeam": [Gen3Assets.LZ, 0xD2AA80, 0xD2AA80, 0xD2A8A8, 0xD2A8A8, 0xC2A6D4],
	"gBattleAnimMaskTilemap_Curse": [Gen3Assets.LZ, 0xD20A30, 0xD20A30, 0xD20858, 0xD20858, 0xC20684],
	"gBattleAnimMaskTilemap_LightBeam": [Gen3Assets.LZ, 0xD2AA98, 0xD2AA98, 0xD2A8C0, 0xD2A8C0, 0xC2A6EC],
	"gBattleAnimSpritePal_FlyingDirt": [Gen3Assets.LZ, 0xE68580, 0xE68580, 0xE799FC, 0xE79A7C, 0xD8DAB8],
	"gBattleAnimSpritePal_MusicNotes2": [Gen3Assets.LZ, 0xD229BC, 0xD229BC, 0xD227E4, 0xD227E4, 0xC22610],
	"gCureBubblesGfx": [Gen3Assets.LZ, 0xD2E014, 0xD2E014, 0xD2DE3C, 0xD2DE3C, 0xC2DC68],
	"gCureBubblesPal": [0x20, 0xD2E150, 0xD2E150, 0xD2DF78, 0xD2DF78, 0xC2DDA4],
	"gCureBubblesTilemap": [Gen3Assets.LZ, 0xD2E170, 0xD2E170, 0xD2DF98, 0xD2DF98, 0xC2DDC4],
	"gDoomDesireLightBeamCoordTable": [0x5, 0x402620, 0x40267C, 0x3FF2F4, 0x3FF130, 0x5CE4A4],
	"gDoomDesireLightBeamDelayTable": [0x5, 0x402624, 0x402680, 0x3FF2F8, 0x3FF134, 0x5CE4A8],
	"gFacadeBlendColors": [0x30, 0x402900, 0x40295C, 0x3FF5D4, 0x3FF410, 0x5CE784],
	"gFogPalette": [0x20, 0x397100, 0x396F48, 0x3C2D50, 0x3C2B8C, 0x54C270],
	"gInclineMonCoordTable": [0x8, 0x3D6DF8, 0x3D6E54, 0x3E35B8, 0x3E33F4, 0x592CD0],
	"gMagicalLeafBlendColors": [0xE, 0x3D69A0, 0x3D69FC, 0x3E3160, 0x3E2F9C, 0x592878],
	"gMetalShineGfx": [Gen3Assets.LZ, 0xD1D410, 0xD1D410, 0xD1D224, 0xD1D224, 0xC1D0AC],
	"gMetalShinePalette": [Gen3Assets.LZ, 0xD1D54C, 0xD1D54C, 0xD1D360, 0xD1D360, 0xC1D1E8],
	"gMetalShineTilemap": [Gen3Assets.LZ, 0xD1D574, 0xD1D574, 0xD1D388, 0xD1D388, 0xC1D210],
	"gMorningSunLightBeamCoordsTable": [0x4, 0x4025DC, 0x402638, 0x3FF2B0, 0x3FF0EC, 0x5CE460],
	"gParticlesColorBlendTable": [0x30, 0x3D7148, 0x3D71A4, 0x3E3908, 0x3E3744, 0x593020],
	"gSmokescreenImpactPalette": [Gen3Assets.LZ, 0xD024F0, 0xD024F0, 0xD0170C, 0xD0170C, 0xC01724],
	"gSmokescreenImpactTiles": [Gen3Assets.LZ, 0xD02410, 0xD02410, 0xD0162C, 0xD0162C, 0xC01644],
	"gSpeedDustPosTable": [0x8, 0x3D7A1C, 0x3D7A78, 0x3E41DC, 0x3E4018, 0x5938F4],
	"gStatAnim_Accuracy_Pal": [0x20, 0xD2DF54, 0xD2DF54, 0xD2DD7C, 0xD2DD7C, 0xC2DBA8],
	"gStatAnim_Attack_Pal": [0x20, 0xD2DF34, 0xD2DF34, 0xD2DD5C, 0xD2DD5C, 0xC2DB88],
	"gStatAnim_Decrease_Tilemap": [Gen3Assets.LZ, 0xD2DDF8, 0xD2DDF8, 0xD2DC20, 0xD2DC20, 0xC2DA4C],
	"gStatAnim_Defense_Pal": [0x20, 0xD2DF14, 0xD2DF14, 0xD2DD3C, 0xD2DD3C, 0xC2DB68],
	"gStatAnim_Evasion_Pal": [0x20, 0xD2DFB4, 0xD2DFB4, 0xD2DDDC, 0xD2DDDC, 0xC2DC08],
	"gStatAnim_Gfx": [Gen3Assets.LZ, 0xD2DACC, 0xD2DACC, 0xD2D8F4, 0xD2D8F4, 0xC2D720],
	"gStatAnim_Increase_Tilemap": [Gen3Assets.LZ, 0xD2DCDC, 0xD2DCDC, 0xD2DB04, 0xD2DB04, 0xC2D930],
	"gStatAnim_Multiple_Pal": [0x20, 0xD2DF94, 0xD2DF94, 0xD2DDBC, 0xD2DDBC, 0xC2DBE8],
	"gStatAnim_SpAttack_Pal": [0x20, 0xD2DFD4, 0xD2DFD4, 0xD2DDFC, 0xD2DDFC, 0xC2DC28],
	"gStatAnim_SpDefense_Pal": [0x20, 0xD2DFF4, 0xD2DFF4, 0xD2DE1C, 0xD2DE1C, 0xC2DC48],
	"gStatAnim_Speed_Pal": [0x20, 0xD2DF74, 0xD2DF74, 0xD2DD9C, 0xD2DD9C, 0xC2DBC8],
	"gTrickBagCoordinates": [0x21, 0x3D6828, 0x3D6884, 0x3E2FE8, 0x3E2E24, 0x592700],
	"gWeatherFogHorizontalTiles": [0x800, 0x397960, 0x3977A8, 0x3C35B0, 0x3C33EC, 0x54CAD0],
	"sBallParticleAnimNums": [0xC, 0x40B394, 0x40B3F0, 0x40C0D8, 0x40BF14, 0x5E51B4],
	"sCaptureStars": [0xC, 0, 0, 0x40BFAC, 0x40BDE8, 0x5E5088],
	"sElectricChargingParticleCoordOffsets": [0x20, 0x3D9984, 0x3D99E0, 0x3E6140, 0x3E5F7C, 0x595858],
	"sEruptionLaunchRockSpeeds": [0x1C, 0x3D96F8, 0x3D9754, 0x3E5EB4, 0x3E5CF0, 0x5955CC],
	"sFlyingSandSubsprites": [[0x10, 0x10, 8, 8, 8], 0x3DAD1C, 0x3DAD78, 0x3E74D8, 0x3E7314, 0x596BB8],
	"sFrozenIceCubeSubsprites": [[0x20, 0x20, 0x10, 0x10, 0x10], 0x3931D0, 0x393160, 0x3BF5B4, 0x3BF594, 0x53EF30],
	"sHailCoordData": [0x28, 0x3D9DE0, 0x3D9E3C, 0x3E659C, 0x3E63D8, 0x595CB4],
	"sHazeBlendAmounts": [0x14, 0x3D9D88, 0x3D9DE4, 0x3E6544, 0x3E6380, 0x595C5C],
	"sMistBlendAmounts": [0x14, 0x3D9DB4, 0x3D9E10, 0x3E6570, 0x3E63AC, 0x595C88],
	"sMusicNotePaletteTagsTable": [[0xA, 0xA, 6, 6, 6], 0x3D7A78, 0x3D7AD4, 0x3E4238, 0x3E4074, 0x593950],
	"sShakeDirsPattern0": [0x10, 0x3D97B0, 0x3D980C, 0x3E5F6C, 0x3E5DA8, 0x595684],
	"sShakeDirsPattern1": [0x10, 0x3D97C0, 0x3D981C, 0x3E5F7C, 0x3E5DB8, 0x595694],
}
const TEMPLATES: Dictionary = { # Sprites a callback creates, which no script names.
	"gAirWaveProjectileSpriteTemplate": [0x3D74D8, 0x3D7534, 0x3E3C98, 0x3E3AD4, 0x5933B0],
	"gBarrageBallSpriteTemplate": [0x4029C8, 0x402A24, 0x3FF69C, 0x3FF4D8, 0x5CE84C],
	"gBasicHitSplatSpriteTemplate": [0x3DB4C4, 0x3DB520, 0x3E7C78, 0x3E7AB4, 0x597358],
	"gDestinyBondWhiteShadowSpriteTemplate": [0x3DAF24, 0x3DAF80, 0x3E76D8, 0x3E7514, 0x596DB8],
	"gElectricBoltSegmentSpriteTemplate": [0x3D9954, 0x3D99B0, 0x3E6110, 0x3E5F4C, 0x595828],
	"gElectricChargingParticlesSpriteTemplate": [0x3D99D4, 0x3D9A30, 0x3E6190, 0x3E5FCC, 0x5958A8],
	"gEruptionLaunchRockSpriteTemplate": [0x3D96E0, 0x3D973C, 0x3E5E9C, 0x3E5CD8, 0x5955B4],
	"gFacadeSweatDropSpriteTemplate": [0x4028E8, 0x402944, 0x3FF5BC, 0x3FF3F8, 0x5CE76C],
	"gFlashingHitSplatSpriteTemplate": [0x3DB554, 0x3DB5B0, 0x3E7D08, 0x3E7B44, 0x5973E8],
	"gGlareEyeDotSpriteTemplate": [0x402968, 0x4029C4, 0x3FF63C, 0x3FF478, 0x5CE7EC],
	"gGreenStarSpriteTemplate": [0x402608, 0x402664, 0x3FF2DC, 0x3FF118, 0x5CE48C],
	"gGrudgeFlameSpriteTemplate": [0x3DAF9C, 0x3DAFF8, 0x3E7750, 0x3E758C, 0x596E30],
	"gHailParticleSpriteTemplate": [0x3D9E58, 0x3D9EB4, 0x3E6614, 0x3E6450, 0x595D2C],
	"gIceCrystalHitLargeSpriteTemplate": [0x3D9C94, 0x3D9CF0, 0x3E6450, 0x3E628C, 0x595B68],
	"gImprisonOrbSpriteTemplate": [0x3DA8F8, 0x3DA954, 0x3E70B4, 0x3E6EF0, 0x596794],
	"gLeafBladeSpriteTemplate": [0x3D68A0, 0x3D68FC, 0x3E3060, 0x3E2E9C, 0x592778],
	"gLightningSpriteTemplate": [0x3D97EC, 0x3D9848, 0x3E5FA8, 0x3E5DE4, 0x5956C0],
	"gMiniTwinklingStarSpriteTemplate": [0x40251C, 0x402578, 0x3FF1F0, 0x3FF02C, 0x5CE3A0],
	"gMoonSpriteTemplate": [0x3D6FE4, 0x3D7040, 0x3E37A4, 0x3E35E0, 0x592EBC],
	"gMoonlightSparkleSpriteTemplate": [0x3D7014, 0x3D7070, 0x3E37D4, 0x3E3610, 0x592EEC],
	"gRainDropSpriteTemplate": [0x3D914C, 0x3D91A8, 0x3E5908, 0x3E5744, 0x595020],
	"gRolloutMudSpriteTemplate": [0x3DAD94, 0x3DADF0, 0x3E7548, 0x3E7384, 0x596C28],
	"gRolloutRockSpriteTemplate": [0x3DADAC, 0x3DAE08, 0x3E7560, 0x3E739C, 0x596C40],
	"gShockWaveProgressingBoltSpriteTemplate": [0x3D9B5C, 0x3D9BB8, 0x3E6318, 0x3E6154, 0x595A30],
	"gSkillSwapOrbSpriteTemplate": [0x3DA9C8, 0x3DAA24, 0x3E7184, 0x3E6FC0, 0x596864],
	"gSmallWaterOrbSpriteTemplate": [0x3D9394, 0x3D93F0, 0x3E5B50, 0x3E598C, 0x595268],
	"gSolarBeamSmallOrbSpriteTemplate": [0x3D6338, 0x3D6394, 0x3E2AF8, 0x3E2934, 0x592210],
	"gSpeedDustSpriteTemplate": [0x3D7A04, 0x3D7A60, 0x3E41C4, 0x3E4000, 0x5938DC],
	"gThoughtBubbleSpriteTemplate": [0x3D723C, 0x3D7298, 0x3E39FC, 0x3E3838, 0x593114],
	"gThunderWaveSpriteTemplate": [0x3D996C, 0x3D99C8, 0x3E6128, 0x3E5F64, 0x595840],
	"gVoltTackleBoltSpriteTemplate": [0x3D9B2C, 0x3D9B88, 0x3E62E8, 0x3E6124, 0x595A00],
	"gWaterHitSplatSpriteTemplate": [0x3DB4F4, 0x3DB550, 0x3E7CA8, 0x3E7AE4, 0x597388],
	"gWaterPulseRingBubbleSpriteTemplate": [0x3D943C, 0x3D9498, 0x3E5BF8, 0x3E5A34, 0x595310],
	"gWishStarSpriteTemplate": [0x402504, 0x402560, 0x3FF1D8, 0x3FF014, 0x5CE388],
	"sFrozenIceCubeSpriteTemplate": [0x3931F8, 0x393188, 0x3BF5CC, 0x3BF5AC, 0x53EF48],
	"sSpriteTemplates_MoveEffectMons": [0x37F5C8, 0x37F558, 0x3AE0C4, 0x3AE0A4, 0x525F90],
	"sSmokescreenImpactSpriteTemplate": [0x1FAF24, 0x1FAEB4, 0x250A64, 0x250A40, 0x31C688],
}
const AFFINES: Dictionary = { # `RunAffineAnimFromTaskData`'s command lists.
	"DefenseCurlDeformMonAffineAnimCmds": [0x4024CC, 0x402528, 0x3FF1A0, 0x3FEFDC, 0x5CE350],
	"gDeepInhaleAffineAnimCmds": [0x40276C, 0x4027C8, 0x3FF440, 0x3FF27C, 0x5CE5F0],
	"gFacadeSquishAffineAnimCmds": [0x4028C8, 0x402924, 0x3FF59C, 0x3FF3D8, 0x5CE74C],
	"gGrowAndShrinkAffineAnimCmds": [0x3D7730, 0x3D778C, 0x3E3EF0, 0x3E3D2C, 0x593608],
	"gSlackOffSquishAffineAnimCmds": [0x402B44, 0x402BA0, 0x3FF818, 0x3FF654, 0x5CE9C8],
	"gSmellingSaltsSquishAffineAnimCmds": [0x4029F8, 0x402A54, 0x3FF6CC, 0x3FF508, 0x5CE87C],
	"gSpitUpDeformMonAffineAnimCmds": [0x40255C, 0x4025B8, 0x3FF230, 0x3FF06C, 0x5CE3E0],
	"gSplashEffectAffineAnimCmds": [0x3D7710, 0x3D776C, 0x3E3ED0, 0x3E3D0C, 0x5935E8],
	"gStockpileDeformMonAffineAnimCmds": [0x402534, 0x402590, 0x3FF208, 0x3FF044, 0x5CE3B8],
	"gStretchAttackerAffineAnimCmds": [0x3D79D8, 0x3D7A34, 0x3E4198, 0x3E3FD4, 0x5938B0],
	"gStrongFrustrationAffineAnimCmds": [0x40262C, 0x402688, 0x3FF300, 0x3FF13C, 0x5CE4B0],
	"gSwallowDeformMonAffineAnimCmds": [0x4025AC, 0x402608, 0x3FF280, 0x3FF0BC, 0x5CE430],
	"gThrashMoveMonAffineAnimCmds": [0x3D77CC, 0x3D7828, 0x3E3F8C, 0x3E3DC8, 0x5936A4],
	"sAffineAnim_MeditateStretchAttacker": [0x3DA8C0, 0x3DA91C, 0x3E707C, 0x3E6EB8, 0x59675C],
	"sAffineAnim_Teleport": [0x3DA8E0, 0x3DA93C, 0x3E709C, 0x3E6ED8, 0x59677C],
	"sAffineAnims_StretchBattlerUp": [0x3D7AB4, 0x3D7B10, 0x3E4270, 0x3E40AC, 0x593988],
	"sAffineAnims_Torment": [0x3D7CC4, 0x3D7D20, 0x3FF0F0, 0x3FEF2C, 0x5CE2A0],
	"sAffineAnims_UproarDistortion": [0x3D7CC4, 0x3D7D20, 0x3E4480, 0x3E42BC, 0x593B98],
}


static func shown_as(data: GameData, move: int) -> int: # Whose animation, contest effect and Mind points [param move] has, which only a mod's own borrows.
	return int(data.move(move).get("animation", move))


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	var first: int = int(SCRIPTS[&"move"][game])
	put.call("scripts", rom.slice(first, SCRIPTS_END[game] - first), first)
	put.call("open_ball", GbaLz.decompress(rom.bytes(), OPEN_BALL[game]), 0)
	for picture: int in PICTURE_COUNT:
		var tiles: PackedByteArray = Gen3Assets.pointed(rom, int(PICTURES[game][0]), picture * 2, Gen3Assets.LZ)
		var palette: PackedByteArray = Gen3Assets.pointed(rom, int(PICTURES[game][1]), picture * 2, Gen3Assets.LZ)
		if tiles.is_empty() or palette.is_empty():
			return "animation picture %d leaves the dump." % picture
		put.call("picture_%d" % picture, tiles, 0)
		put.call("palette_%d" % picture, palette, 0)
	for background: int in BACKGROUND_COUNT:
		for run: int in BACKGROUND_RUNS.size():
			put.call("background_%d_%s" % [background, BACKGROUND_RUNS[run]], Gen3Assets.pointed(rom, BACKGROUNDS[game] + background * 12, run, Gen3Assets.LZ), 0)
	for name: String in AFFINES:
		put.call(name, var_to_bytes(Gen3SpriteTemplate.affine_sequence(rom, int(AFFINES[name][game]))), 0)
	put.call("sAffineAnims_QuestionMark", var_to_bytes(Gen3SpriteTemplate.affine(rom, QUESTION_MARK[game])), 0)
	return _templates(rom, game, put)


static func _templates(rom: RomFile, game: int, put: Callable) -> String: # Every sprite a script or a callback creates, by where its template lies.
	var found: Dictionary = {}
	for kind: StringName in SCRIPTS:
		for index: int in int(SCRIPTS[kind][5]) if kind != &"general" or game in [2, 3] else HOENN_GENERAL:
			_walk(rom, Gen3Layout.rom_offset(rom.u32le(int(SCRIPTS[kind][game]) + index * 4)), found)
	var names: Dictionary = {}
	for name: String in TEMPLATES:
		names[name] = int(TEMPLATES[name][game])
		found[names[name]] = true
	var out: Dictionary = {}
	for at: int in found:
		out[at] = Gen3SpriteTemplate.read(rom, at)
		if (out[at] as Dictionary).is_empty():
			return "the sprite template at 0x%X leaves the dump." % at
	put.call("templates", var_to_bytes(out), 0)
	put.call("template_names", var_to_bytes(names), 0)
	return ""


static func _walk(rom: RomFile, start: int, found: Dictionary) -> void:
	var seen: Dictionary = {}
	var queue: Array[int] = [start]
	while not queue.is_empty():
		var at: int = queue.pop_back()
		while not seen.has(at) and rom.in_bounds(at, 8):
			seen[at] = true
			var command: int = rom.u8(at)
			if command >= LENGTHS.size():
				break
			if command == CREATE_SPRITE:
				found[Gen3Layout.rom_offset(rom.u32le(at + 1))] = true
			for pointer: int in POINTERS.get(command, []):
				queue.append(Gen3Layout.rom_offset(rom.u32le(at + 1 + pointer)))
			if command in [END, RETURN, GOTO, FORK]:
				break
			at += command_size(command, rom.u8(at + (5 if command == CREATE_SOUND_TASK else 6)))


static func command_size(command: int, count: int) -> int: # [param count] is what the byte before its arguments says.
	match command:
		CREATE_SPRITE, CREATE_TASK: return 7 + count * 2
		CREATE_SOUND_TASK: return 6 + count * 2
	return 1 + LENGTHS[command]
