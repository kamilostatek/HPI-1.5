def GetFanRpm(payload):
    """
    Thanks to Daniel Mentel
    Function for displaying Fans rpms, return as array
    payload - register from 241 to 261
    Experimental scale: 25 rpm per raw byte (previously 5).
    Based on AU082FYCRA field observations; pending service-display validation.
    :return:
    """
    if len(payload) == 22:
        fanrpm=[]
        fan1 = divmod(int(hex(payload[3]), 16), 256)[1]*25.0
        fan2 = divmod(int(hex(payload[4]), 16), 256)[0]*25.0
        fanrpm.append(fan1)
        fanrpm.append(fan2)
        return fanrpm
    else:
        return "Bad payload length"
