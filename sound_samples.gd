extends RefCounted

const RATE = 22050
var _rng: RandomNumberGenerator

func _init(rng: RandomNumberGenerator) -> void:
	_rng = rng

func _tone(samples: PackedFloat32Array, delay: float, length: float, gain: float, start_hz: float, end_hz: float, attack: float = 0.002) -> void:
	var offset = roundi(delay * RATE)
	var count = roundi(length * RATE)
	var phase = 0.0
	var rise = 1.0 / (attack * RATE)
	for i in count:
		var tail = 1.0 - float(i) / count
		phase += TAU / RATE * lerpf(end_hz, start_hz, tail * tail)
		samples[offset + i] += gain * sin(phase) * minf(i * rise, 1.0) * tail * tail

func _noise(samples: PackedFloat32Array, delay: float, length: float, gain: float, low_hz: float, high_hz: float, attack: float = 0.002, flutter: float = 0.0) -> void:
	var offset = roundi(delay * RATE)
	var count = roundi(length * RATE)
	var low = 1.0 - exp(-TAU * low_hz / RATE)
	var high = 1.0 - exp(-TAU * high_hz / RATE)
	var slow = 0.0
	var fast = 0.0
	var rise = 1.0 / (attack * RATE)
	for i in count:
		var white = _rng.randf_range(-1.0, 1.0)
		slow += low * (white - slow)
		fast += high * (white - fast)
		var tail = 1.0 - float(i) / count
		var level = gain * minf(i * rise, 1.0) * tail * tail
		if flutter > 0.0:
			level *= 1.0 + 0.42 * sin(i * TAU / RATE * flutter * (1.0 + 0.15 * tail))
		samples[offset + i] += (fast - slow) * level

func synthesize(cue: String) -> AudioStreamWAV:
	var data = PackedFloat32Array()
	match cue:
		"flash":
			data.resize(RATE / 2)
			_noise(data, 0, 0.085, 0.86, 900, 9200)
			_tone(data, 0, 0.09, 0.35, 930, 130)
			_noise(data, 0.048, 0.078, 0.63, 180, 4700)
			_tone(data, 0.049, 0.083, 0.24, 570, 270)
			_tone(data, 0.07, 0.42, 0.084, 1210, 4700, 0.045)
		"slide":
			data.resize(RATE / 2)
			for i in 4:
				_noise(data, i * 0.024, 0.046, 0.48, 350, 5200)
			_tone(data, 0, 0.14, 0.21, 340, 620)
			_tone(data, 0.093, 0.18, 0.38, 250, 85)
			_tone(data, 0.1, 0.39, 0.17, 1030, 997)
		"load":
			data.resize(RATE)
			_noise(data, 0, 0.13, 0.58, 510, 6400)
			_tone(data, 0, 0.1, 0.27, 530, 210)
			_noise(data, 0.16, 0.54, 0.49, 360, 2700, 0.12, 38)
			_tone(data, 0.14, 0.49, 0.13, 320, 910, 0.09)
			_noise(data, 0.59, 0.135, 0.7, 650, 5800)
			_tone(data, 0.59, 0.19, 0.4, 290, 90)
			_tone(data, 0.7, 0.19, 0.1, 1510, 1510)
		"step":
			data.resize(RATE / 3)
			_tone(data, 0, 0.15, 0.17, 113, 48, 0.009)
			_noise(data, 0, 0.18, 0.82, 45, 490, 0.008)
			_noise(data, 0.062, 0.21, 0.17, 470, 2400, 0.017)
		"crack":
			data.resize(RATE / 2)
			_noise(data, 0, 0.14, 0.73, 240, 6800)
			_tone(data, 0, 0.11, 0.23, 370, 77)
			for i in 6:
				var hz = _rng.randf_range(1700, 4800)
				_tone(data, 0.008 * i * i, 0.27, 0.13, hz, hz * 0.98)
		"door":
			data.resize(RATE)
			_noise(data, 0, 0.17, 0.7, 70, 1800)
			_tone(data, 0, 0.19, 0.33, 176, 67)
			_tone(data, 0.09, 0.8, 0.28, 410, 179, 0.12)
			_tone(data, 0.09, 0.84, 0.14, 815, 350, 0.08)
			_noise(data, 0.1, 0.81, 0.75, 120, 1150, 0.1, 23)
		"key":
			data.resize(RATE)
			_noise(data, 0, 0.095, 0.26, 1700, 7700)
			_tone(data, 0, 0.42, 0.2, 1319, 1319)
			_tone(data, 0.085, 0.72, 0.21, 1976, 1976)
			_tone(data, 0.087, 0.37, 0.055, 4960, 4960)
		"hurt":
			data.resize(RATE / 2)
			_noise(data, 0, 0.19, 0.9, 40, 1200)
			_tone(data, 0, 0.25, 0.49, 154, 43)
			_noise(data, 0.035, 0.44, 0.59, 410, 2100, 0.028, 89)
			_tone(data, 0.039, 0.33, 0.19, 214, 110, 0.032)
		"win":
			data.resize(2 * RATE)
			var at = 0.0
			for hz in [392, 493.88, 587.33, 880, 783.99]:
				_tone(data, at, 1.1, 0.18, hz, hz, 0.012)
				_tone(data, at, 0.72, 0.09, hz * 0.5, hz * 0.5, 0.02)
				at += 0.158
		"loss":
			data.resize(2 * RATE)
			_tone(data, 0, 1.87, 0.41, 154, 35, 0.06)
			_tone(data, 0, 1.94, 0.24, 231, 49, 0.11)
			_noise(data, 0, 1.9, 0.74, 80, 890, 0.14, 7)
		"near":
			data.resize(2 * RATE)
			_noise(data, 0, 0.76, 0.65, 490, 3300, 0.23, 31)
			_noise(data, 0.53, 1.35, 1.22, 130, 980, 0.19, 49)
			_noise(data, 0.6, 1.06, 0.42, 1500, 4600, 0.09, 52)
			_tone(data, 0.52, 1.14, 0.17, 104, 51, 0.21)
		"fissure", "shockwave", "firefall":
			return _judgement(cue)
		"deluge":
			return _deluge()
		"dirge":
			return _dirge()
		"salvo", "chitin", "brood", "sting", "hive", "shatter":
			return _battle(cue)
		_:
			return _siege(cue)
	return _wav(data, RATE)

