from .frames import build_frame, temperature_byte


def SetDHWTemp(current, new):
    try:
        frame = build_frame(current, operation_b=0x02)
        frame[5] = (frame[5] & ~0xFF00) | (temperature_byte(new) << 8)
        return frame
    except (ValueError, TypeError, IndexError, OverflowError):
        return 'ERROR'
