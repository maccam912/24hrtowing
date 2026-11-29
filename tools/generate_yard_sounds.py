"""Render Brandt's service-window fixture."""
from generate_recovery_sounds import bake, sine


def tubes(t, low, band, bright):
    # A pair of 60 Hz magnetic ballasts behind the service-window diffuser.
    mains = sine(120, t) + .52*sine(240, t) + .18*sine(360, t)
    cover = sine(480, t) + .24*sine(960, t)
    return .23*mains + .062*(.89+.11*sine(.5,t))*cover + .09*band + .015*bright


if __name__ == "__main__":
    bake("office_tubes", tubes, 8., True, 241)
