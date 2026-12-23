class_name Gen3AnimBurst
extends Gen3AnimMotion # What flies out of each kind of ball, as `battle_anim_*.c` writes them.


func poke_ball_open_particle_animation(task_id: int) -> void: # `PokeBallOpenParticleAnimation`
	var sprite_id: int = 0
	var x: int = 0
	var y: int = 0
	var priority: int = 0
	var subpriority: int = 0
	var var0: int = 0
	var ball_id: int = tasks[task_id].data[15] & 0xFF
	if tasks[task_id].data[0] < 16:
		x = tasks[task_id].data[1] & 0xFF
		y = tasks[task_id].data[2] & 0xFF
		priority = tasks[task_id].data[3] & 0xFF
		subpriority = tasks[task_id].data[4] & 0xFF
		sprite_id = create_sprite(vm.particle_template(ball_id), x, y, subpriority)
		if sprite_id != 64:
			vm.of(&"ball").incr_ball_particle_count()
			sprites[sprite_id].start_anim(vm.table("sBallParticleAnimNums")[ball_id])
			sprites[sprite_id].callback = poke_ball_open_particle_animation_step1
			sprites[sprite_id].priority = priority
			var0 = tasks[task_id].data[0] & 0xFF
			if var0 >= 8:
				var0 = (var0 - 8) & 0xFF
			sprites[sprite_id].data[0] = var0 * 32
		if tasks[task_id].data[0] == 15:
			stage.destroy_task(task_id)
			return
	tasks[task_id].data[0] += 1


func poke_ball_open_particle_animation_step1(sprite: Gen3BattleSprite) -> void: # `PokeBallOpenParticleAnimation_Step1`
	if sprite.data[1] == 0:
		sprite.callback = poke_ball_open_particle_animation_step2
	else:
		sprite.data[1] -= 1


func poke_ball_open_particle_animation_step2(sprite: Gen3BattleSprite) -> void: # `PokeBallOpenParticleAnimation_Step2`
	sprite.x2 = sine(sprite.data[0], sprite.data[1])
	sprite.y2 = cosine(sprite.data[0], sprite.data[1])
	sprite.data[1] += 2
	if sprite.data[1] == 50:
		vm.of(&"ball").destroy_ball_open_animation_particle(sprite)


func timer_ball_open_particle_animation(task_id: int) -> void: # `TimerBallOpenParticleAnimation`
	var sprite_id: int = 0
	var ball_id: int = tasks[task_id].data[15] & 0xFF
	var x: int = tasks[task_id].data[1] & 0xFF
	var y: int = tasks[task_id].data[2] & 0xFF
	var priority: int = tasks[task_id].data[3] & 0xFF
	var subpriority: int = tasks[task_id].data[4] & 0xFF
	for i: int in 8:
		sprite_id = create_sprite(vm.particle_template(ball_id), x, y, subpriority)
		if sprite_id != 64:
			vm.of(&"ball").incr_ball_particle_count()
			sprites[sprite_id].start_anim(vm.table("sBallParticleAnimNums")[ball_id])
			sprites[sprite_id].callback = fan_out_ball_open_particles_step1
			sprites[sprite_id].priority = priority
			sprites[sprite_id].data[0] = i * 32
			sprites[sprite_id].data[4] = 10
			sprites[sprite_id].data[5] = 2
			sprites[sprite_id].data[6] = 1
	stage.destroy_task(task_id)


func dive_ball_open_particle_animation(task_id: int) -> void: # `DiveBallOpenParticleAnimation`
	var sprite_id: int = 0
	var ball_id: int = tasks[task_id].data[15] & 0xFF
	var x: int = tasks[task_id].data[1] & 0xFF
	var y: int = tasks[task_id].data[2] & 0xFF
	var priority: int = tasks[task_id].data[3] & 0xFF
	var subpriority: int = tasks[task_id].data[4] & 0xFF
	for i: int in 8:
		sprite_id = create_sprite(vm.particle_template(ball_id), x, y, subpriority)
		if sprite_id != 64:
			vm.of(&"ball").incr_ball_particle_count()
			sprites[sprite_id].start_anim(vm.table("sBallParticleAnimNums")[ball_id])
			sprites[sprite_id].callback = fan_out_ball_open_particles_step1
			sprites[sprite_id].priority = priority
			sprites[sprite_id].data[0] = i * 32
			sprites[sprite_id].data[4] = 10
			sprites[sprite_id].data[5] = 1
			sprites[sprite_id].data[6] = 2
	stage.destroy_task(task_id)