func _wav(data: PackedFloat32Array, rate: int, gain := 1.0) -> AudioStreamWAV:
	assert(not data.is_empty())
	var bytes = PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(2 * i, roundi(clampf(data[i] * gain, -1, 1) * 32767))
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = bytes
	return stream

func _siege(cue: String) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	match cue:
		"vent", "wind":
			return _air(cue == "wind")
		"ward":
			data.resize(4 * RATE)
			_noise(data, 0, 3.8, 1.6, 90, 490, 0.68, 6)
			_tone(data, 0, 3.7, 0.38, 178, 94, 0.83)
			_tone(data, 0.19, 3.43, 0.16, 337, 185, 0.94)
			_tone(data, 0.39, 3.6, 0.09, 456, 271, 1.1)
			_noise(data, 1.48, 2.4, 0.42, 320, 1270, 0.5, 13)
		"belfry":
			data.resize(5 * RATE)
			_noise(data, 0, 1.2, 0.47, 60, 390, 0.15)
			_tone(data, 0, 5, 0.43, 77, 77, 0.28)
			_tone(data, 0, 4.8, 0.31, 154, 154, 0.14)
			_tone(data, 0.04, 4.2, 0.18, 155.3, 155.3, 0.22)
			_tone(data, 0, 3.7, 0.19, 184, 184, 0.12)
			_tone(data, 0, 2.4, 0.14, 313, 313, 0.09)
			_tone(data, 0.56, 4.4, 0.15, 77, 77, 0.48)

		"abyss":
			data.resize(4 * RATE)
			_throat(data, 0, 3.9, 42)
			_throat(data, 0.17, 3.27, 55)
			_tone(data, 0.45, 3.5, 1.2, 88, 31, 1.23)
			_tone(data, 0.68, 3.2, 0.59, 319, 142, 1.07)
		"dive":
			data.resize(5 * RATE)
			_noise(data, 0, 1.5, 0.48, 147, 1560, 0.037, 9.0)
			_noise(data, 0, 5, 2.15, 22, 185, 0.06, 3.5)
			_tone(data, 0.07, 3.8, 0.4, 100, 34, 0.12)
			for i in 29:
				var hz := _rng.randf_range(210, 840)
				_tone(data, _rng.randf_range(0.06, 1.63), 0.094, 0.039, hz, hz * 1.41, 0.004)
		"regulator":
			data.resize(3 * RATE)
			_noise(data, 0, 0.063, 0.21, 530, 3800)
			_tone(data, 0, 0.11, 0.12, 380, 193)
			_noise(data, 0.02, 1.17, 0.81, 370, 2340, 0.31, 5.2)
			_noise(data, 0.08, 1.07, 0.94, 148, 607, 0.29)
			_tone(data, 0.08, 1.06, 0.14, 271, 355, 0.34)
			_noise(data, 1.26, 1.71, 1.17, 82, 760, 0.19, 3.8)
			_noise(data, 1.3, 1.53, 0.38, 510, 1390, 0.25)
			for i in 12:
				var hz := _rng.randf_range(250, 580)
				_tone(data, 1.31 + i * 0.083, 0.089, 0.04, hz, hz * 1.47, 0.003)
		"leak":
			data.resize(2 * RATE + RATE / 4)
			var slow := 0.0
			var fast := 0.0
			for i in data.size():
				var t := TAU * i / RATE
				var air := _rng.randf_range(-1, 1)
				slow += 0.36 * (air - slow)
				fast += 0.84 * (air - fast)
				var flutter := 0.68 + 0.16 * sin(4.3*t) + 0.09 * sin(23*t) + 0.06 * sin(67*t)
				data[i] = flutter * (fast - slow + 0.063 * sin(1640*t + 1.8 * sin(17*t)))
			var seam := 2 * RATE
			while seam > RATE and absf(data[seam]) + absf(data[seam - 1]) > 0.08:
				seam -= 1
			return _loop(data, RATE, seam)
		"hull":
			data.resize(2 * RATE)
			_tone(data, 0, 1.13, 0.36, 308, 201, 0.39)
			_noise(data, 0, 0.8, 1.45, 70, 680, 0.32, 29)
			for at: float in [0.26, 0.32, 0.347, 0.64]:
				_noise(data, at, 0.086, 0.62, 260, 3400)
				_tone(data, at, 0.27, 0.37, 196, 60)
			_tone(data, 0.35, 1.61, 0.44, 99, 84)
			_tone(data, 0.35, 1.47, 0.21, 476, 432)
			_tone(data, 0.36, 0.92, 0.067, 1241, 1170)
		"seafloor":
			data.resize(4 * RATE)
			_tone(data, 0, 3.85, 0.78, 118, 34, 0.35)
			_noise(data, 0, 3.97, 2.21, 29, 370, 0.65, 4)
			for hz: float in [141.0, 144.1, 212.0, 268.0, 290.0]:
				_tone(data, 0.24, 3.7, 0.33, hz * 0.89, hz, 1.14)
			_throat(data, 1.16, 2.79, 37)
		"undertow":
			data.resize(3 * RATE)
			_tone(data, 0, 2.94, 0.44, 85, 54, 0.14)
			_tone(data, 0, 2.55, 0.27, 214, 211, 0.09)
			_tone(data, 0.49, 2.48, 0.24, 156, 142, 0.12)
			_tone(data, 0.5, 2.41, 0.13, 148, 141, 0.15)
		"pulse":
			data.resize(3 * RATE)
			_tone(data, 0, 2.82, 0.33, 54, 35, 0.185)
			_tone(data, 0.03, 1.12, 0.36, 132, 47, 0.022)
			_tone(data, 0.34, 0.76, 0.18, 99, 56, 0.04)
			_noise(data, 0, 2.9, 1.35, 27, 133, 0.12)
		"rifle", "marksman":
			_report(data, cue == "marksman")
		"blade", "heavy":
			var heavy := cue == "heavy"
			var arc := 0.39 if heavy else 0.24
			var ring := 1123.0 if heavy else 1817.0
			data.resize(RATE)
			_noise(data, 0, arc, 1.8, 70, 920, arc * 0.42)
			_noise(data, arc * 0.23, arc * 0.68, 0.68, 660, 5100, arc * 0.19)
			_tone(data, arc * 0.23, arc, 0.16, 580, 95, arc * 0.19)
			_tone(data, arc * 0.35, 0.73, 0.1, ring * 1.03, ring, 0.025)
			_tone(data, arc * 0.35, 0.39, 0.07, ring * 2.26, ring * 2.21, 0.02)
			if heavy:
				_tone(data, 0.09, 0.51, 0.32, 127, 43, 0.054)
				_noise(data, 0.11, 0.64, 1.8, 44, 380, 0.08)
		"impact":
			data.resize(RATE / 2)
			_noise(data, 0, 0.058, 0.87, 510, 6900)
			_noise(data, 0.009, 0.24, 1.8, 90, 1070, 0.009, 42)
			_tone(data, 0.004, 0.26, 0.69, 173, 46)
			_tone(data, 0.017, 0.41, 0.37, 87, 38, 0.007)
			_noise(data, 0.041, 0.45, 1.37, 57, 310, 0.016)
			_tone(data, 0.014, 0.29, 0.083, 1340, 1300)
			_noise(data, 0.08, 0.27, 0.25, 790, 3200, 0.022, 61)
		"reload", "empty":
			data.resize(roundi(1.25 * RATE) if cue == "reload" else RATE / 5)
			_latch(data, 0, 0.86)
			if cue == "reload":
				_noise(data, 0.061, 0.18, 0.56, 220, 2900, 0.045, 36)
				_latch(data, 0.17, 0.56)
				_noise(data, 0.29, 0.47, 0.42, 460, 2780, 0.11, 25)
				_latch(data, 0.67, 1.0)
				_tone(data, 0.67, 0.19, 0.43, 260, 95)
				_noise(data, 0.86, 0.18, 0.71, 490, 4200, 0.028, 65)
				_latch(data, 0.93, 0.72)
				_latch(data, 1.04, 1.1)
		"tile", "gravel", "scuff":
			data.resize(RATE / 2)
			var drag := cue == "scuff"
			var heel := 0.11 if drag else 0.0
			if drag:
				_noise(data, 0, 0.31, 0.88, 350, 2400, 0.047, 31)
			_tone(data, heel, 0.16, 0.22, 126, 48, 0.006)
			_noise(data, heel, 0.21, 1.5, 65, 660, 0.006)
			_noise(data, heel + 0.053, 0.15, 0.71, 125, 1130, 0.004)
			if cue == "tile":
				_noise(data, 0, 0.045, 0.4, 420, 4700)
				_tone(data, 0.032, 0.29, 0.082, 337, 324)
				_noise(data, 0.068, 0.41, 0.4, 190, 1600, 0.018)
			else:
				_noise(data, heel + 0.017, 0.29, 0.35, 670, 5800, 0.022, 53)
		"pipe":
			data.resize(2 * RATE)
			for at: float in [0.0, 0.127, 0.47]:
				var level := 1.0 - 1.3 * at
				_noise(data, at, 0.12, level * 0.72, 180, 3700)
				_tone(data, at, 1.41, level * 0.24, 246, 243)
				_tone(data, at, 1.15, level * 0.12, 731, 725)
				_tone(data, at, 0.57, level * 0.07, 1717, 1713)
		"bark":
			data.resize(RATE)
			for at: float in [0.0, 0.37]:
				_throat(data, at, 0.26, 203 - at * 91)
				_noise(data, at, 0.18, 0.56, 430, 2700, 0.017)
				_tone(data, at, 0.29, 0.34, 385, 116, 0.023)
			_noise(data, 0.53, 0.45, 0.18, 180, 980, 0.085)
		"lapping":
			data.resize(3 * RATE)
			for at: float in [0.0, 1.26]:
				_noise(data, at, 1.67, 1.42, 75, 710, 0.41, 3.7)
				_noise(data, at + 0.32, 1.16, 0.42, 420, 3450, 0.22, 8)
				for i in 12:
					var drop := at + _rng.randf_range(0.38, 1.11)
					var hz := _rng.randf_range(320, 1290)
					_tone(data, drop, 0.052, 0.086, hz, hz * 1.47, 0.004)
					_noise(data, drop, 0.1, 0.13, 590, 4700, 0.007)
		"bough":
			data.resize(3 * RATE)
			_noise(data, 0, 2.85, 0.87, 130, 760, 0.73, 16)
			_tone(data, 0.09, 2.87, 0.27, 419, 238, 0.81)
			_tone(data, 0.18, 2.58, 0.15, 843, 474, 0.74)
			for at: float in [0.72, 0.83, 0.91, 1.34]:
				_noise(data, at, 0.18, 0.27, 460, 2700)
				_tone(data, at, 0.31, 0.23, 151, 94)
		"elder":
			data.resize(4 * RATE)
			_noise(data, 0, 1.92, 1.58, 90, 1060, 0.65, 5)
			_throat(data, 0.91, 2.34, 49)
			_tone(data, 0.91, 3, 0.65, 72, 31, 0.46)
			_tone(data, 1.04, 2.83, 0.35, 146, 63, 0.37)
			_noise(data, 1.03, 2.94, 1.62, 42, 490, 0.42, 19)
		"call":
			data.resize(2 * RATE)
			_throat(data, 0, 0.39, 169)
			_throat(data, 0.34, 0.93, 196)
			_throat(data, 0.93, 0.86, 148)
			_noise(data, 0.16, 1.53, 0.31, 680, 3300, 0.28, 8)
		"grunt", "groan", "roar":
			var length := 0.51 if cue == "grunt" else 1.48
			data.resize(2 * RATE if cue == "roar" else roundi(length * RATE))
			_throat(data, 0, length, 118 if cue == "grunt" else 83)
			if cue == "roar":
				_throat(data, 0.07, 1.87, 57)
				_noise(data, 0.09, 1.78, 0.85, 580, 3240, 0.12, 53)
				_tone(data, 0.1, 1.72, 0.37, 83, 39, 0.14)
		"spit":
			data.resize(RATE)
			_throat(data, 0, 0.21, 136)
			_noise(data, 0.11, 0.54, 0.76, 550, 6900, 0.027, 49)
			for i in 12:
				var at := 0.13 + _rng.randf_range(0.0, 0.46)
				_tone(data, at, 0.061, 0.21, _rng.randf_range(240, 570), 1060)
		"toll":
			data.resize(3 * RATE)
			_noise(data, 0, 0.26, 1.41, 90, 2800)
			_tone(data, 0.008, 1.4, 0.46, 72, 39)
			_tone(data, 0.015, 2.98, 0.46, 143, 143)
			_tone(data, 0.011, 2.64, 0.32, 289, 289)
			_tone(data, 0.01, 2.45, 0.19, 292, 292)
			_tone(data, 0.01, 1.95, 0.26, 349, 349)
			_tone(data, 0.01, 1.08, 0.2, 858, 858)
		"snare":
			data.resize(RATE)
			_noise(data, 0, 0.35, 0.81, 1100, 8100, 0.066)
			_noise(data, 0.12, 0.84, 0.31, 620, 5600, 0.088, 42)
			for at: float in [0.061, 0.087, 0.129, 0.19]:
				_tone(data, at, 0.35, 0.11, 138 + at * 490, 260 + at * 1730)
				_noise(data, at, 0.038, 0.39, 220, 2900)
		"stomp":
			data.resize(2 * RATE)
			_noise(data, 0, 0.31, 1.2, 130, 3160)
			_tone(data, 0.008, 0.89, 0.93, 91, 33, 0.009)
			_tone(data, 0.085, 1.37, 0.53, 65, 36, 0.04)
			_noise(data, 0.14, 0.61, 1.35, 71, 530, 0.024)
			_noise(data, 0.025, 1.74, 3.8, 36, 327, 0.064, 14)
			for at: float in [0.17, 0.25, 0.38, 0.65]:
				_noise(data, at, 0.19, 0.34 - at * 0.4, 360, 4700)
	return _normalized(data)

