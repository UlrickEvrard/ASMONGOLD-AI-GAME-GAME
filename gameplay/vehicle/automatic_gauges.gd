extends RefCounted

# Display only. The drivetrain never applies forces to the chassis.
const IDLE := 800.0
const REDLINE := 7800.0
const RPM_PER_KMH := [0.0, 76.0, 39.0, 23.0]
const REVERSE_RPM_PER_KMH := 84.0

var gear := 1
var rpm := IDLE
var _shift_left := 0.0


func advance(delta: float, forward_kmh: float, pedal: float) -> void:
    var speed := absf(forward_kmh)
    var throttle := maxf(pedal, 0.0)
    var previous := gear
    _shift_left = maxf(0.0, _shift_left - delta)
    # Brake first. A slide or roll backwards alone must not select reverse.
    if gear == -1:
        if forward_kmh > 1.0 or (forward_kmh >= -0.5 and pedal >= 0.0):
            gear = 1
    elif forward_kmh <= 0.5 and pedal < -0.05:
        gear = -1
    elif speed < 5.0:
        gear = 1
    elif _shift_left <= 0.0:
        # Light throttle shifts early. Separate downshift points avoid hunting.
        if gear == 1 and pedal > 0.0 and speed >= lerpf(36.0, 76.0, throttle):
            gear = 2
        elif gear == 2:
            if pedal > 0.0 and speed >= lerpf(78.0, 152.0, throttle):
                gear = 3
            elif speed < lerpf(25.0, 60.0, throttle):
                gear = 1
        elif gear == 3 and speed < lerpf(60.0, 122.0, throttle):
            gear = 2
    if gear != previous:
        _shift_left = 0.32

    var ratio: float = REVERSE_RPM_PER_KMH if gear < 0 else RPM_PER_KMH[gear]
    var load := maxf(-pedal, 0.0) if gear < 0 else throttle
    var target := clampf(470.0 + speed * ratio + load * 510.0, IDLE, REDLINE)
    rpm = lerpf(rpm, target, 1.0 - exp(-12.0 * delta))