func safari_ball_open_particle_animation(task_id: int) -> void: # `SafariBallOpenParticleAnimation`
	var sprite_id: int = 0
	var ball_id: int = tasks[task_id].data[15] & 0xFF
	var x: int = tasks[task_id].data[1] & 0xFF
	var y: int = tasks[task_id].data[2] & 0xFF
	var priority: int = tasks[task_id].data[3] & 0xFF
	var subpriority: int = tasks[task_id].data[4] & 0xFF
	for i: int in 8:
		sprite_id = create_sprite(vm.particle_template(ball_id), x, y, subpriority)
		if sprite_id != 64:
			vm.of(&"ball").incr_ball_particle_count()
			sprites[sprite_id].start_anim(vm.table("sBallParticleAnimNums")[ball_id])
			sprites[sprite_id].callback = fan_out_ball_open_particles_step1
			sprites[sprite_id].priority = priority
			sprites[sprite_id].data[0] = i * 32
			sprites[sprite_id].data[4] = 4
			sprites[sprite_id].data[5] = 1
			sprites[sprite_id].data[6] = 1
	stage.destroy_task(task_id)


func ultra_ball_open_particle_animation(task_id: int) -> void: # `UltraBallOpenParticleAnimation`
	var sprite_id: int = 0
	var ball_id: int = tasks[task_id].data[15] & 0xFF
	var x: int = tasks[task_id].data[1] & 0xFF
	var y: int = tasks[task_id].data[2] & 0xFF
	var priority: int = tasks[task_id].data[3] & 0xFF
	var subpriority: int = tasks[task_id].data[4] & 0xFF
	for i: int in 10:
		sprite_id = create_sprite(vm.particle_template(ball_id), x, y, subpriority)
		if sprite_id != 64:
			vm.of(&"ball").incr_ball_particle_count()
			sprites[sprite_id].start_anim(vm.table("sBallParticleAnimNums")[ball_id])
			sprites[sprite_id].callback = fan_out_ball_open_particles_step1
			sprites[sprite_id].priority = priority
			sprites[sprite_id].data[0] = i * 25
			sprites[sprite_id].data[4] = 5
			sprites[sprite_id].data[5] = 1
			sprites[sprite_id].data[6] = 1
	stage.destroy_task(task_id)


func great_ball_open_particle_animation(task_id: int) -> void: # `GreatBallOpenParticleAnimation`
	var x: int = 0
	var y: int = 0
	var priority: int = 0
	var subpriority: int = 0
	var ball_id: int = 0
	var sprite_id: int = 0
	if tasks[task_id].data[7] != 0:
		tasks[task_id].data[7] -= 1
	else:
		ball_id = tasks[task_id].data[15] & 0xFF
		x = tasks[task_id].data[1] & 0xFF
		y = tasks[task_id].data[2] & 0xFF
		priority = tasks[task_id].data[3] & 0xFF
		subpriority = tasks[task_id].data[4] & 0xFF
		for i: int in 8:
			sprite_id = create_sprite(vm.particle_template(ball_id), x, y, subpriority)
			if sprite_id != 64:
				vm.of(&"ball").incr_ball_particle_count()
				sprites[sprite_id].start_anim(vm.table("sBallParticleAnimNums")[ball_id])
				sprites[sprite_id].callback = fan_out_ball_open_particles_step1
				sprites[sprite_id].priority = priority
				sprites[sprite_id].data[0] = i * 32
				sprites[sprite_id].data[4] = 8
				sprites[sprite_id].data[5] = 2
				sprites[sprite_id].data[6] = 2
		tasks[task_id].data[7] = 8
		tasks[task_id].data[0] += 1
		if tasks[task_id].data[0] == 2:
			stage.destroy_task(task_id)


func fan_out_ball_open_particles_step1(sprite: Gen3BattleSprite) -> void: # `FanOutBallOpenParticles_Step1`
	sprite.x2 = sine(sprite.data[0], sprite.data[1])
	sprite.y2 = cosine(sprite.data[0], sprite.data[2])
	sprite.data[0] = sprite.data[0] + sprite.data[4] & 0xFF
	sprite.data[1] += sprite.data[5]
	sprite.data[2] += sprite.data[6]
	sprite.data[3] += 1
	if sprite.data[3] == 51:
		vm.of(&"ball").destroy_ball_open_animation_particle(sprite)


