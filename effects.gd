extends Node
## Short synthesized weapon and impact effects, cached once per battle.
var bank: Array[AudioStreamPlayer] = []

func _ready():
	var rng := RandomNumberGenerator.new()
	rng.seed = 813
	for kind in 6:
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = 22050
		var samples := PackedByteArray()
		var duration: float = [0.11,0.14,0.44,0.27,0.58,0.21][kind]
		var count := int(duration*stream.mix_rate)
		samples.resize(count*2)
		var noise := 0.0
		var phase := 0.0
		for i in count:
			var t := float(i)/count
			noise = lerpf(noise,rng.randf_range(-1,1),[0.3,0.85,0.26,0.18,0.14,0.23][kind])
			var freq: float = [720,143,80,220,74,430][kind]
			phase += TAU*freq*(1.0-0.78*t)/stream.mix_rate
			var value := lerpf(sin(phase),noise*2,[0.05,0.85,0.9,0.33,0.84,0.14][kind])
			value *= minf(1.0,i/24.0)*pow(1.0-t,2)
			samples.encode_s16(i*2,int(clampf(value,-1,1)*29500))
		stream.data = samples
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.volume_db = [-20,-14,-9,-12,-8,-17][kind]
		player.max_polyphony = 4
		add_child(player)
		bank.append(player)

func play(kind: int):
	bank[kind].pitch_scale = randf_range(0.96,1.04)
	bank[kind].play()

