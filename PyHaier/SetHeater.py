from .frames import build_frame, temperature_byte


def SetHeater(current, new):
    try:
        frame = build_frame(current, operation_a=0x10)
        frame[0] = (frame[0] & ~0x0008) | (0x08 if int(new) else 0)
        return frame
    except (ValueError, TypeError, IndexError, OverflowError):
        return 'ERROR'
