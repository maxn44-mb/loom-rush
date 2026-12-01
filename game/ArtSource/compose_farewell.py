"""A returning spark: the first glass interval from The Last Window, answered by a felted string."""
from compose import Tape, OUTPUT
from compose_castle import swell

if __name__ == "__main__":
    tape = Tape(2.74)
    swell(tape, 0.00, 50, .11, -.25, 1.58)
    tape.tone(.08, 1.13, 69, "glass", .24, -.36)
    tape.tone(.18, 1.22, 57, "pluck", .16, .19)
    tape.tone(.65, 1.35, 72, "glass", .19, .24)
    swell(tape, .56, 65, .07, -.12, 1.56)
    tape.tone(1.28, 1.34, 74, "glass", .17, .05)
    tape.tone(1.55, 1.10, 81, "glass", .045, -.42)
    tape.save(OUTPUT / "returning-spark.wav", .52, True)
