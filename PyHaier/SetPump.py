from .frames import build_frame, temperature_byte


def SetPump(current, new):
    try:
        frame = build_frame(current, operation_a=0x20)
        frame[0] = (frame[0] & ~0x0020) | (0x20 if int(new) else 0)
        return frame
    except (ValueError, TypeError, IndexError, OverflowError):
        return 'ERROR'