func repeat_ball_open_particle_animation(task_id: int) -> void: # `RepeatBallOpenParticleAnimation`
	var sprite_id: int = 0
	var ball_id: int = tasks[task_id].data[15] & 0xFF
	var x: int = tasks[task_id].data[1] & 0xFF
	var y: int = tasks[task_id].data[2] & 0xFF
	var priority: int = tasks[task_id].data[3] & 0xFF
	var subpriority: int = tasks[task_id].data[4] & 0xFF
	for i: int in 12:
		sprite_id = create_sprite(vm.particle_template(ball_id), x, y, subpriority)
		if sprite_id != 64:
			vm.of(&"ball").incr_ball_particle_count()
			sprites[sprite_id].start_anim(vm.table("sBallParticleAnimNums")[ball_id])
			sprites[sprite_id].callback = repeat_ball_open_particle_animation_step1
			sprites[sprite_id].priority = priority
			sprites[sprite_id].data[0] = i * 21
	stage.destroy_task(task_id)


func repeat_ball_open_particle_animation_step1(sprite: Gen3BattleSprite) -> void: # `RepeatBallOpenParticleAnimation_Step1`
	sprite.x2 = sine(sprite.data[0], sprite.data[1])
	sprite.y2 = cosine(sprite.data[0], sine(sprite.data[0], sprite.data[2]))
	sprite.data[0] = sprite.data[0] + 6 & 0xFF
	sprite.data[1] += 1
	sprite.data[2] += 1
	sprite.data[3] += 1
	if sprite.data[3] == 51:
		vm.of(&"ball").destroy_ball_open_animation_particle(sprite)


func master_ball_open_particle_animation(task_id: int) -> void: # `MasterBallOpenParticleAnimation`
	var sprite_id: int = 0
	var ball_id: int = tasks[task_id].data[15] & 0xFF
	var x: int = tasks[task_id].data[1] & 0xFF
	var y: int = tasks[task_id].data[2] & 0xFF
	var priority: int = tasks[task_id].data[3] & 0xFF
	var subpriority: int = tasks[task_id].data[4] & 0xFF
	for j: int in 2:
		for i: int in 8:
			sprite_id = create_sprite(vm.particle_template(ball_id), x, y, subpriority)
			if sprite_id != 64:
				vm.of(&"ball").incr_ball_particle_count()
				sprites[sprite_id].start_anim(vm.table("sBallParticleAnimNums")[ball_id])
				sprites[sprite_id].callback = fan_out_ball_open_particles_step1
				sprites[sprite_id].priority = priority
				sprites[sprite_id].data[0] = i * 32
				sprites[sprite_id].data[4] = 8
				if j == 0:
					sprites[sprite_id].data[5] = 2
					sprites[sprite_id].data[6] = 1
				else:
					sprites[sprite_id].data[5] = 1
					sprites[sprite_id].data[6] = 2
	stage.destroy_task(task_id)


func premier_ball_open_particle_animation(task_id: int) -> void: # `PremierBallOpenParticleAnimation`
	var sprite_id: int = 0
	var ball_id: int = tasks[task_id].data[15] & 0xFF
	var x: int = tasks[task_id].data[1] & 0xFF
	var y: int = tasks[task_id].data[2] & 0xFF
	var priority: int = tasks[task_id].data[3] & 0xFF
	var subpriority: int = tasks[task_id].data[4] & 0xFF
	for i: int in 8:
		sprite_id = create_sprite(vm.particle_template(ball_id), x, y, subpriority)
		if sprite_id != 64:
			vm.of(&"ball").incr_ball_particle_count()
			sprites[sprite_id].start_anim(vm.table("sBallParticleAnimNums")[ball_id])
			sprites[sprite_id].callback = premier_ball_open_particle_animation_step1
			sprites[sprite_id].priority = priority
			sprites[sprite_id].data[0] = i * 32
	stage.destroy_task(task_id)


func premier_ball_open_particle_animation_step1(sprite: Gen3BattleSprite) -> void: # `PremierBallOpenParticleAnimation_Step1`
	sprite.x2 = sine(sprite.data[0], sprite.data[1])
	sprite.y2 = cosine(sprite.data[0], sine(sprite.data[0] & 0x3F, sprite.data[2]))
	sprite.data[0] = sprite.data[0] + 10 & 0xFF
	sprite.data[1] += 1
	sprite.data[2] += 1
	sprite.data[3] += 1
	if sprite.data[3] == 51:
		vm.of(&"ball").destroy_ball_open_animation_particle(sprite)
