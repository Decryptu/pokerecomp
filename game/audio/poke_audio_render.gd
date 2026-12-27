class_name PokeAudioRender
extends RefCounted

## Offline render of one audio record: run the driver for a fixed number of
## frames and keep the samples. Used by the parity tool and by tests; live
## playback drives [Gen2SoundEngine] and [PokeApu] directly.


## Returns `pcm` as interleaved 16-bit stereo, and `trace` as the driver's
## hardware-register writes when `trace` is asked for.
static func render(
	record: Dictionary,
	kind: StringName,
	assets: Dictionary,
	frames: int,
	stereo: bool = false,
	trace: bool = false,
	panning: int = 0,
) -> Dictionary:
	if record.is_empty():
		return {"ok": false, "reason": &"audio_data_unavailable"}
	if int(assets.get("generation", RomRegistry.GEN2)) == RomRegistry.GEN1:
		return render_gen1(record, assets, frames, trace)
	var apu := PokeApu.new()
	var engine := Gen2SoundEngine.new(apu)
	engine.stereo = stereo
	engine.set_assets(assets)
	apu.tracing = trace
	engine.init_sound()
	var started: bool = false
	match kind:
		&"cry", &"cries", &"mon_cry":
			started = engine.play_cry(record)
		&"sfx", &"sound":
			started = engine.play_sfx(record)
		&"stereo_sfx":
			engine.stereo_panning_mask = panning
			started = engine.play_stereo_sfx(record)
		_:
			started = engine.play_music(record)
	if not started:
		return {"ok": false, "reason": &"audio_record_unplayable"}

	var pcm := PackedInt32Array()
	pcm.resize(maxi(frames, 1) * PokeApu.SAMPLES_PER_FRAME * 2)
	var cursor: int = 0
	for frame: int in maxi(frames, 1):
		apu.trace_frame = frame
		engine.update_sound()
		var block: PackedInt32Array = apu.render_frame_pcm()
		for index: int in block.size():
			pcm[cursor + index] = block[index]
		cursor += block.size()
	return {
		"ok": true,
		"pcm": pcm,
		"trace": "\n".join(apu.trace_lines) + "\n" if trace else "",
		"frames": maxi(frames, 1),
	}


## The same render for a Generation 1 record. `PlaySound $ff` runs first so both
## sides of a parity diff start from the same registers and the same channel
## block, and the trace is the engine bank's writes alone: `FadeOutAudio` is
## VBlank's, one bank away, and belongs to the live path rather than to this one.
static func render_gen1(
	record: Dictionary, assets: Dictionary, frames: int, trace: bool = false
) -> Dictionary:
	var apu := PokeApu.new()
	var engine := Gen1SoundEngine.new(apu)
	engine.yellow = bool(assets.get("yellow", false))
	engine.set_assets(assets)
	var bank: int = int(record.get("bank", -1))
	var id: int = int(record.get("sound_id", -1))
	if bank <= 0:
		bank = Gen1Layout.AUDIO_BANK_ROM[0]
	if not engine.bank_is_registered(bank) or id <= 0:
		return {"ok": false, "reason": &"audio_record_unplayable"}
	engine.audio_rom_bank = bank
	engine.play_sound(Gen1SoundEngine.SFX_STOP_ALL_MUSIC)
	engine.frequency_modifier = int(record.get("cry_pitch", 0)) & 0xFF
	engine.tempo_modifier = int(record.get("cry_length", 0x80)) & 0xFF
	apu.tracing = trace
	engine.play_sound(id)
	var pcm := PackedInt32Array()
	pcm.resize(maxi(frames, 1) * PokeApu.SAMPLES_PER_FRAME * 2)
	var cursor: int = 0
	for frame: int in maxi(frames, 1):
		apu.trace_frame = frame
		engine.update_music()
		var block: PackedInt32Array = apu.render_frame_pcm()
		for index: int in block.size():
			pcm[cursor + index] = block[index]
		cursor += block.size()
	return {
		"ok": true,
		"pcm": pcm,
		"trace": "\n".join(apu.trace_lines) + "\n" if trace else "",
		"frames": maxi(frames, 1),
	}