func trumpet(peal: int) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	data.resize(RATE * (7 if peal == 7 else 5))
	match peal:
		1:
			_brass(data, 0, 3.38, 146.83)
		2:
			_brass(data, 0, 0.65, 110)
			_brass(data, 0.91, 2.61, 155.56)
		3:
			_brass(data, 0, 0.34, 293.66)
			_brass(data, 0.44, 0.34, 277.18)
			_brass(data, 0.88, 2.46, 233.08)
		4:
			_brass(data, 0, 3.61, 87.31)
			_brass(data, 1.13, 2.27, 207.65)
		5:
			_brass(data, 0, 0.84, 196)
			_brass(data, 1.06, 0.23, 155.56)
			_brass(data, 1.35, 0.23, 196)
			_brass(data, 1.64, 1.98, 207.65)
		6:
			for i in 6:
				_brass(data, 0.28 * i, 0.25, 233.08 if i % 2 == 0 else 329.63)
			_brass(data, 1.79, 1.87, 164.81)
		7:
			_brass(data, 0, 5.48, 130.81)
			_brass(data, 0.52, 4.67, 196)
			_brass(data, 1.41, 3.69, 277.18)
			_brass(data, 2.65, 2.93, 65.41)
	for delay: float in [0.137, 0.41]:
		var tap := roundi(RATE * delay)
		var reflection := 0.0
		for i in range(tap, data.size()):
			reflection += 0.32 * (data[i - tap] - reflection)
			data[i] += reflection * 0.29
	for i in data.size():
		data[i] = tanh(data[i] * 0.38)
	return _normalized(data)

