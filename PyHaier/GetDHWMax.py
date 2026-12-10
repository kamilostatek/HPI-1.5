from .frames import valid_words


def GetDHWMax(current):
    """A0B: R105 low byte, half degrees Celsius."""
    if valid_words(current, 6):
        return (current[4] & 0xFF) / 2.0
    return None
