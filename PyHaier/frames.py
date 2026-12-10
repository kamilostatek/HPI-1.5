"""R101-R106 write format and operation-specific readback checks.
Operation bytes are commands, not returned status bytes. Preserve legacy
R104 low-nibble masking, as observed in the pilot captures.
"""


def valid_words(words, count):
    return (isinstance(words, (list, tuple)) and len(words) == count and
            all(type(word) is int and 0 <= word <= 0xFFFF for word in words))


def build_frame(current, operation_a=0, operation_b=0):
    if not valid_words(current, 6):
        raise ValueError('Invalid R101 block')
    frame = list(current)
    frame[0] = (operation_a << 8) | (frame[0] & 0xFF)
    frame[3] &= 0x000F
    frame[4] = (operation_b << 8) | (frame[4] & 0xFF)
    return frame


def temperature_byte(value):
    raw = int(round(float(value) * 2))
    if not 0 <= raw <= 255:
        raise ValueError('Invalid temperature')
    return raw


def operation_fields(frame):
    """Return (word index, data mask) for each affected field."""
    if valid_words(frame, 1) and frame[0] in (0x100, 0x101, 0x102):
        return ((0, 0xFFFF),)
    if not valid_words(frame, 6):
        raise ValueError('Invalid command')
    a, b = frame[0] >> 8, frame[4] >> 8
    if a and b:
        raise ValueError('Combined operations not supported')
    fields_a = {0x01: ((0, 0x01),), 0x04: ((1, 0xFF00),),
                0x08: ((1, 0x00FF),), 0x10: ((0, 0x08),),
                0x20: ((0, 0x20),), 0x86: ((0, 0x87), (1, 0xFF00))}
    fields_b = {0x01: ((4, 0x00FF),), 0x02: ((5, 0xFF00),),
                0x04: ((5, 0x00FF),)}
    if a in fields_a and not b:
        return fields_a[a]
    if b in fields_b and not a:
        return fields_b[b]
    raise ValueError('Unknown operation')


def matches_readback(frame, received):
    if not valid_words(received, len(frame)):
        return False
    try:
        if len(frame) == 1:
            operation_fields(frame)
            return received[0] == (frame[0] & 0xFF)
        return all((received[i] & mask) == (frame[i] & mask)
                   for i, mask in operation_fields(frame))
    except (ValueError, TypeError, IndexError):
        return False


def rebase_frame(frame, current):
    """Apply only the intended data to the most recent read, not stale data."""
    fields = operation_fields(frame)
    if not valid_words(current, len(frame)):
        raise ValueError('Invalid current block')
    if len(frame) == 1:
        return list(frame)
    result = build_frame(current, frame[0] >> 8, frame[4] >> 8)
    for i, mask in fields:
        result[i] = (result[i] & ~mask) | (frame[i] & mask)
    return result


def ch_mode(current):
    """Selected water-temperature bank; Tank-only is ambiguous (both bits)."""
    if not valid_words(current, 6):
        return None
    mode = current[0] & 0x06
    return {0x04: 'H', 0x02: 'C'}.get(mode)