func _brass(data: PackedFloat32Array, at: float, length: float, hz: float) -> void:
	var start := roundi(at * RATE)
	var count := roundi(length * RATE)
	var phase := 0.0
	var step := TAU * hz / RATE
	_noise(data, at, 0.19, 0.67, 540, 4300, 0.014)
	for i in count:
		var attack := minf(1, i / (RATE * 0.056))
		var release := minf(1, (count - i) / (RATE * 0.14))
		var tremor := sin(i * TAU * 5.2 / RATE)
		var pressure := attack * release * (0.68 + 0.28 * sin(PI * i / count) + 0.04 * tremor)
		phase += step * (0.85 + 0.09 * attack + 0.06 * release + 0.005 * tremor)
		var bell := sin(phase) / (1.0 - (0.79 + pressure * 0.18) * cos(phase))
		var bass := sin(phase * 0.496) / (1.0 - 0.85 * cos(phase * 0.496))
		data[start + i] += pressure * (bell + bass * 0.64 + sin(phase * 1.011) * 0.57)

func _judgement(cue: String) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	data.resize(2 * RATE)
	_tone(data, 0, 0.91, 0.92, 116, 35)
	_noise(data, 0, 1.72, 3.1, 36, 380, 0.009)
	match cue:
		"fissure":
			_noise(data, 0, 0.19, 1.7, 620, 7400)
			for i in 11:
				var at := i * i * 0.008
				var hz := _rng.randf_range(840, 2670)
				_tone(data, at, 0.66, 0.21, hz, hz * 0.96)
				_noise(data, at, 0.14, 0.93, 380, 4900)
		"shockwave":
			_tone(data, 0, 1.49, 0.83, 221, 38)
			_tone(data, 0.038, 1.76, 0.65, 98, 30)
			_noise(data, 0, 1.34, 2.1, 140, 1800, 0.061, 12)
		"firefall":
			_noise(data, 0, 1.87, 1.57, 410, 4100, 0.013, 22)
			for i in 8:
				var at := i * 0.107
				_tone(data, at, 0.41, 0.27, 1420 - i * 87, 120)
				_noise(data, at, 0.62, 1.7, 130, 1360)
	return _normalized(data)

