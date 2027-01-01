extends AudioStreamPlayer


func _ready() -> void:
    # A whole number of cycles keeps the temporary two-tone loop seamless.
    var sound := AudioStreamWAV.new()
    sound.mix_rate = 22050
    sound.format = AudioStreamWAV.FORMAT_16_BITS
    sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
    sound.loop_end = 2205
    var samples := PackedByteArray()
    samples.resize(sound.loop_end * 2)
    for i in sound.loop_end:
        var phase := TAU * i / sound.mix_rate
        samples.encode_s16(i * 2, int(3500 * (sin(380 * phase) + sin(480 * phase))))
    sound.data = samples
    stream = sound
