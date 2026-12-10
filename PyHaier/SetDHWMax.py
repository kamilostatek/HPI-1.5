from .frames import build_frame
import math

# Same supported range as the existing A0B decoder in NanoHPi. The
# particular Haier model/tank may impose a narrower range.
def SetDHWMax(current, new):
    """A0B: operation B 0x01, temperature in R105 low byte (0.5 C)."""
    try:
        value = float(new)
        if not math.isfinite(value) or not 30.0 <= value <= 75.0 or value * 2 != round(value * 2):
            raise ValueError('Invalid A0B temperature')
        frame = build_frame(current, operation_b=0x01)
        frame[4] = (frame[4] & 0xFF00) | int(value * 2)
        return frame
    except (ValueError, TypeError, IndexError, OverflowError):
        return 'ERROR'
