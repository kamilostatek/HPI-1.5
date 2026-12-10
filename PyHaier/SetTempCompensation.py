from .frames import build_frame


def SetTempCompensation(current, newcompe):
    """Legacy API: int means half-degree steps, float means degrees Celsius."""
    try:
        frame = build_frame(current, operation_a=0x08)
        steps = newcompe if type(newcompe) is int else round(float(newcompe) * 2)
        # Preserve legacy CH compensation range.
        raw = max(0, min(255, 30 + steps))
        frame[1] = (frame[1] & 0xFF00) | raw
        return frame
    except (ValueError, TypeError, IndexError, OverflowError):
        return 'ERROR'