func _dirge() -> AudioStreamWAV:
	var data := PackedFloat32Array()
	data.resize(8 * RATE)
	var bells := [130.81, 196.0, 138.59, 98.0]
	for bar in bells.size():
		var start := 2.0 * bar
		var hz: float = bells[bar]
		_tone(data, start, 1.97, 0.33, hz, hz, 0.041)
		_tone(data, start, 1.94, 0.23, hz * 2.03, hz * 2.01, 0.09)
		_tone(data, start, 1.77, 0.12, hz * 3.74, hz * 3.74, 0.016)
		for beat: float in [0.0, 0.75, 1.5]:
			var at := start + beat
			var weight := 1.0 if beat == 0 else 0.64
			_noise(data, at, 0.29, weight * 1.3, 73, 810)
			_tone(data, at, 0.48, weight, 94, 42, 0.008)
			_tone(data, at + 0.13, 0.34, weight * 0.51, 72, 39)
	for i in data.size():
		data[i] = 0.86 * tanh(data[i])
	return _loop(data, RATE, data.size())

func _battle(cue: String) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	match cue:
		"salvo":
			_report(data, false)
			_tone(data, 0.001, 0.18, 0.79, 125, 43)
			_noise(data, 0.006, 0.26, 1.62, 42, 330, 0.007)
			_latch(data, 0.097, 0.62)
			_tone(data, 0.098, 0.31, 0.14, 748, 729)
		"chitin":
			data.resize(RATE / 4)
			for at: float in [0.029, 0.043, 0.069]:
				_noise(data, at, 0.048, 0.91, 1350, 8600, 0.0007)
				_tone(data, at, 0.12, 0.36, 3210 - at * 21000, 716)
			_tone(data, 0.039, 0.21, 0.47, 520, 97)
			_noise(data, 0.051, 0.18, 1.21, 260, 1830, 0.01, 74)
		"brood":
			data.resize(3 * RATE)
			_throat(data, 0, 2.94, 64)
			_throat(data, 0.17, 1.91, 294)
			_throat(data, 0.23, 1.84, 307)
			_noise(data, 0.18, 2.36, 1.32, 810, 4100, 0.27, 38)
			_tone(data, 0.47, 2.49, 0.67, 157, 41, 0.17)
		"sting":
			data.resize(roundi(1.34 * RATE))
			for i in 12:
				var at := i * (0.13 - 0.004 * i)
				var hz := 490 + 94 * i
				_tone(data, at, 0.24, 0.32, hz, hz * 1.19)
				_noise(data, at, 0.06, 0.58, 510, 6400)
			_noise(data, 0.72, 0.58, 1.24, 720, 4700, 0.23)
			_tone(data, 1, 0.33, 0.83, 242, 43)
			_noise(data, 1, 0.29, 1.21, 190, 3100)
		"hive":
			data.resize(roundi(1.31 * RATE))
			for hz: float in [157, 174, 193, 224, 251]:
				var phase := 0.0
				for i in data.size():
					var t := float(i) / RATE
					var drift := sin(t * hz * 0.34)
					phase += TAU * hz / RATE * (0.79 + 0.38 * t + 0.053 * drift)
					var rush := minf(1, t * 26) * (0.31 + t * t) * minf(1, (1.31 - t) * 5)
					data[i] += rush * sin(phase) / (1.0 - 0.88 * cos(phase))
			_noise(data, 0.83, 0.47, 6.4, 540, 4500, 0.16, 77)
		"shatter":
			data.resize(3 * RATE)
			_throat(data, 0, 1.38, 188)
			_noise(data, 0, 0.35, 1.46, 290, 7600)
			_tone(data, 0, 2.94, 0.81, 98, 29)
			_noise(data, 0.18, 2.68, 3.5, 37, 410, 0.12)
			for i in 21:
				var at := 0.004 * i * i
				var hz := _rng.randf_range(470, 3400)
				_noise(data, at, 0.18, 0.64, 810, 5300)
				_tone(data, at, 1.32, 0.17, hz, hz * 0.986)
	return _normalized(data)

