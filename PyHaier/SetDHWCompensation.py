from .frames import build_frame


def SetDHWCompensation(current, newcompe):
    """Legacy API: int means half-degree steps, float means degrees Celsius."""
    try:
        frame = build_frame(current, operation_b=0x04)
        steps = newcompe if type(newcompe) is int else round(float(newcompe) * 2)
        steps = max(-30, min(30, steps))
        raw = max(0, min(255, 30 + steps))
        frame[5] = (frame[5] & 0xFF00) | raw
        return frame
    except (ValueError, TypeError, IndexError, OverflowError):
        return 'ERROR'
