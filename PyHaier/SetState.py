from .frames import build_frame, temperature_byte


def SetState(current, new, temperature=None):
    try:
        if new in ('on', 'off'):
            frame = build_frame(current, 0x01)
            frame[0] = ((frame[0] | 1) if new == 'on' else (frame[0] & ~1))
        else:
            states = {'C': 0x03, 'H': 0x05, 'T': 0x87, 'CT': 0x83, 'HT': 0x85}
            if new not in states:
                return -1
            frame = build_frame(current, 0x86)
            frame[0] = (frame[0] & ~0x87) | states[new]
            if temperature is not None:
                frame[1] = (temperature_byte(temperature) << 8) | (frame[1] & 0xFF)
        return frame
    except (ValueError, TypeError, IndexError, OverflowError):
        return 'ERROR'