func _deluge() -> AudioStreamWAV:
	var data := PackedFloat32Array()
	data.resize(4 * RATE)
	var rumble := 0.0
	var foam := 0.0
	for i in data.size():
		var t := float(i) / data.size()
		var white := _rng.randf_range(-1, 1)
		rumble += 0.073 * (white - rumble)
		foam += (0.14 + 0.71 * t) * (white - foam)
		var crest := t * minf(1, (1 - t) * 21)
		var wash := 0.49 + 0.09 * sin(29 * t) + 0.06 * sin(79 * t)
		data[i] = crest * (rumble * 2.1 + (foam - rumble) * wash)
	for i in 24:
		var at := _rng.randf_range(2.2, 3.81)
		var hz := _rng.randf_range(160, 780)
		_tone(data, at, 0.13, 0.13, hz, hz * 1.55)
	return _normalized(data)

func beast(index: int, strike: bool) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	var span := 1.04 if strike else 3.2
	data.resize(roundi(RATE * span))
	match index:
		0:
			_throat(data, 0, span * 0.87, 67 if strike else 47)
			_tone(data, 0, span * 0.95, 0.76, 182, 38, 0.047)
			for at: float in [0.04, 0.24, 0.37]:
				_noise(data, at * span, 0.48, 1.86, 74, 1060, 0.016, 24)
				_tone(data, at * span, 0.27, 0.49, 275, 68)
		1:
			for at: float in [0.0, 0.34]:
				_tone(data, at * span, span * 0.61, 0.41, 589, 728, 0.017)
				_tone(data, at * span, span * 0.61, 0.21, 599, 719, 0.023)
				_tone(data, at * span, span * 0.6, 0.56, 149, 176, 0.05)
			_tone(data, span * 0.39, span * 0.6, 0.74, 186, 36, 0.08)
		2:
			_noise(data, 0, span, 3.7, 57, 490, span * 0.22, 6)
			_noise(data, 0, span * 0.74, 1.17, 420, 2110, span * 0.17)
			_tone(data, 0, span, 0.83, 91, 246, span * 0.19)
			_tone(data, 0, span, 0.61, 277, 59, span * 0.19)
			_noise(data, span * 0.28, 0.57, 0.46, 980, 3610, 0.023)
		3:
			for i in 11:
				var at := span * i * (0.092 - i * 0.0039)
				var hz := 1470 - i * 106
				_tone(data, at, 0.105, 0.36, hz, hz * 0.41)
				_tone(data, at, 0.152, 0.38, hz * 0.33, 71)
				_noise(data, at, 0.071, 0.68, 420, 3200)
			_tone(data, span * 0.3, span * 0.67, 0.54, 354, 49, span * 0.14)
		4:
			_noise(data, 0, span * 0.85, 1.89, 190, 860, span * 0.32, 11)
			for hz: float in [113.0, 227.0, 231.0, 318.0, 612.0, 814.0]:
				_tone(data, 0, span, 54.0 / hz, hz * 1.026, hz, 0.009)
			_tone(data, span * 0.17, span * 0.82, 0.46, 306, 163, span * 0.21)
		5:
			for at: float in [0.0, 0.27]:
				_noise(data, at * span, 0.49, 1.5, 48, 410, 0.027)
				_tone(data, at * span, span * 0.68, 0.72, 152, 41, 0.019)
			for hz: float in [58.0, 87.0, 116.0, 123.0, 175.0, 248.0]:
				_tone(data, 0, span, 0.49, hz * 0.72, hz, span * 0.2)
		6:
			_throat(data, 0, span * 0.94, 58 if strike else 37)
			_tone(data, 0, span, 0.94, 112, 31, 0.018)
			_tone(data, 0, span, 0.48, 221, 66, 0.029)
			for at: float in [0.0, 0.17, 0.24]:
				_noise(data, at * span, 0.48, 1.6, 95, 1190, 0.008, 37)
				_tone(data, at * span, 0.41, 0.42, 460, 103)
		7:
			_noise(data, 0, span, 1.92, 130, 1890, 0.031, 19)
			_throat(data, span * 0.06, span * 0.92, 84 if strike else 43)
			_tone(data, 0, span, 0.83, 137, 27, 0.017)
			for hz: float in [326.0, 338.0, 481.0]:
				_tone(data, 0, span, 0.31, hz, hz * 2.18, span * 0.14)
			for i in 6:
				var at := span * (0.013 + 0.014 * i * i)
				_noise(data, at, 0.091, 0.98, 1170, 5100)
				_tone(data, at, 0.123, 0.39, 1140 - 57 * i, 362)
	if strike:
		_noise(data, 0, 0.12, 0.54, 200, 1900)
		_tone(data, 0, 0.29, 0.38, 127, 48)
	else:
		var echo := roundi(RATE * 0.39)
		for i in range(echo, data.size()):
			data[i] += data[i - echo] * 0.24
	return _normalized(data)

