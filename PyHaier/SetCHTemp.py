from .frames import build_frame, temperature_byte


def SetCHTemp(current, new):
    try:
        frame = build_frame(current, operation_a=0x04)
        frame[1] = (frame[1] & ~0xFF00) | (temperature_byte(new) << 8)
        return frame
    except (ValueError, TypeError, IndexError, OverflowError):
        return 'ERROR'