static func render_gen3(data: GameData, kind: StringName, id: String, frames: int, stereo: bool = false) -> Dictionary: # `music` and `sfx` take a song's number or name, `cry` a national species number and `:` its mode; ends early with the sound.
	var game: StringName = Gen3FieldInput.ENGINES[data.id]
	var sound := Gen3Sound.new(Gen3SoundBank.open(data.gen3_assets(&"audio")), game)
	sound.engine.stereo = stereo
	if kind == &"cry":
		sound.play_cry(data.gen3_species_id(data.species_like(int(id))), id.get_slice(":", 1).to_int() if ":" in id else 0)
	elif not sound.engine.start_song(id.to_int() if id.is_valid_int() else Gen3SoundNames.id(game, id)):
		return {"ok": false, "reason": &"audio_record_unplayable"}
	var block := PackedVector2Array()
	block.resize(Gen3SoundEngine.SAMPLES_PER_FRAME)
	var pcm := PackedInt32Array()
	var rendered: int = 0
	while rendered < maxi(frames, 1) and not (rendered > 0 and sound.engine.silent()):
		sound.frame(block)
		rendered += 1
		for sample: Vector2 in block:
			pcm.append(roundi(sample.x * 32767.0))
			pcm.append(roundi(sample.y * 32767.0))
	return {"ok": true, "pcm": pcm, "frames": rendered}


static func render_ds(data: GameData, kind: StringName, id: String, frames: int) -> Dictionary: # `music` and `sfx` take a sequence's number or name, `cry` a national species number and `:` its [enum Gen4AudioCries.Way].
	var archive := NdsSoundArchive.new(data.gen4_files().member)
	var engine: Gen4AudioEngine
	if data.generation == RomRegistry.GEN5:
		engine = Gen4Code.of(&"gen5/gen5_audio_engine").new(archive, Gen4Code.of(&"gen5/gen5_layout").family(data.id), data.gen4_files())
	else:
		engine = Gen4AudioEngine.new(archive, Gen4Layout.family(data.id), Gen4Tables.of(data.gen4_files(), &"gb_songs"))
	if kind == &"cry":
		engine.cries.play(data.species_like(id.to_int()), 0, id.get_slice(":", 1).to_int() if ":" in id else Gen4AudioCries.Way.NORMAL, Gen4AudioCries.ARCHIVE_VOLUME, 0, 0)
	else:
		var number: int = id.to_int() if id.is_valid_int() else archive.id_of(id)
		if not (engine.play_music(number) if kind == &"music" else engine.play_effect(number)):
			return {"ok": false, "reason": &"audio_record_unplayable"}
	var pcm := PackedInt32Array()
	var steps: int = ceili(maxi(frames, 1) * Gen4AudioEngine.DRIVER_STEPS / 2.0) # Whose frame is two screens.
	for step: int in steps:
		for sample: Vector2 in engine.render():
			pcm.append(roundi(clampf(sample.x, -1.0, 1.0) * 32767.0))
			pcm.append(roundi(clampf(sample.y, -1.0, 1.0) * 32767.0))
	return {"ok": true, "pcm": pcm, "frames": frames, "rate": roundi(engine.sound.driver.mixer.rate)}


## Writes interleaved 16-bit stereo as a RIFF/WAVE file.
static func write_wav(path: String, pcm: PackedInt32Array, rate: int = PokeApu.SAMPLE_RATE) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	var data_bytes: int = pcm.size() * 2
	file.store_buffer("RIFF".to_ascii_buffer())
	file.store_32(36 + data_bytes)
	file.store_buffer("WAVE".to_ascii_buffer())
	file.store_buffer("fmt ".to_ascii_buffer())
	file.store_32(16)
	file.store_16(1)
	file.store_16(2)
	file.store_32(rate)
	file.store_32(rate * 4)
	file.store_16(4)
	file.store_16(16)
	file.store_buffer("data".to_ascii_buffer())
	file.store_32(data_bytes)
	var samples := PackedByteArray()
	samples.resize(data_bytes)
	for index: int in pcm.size():
		var value: int = clampi(pcm[index], -32768, 32767) & 0xFFFF
		samples[index * 2] = value & 0xFF
		samples[index * 2 + 1] = (value >> 8) & 0xFF
	file.store_buffer(samples)
	file.close()
	return true