func _normalized(data: PackedFloat32Array) -> AudioStreamWAV:
	var peak := 0.0
	for value in data:
		peak = maxf(peak, absf(value))
	return _wav(data, RATE, 0.86 / peak)

func _latch(data: PackedFloat32Array, at: float, gain: float) -> void:
	_noise(data, at, 0.031, gain, 710, 8700, 0.0004)
	_tone(data, at, 0.079, gain * 0.28, 840, 528)
	_noise(data, at + 0.014, 0.051, gain * 0.68, 370, 4600, 0.0006)
	_tone(data, at + 0.014, 0.17, gain * 0.12, 2360, 2321)

func _report(data: PackedFloat32Array, precision: bool) -> void:
	var decay := 1.21 if precision else 0.66
	data.resize(roundi(RATE * decay))
	_noise(data, 0, 0.024, 1.6, 750, 9700, 0.0002)
	_noise(data, 0.001, 0.097, 2.3, 170, 3210, 0.0007)
	_tone(data, 0.002, decay * 0.29, 1.02, 118 if precision else 152, 46, 0.0009)
	_tone(data, 0.019, decay * 0.51, 0.43, 83, 39, 0.012)
	_noise(data, 0.003, decay * 0.37, 3.4, 54, 620)
	_noise(data, 0.026, decay * 0.94, 1.21, 71, 1060, 0.014)
	_latch(data, 0.34 if precision else 0.061, 0.45)
	for delay: float in [0.015, 0.037, 0.079, 0.143]:
		var tap := roundi(RATE * delay)
		var reflection := 0.0
		var gain := 0.32 - delay
		for i in range(tap, data.size()):
			reflection += 0.41 * (data[i - tap] - reflection)
			data[i] += reflection * gain
	for i in data.size():
		data[i] = tanh(data[i] * 1.36)

func _throat(data: PackedFloat32Array, at: float, length: float, pitch: float) -> void:
	var offset := roundi(RATE * at)
	var count := roundi(RATE * length)
	var phase := 0.0
	var low := 0.0
	var low_prev := 0.0
	var high := 0.0
	var high_prev := 0.0
	var pulse := 1.0
	for i in count:
		var t := float(i) / count
		var breath := _rng.randf_range(-1, 1)
		var shape := sin(PI * pow(t, 0.61))
		phase += pitch / RATE * (0.78 + shape * 0.45 + 0.064 * sin(t * 37) + 0.12 * breath)
		var excitation := 0.087 * breath
		if phase >= 1.0:
			phase -= 1.0
			pulse = 1.57 - pulse
			excitation += pulse + 0.24 * breath
		var mouth := 2.0 * 0.982 * cos(TAU * (338 + shape * 234) / RATE)
		var next := excitation + mouth * low - 0.982 * 0.982 * low_prev
		low_prev = low
		low = next
		next = excitation + 1.849 * high - 0.934 * high_prev
		high_prev = high
		high = next
		data[offset + i] += (low * 0.061 + high * 0.10) * shape * (1.0 + 0.18 * sin(t * 53))
	_noise(data, at, length, 0.72, 80, 980, 0.072, pitch * 0.46)

func _air(wind: bool) -> AudioStreamWAV:
	var rate := RATE / 2
	var frames := rate * (9 if wind else 7)
	var overlap := rate / 4
	var data := PackedFloat32Array()
	data.resize(frames + overlap)
	var rumble := 0.0
	var hiss := 0.0
	for i in data.size():
		var t := TAU * i / rate
		var noise := _rng.randf_range(-1, 1)
		rumble += 0.066 * (noise - rumble)
		hiss += 0.63 * (noise - hiss)
		var swell := 0.78 + 0.21 * sin(t * 0.14)
		var drone := 0.116 * sin(43.6 * t) + 0.067 * sin(44.1 * t) + 0.061 * sin(87.2 * t)
		if wind:
			var gust := 0.58 + 0.23 * sin(t * 0.206) + 0.17 * sin(t * 0.59)
			var grass := (hiss - rumble) * (0.17 + 0.044 * sin(t * 5.2) + 0.037 * sin(t * 8.6))
			data[i] = drone * swell + rumble * gust + grass * gust * gust + 0.046 * sin(131 * t + 3 * sin(t * 0.39)) * gust
		else:
			var hum := 0.064 * sin(50 * t) + 0.04 * sin(99.7 * t) + 0.017 * sin(149 * t)
			var fan := (0.62 * rumble + 0.074 * hiss) * (0.85 + 0.13 * sin(t * 0.31) + 0.14 * sin(t * 12.6))
			data[i] = drone * swell + fan + hum
	return _loop(data, rate, frames)

func _loop(data: PackedFloat32Array, rate: int, frames: int) -> AudioStreamWAV:
	var overlap := data.size() - frames
	for i in overlap:
		data[i] = lerpf(data[frames + i], data[i], float(i) / overlap)
	data.resize(frames)
	var stream := _wav(data, rate)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = frames
	return stream
