#!/usr/bin/python3
"""Force built-in output to 48000 Hz so the CS35L41 amps accept the HDA stream.
Idempotent: only writes when the device/stream is not already 48k. Safe to run often."""
import ctypes, sys, time
def fcc(s): return int.from_bytes(s.encode(), 'big')
class Addr(ctypes.Structure):
    _fields_=[('mSelector',ctypes.c_uint32),('mScope',ctypes.c_uint32),('mElement',ctypes.c_uint32)]
class ASBD(ctypes.Structure):
    _fields_=[('mSampleRate',ctypes.c_double),('mFormatID',ctypes.c_uint32),('mFormatFlags',ctypes.c_uint32),
              ('mBytesPerPacket',ctypes.c_uint32),('mFramesPerPacket',ctypes.c_uint32),('mBytesPerFrame',ctypes.c_uint32),
              ('mChannelsPerFrame',ctypes.c_uint32),('mBitsPerChannel',ctypes.c_uint32),('mReserved',ctypes.c_uint32)]
ca=ctypes.CDLL('/System/Library/Frameworks/CoreAudio.framework/CoreAudio')
ca.AudioObjectGetPropertyData.argtypes=[ctypes.c_uint32,ctypes.POINTER(Addr),ctypes.c_uint32,ctypes.c_void_p,ctypes.POINTER(ctypes.c_uint32),ctypes.c_void_p]
ca.AudioObjectGetPropertyData.restype=ctypes.c_int32
ca.AudioObjectGetPropertyDataSize.argtypes=[ctypes.c_uint32,ctypes.POINTER(Addr),ctypes.c_uint32,ctypes.c_void_p,ctypes.POINTER(ctypes.c_uint32)]
ca.AudioObjectGetPropertyDataSize.restype=ctypes.c_int32
ca.AudioObjectSetPropertyData.argtypes=[ctypes.c_uint32,ctypes.POINTER(Addr),ctypes.c_uint32,ctypes.c_void_p,ctypes.c_uint32,ctypes.c_void_p]
ca.AudioObjectSetPropertyData.restype=ctypes.c_int32
def A(sel,scope='glob',el=0): return Addr(fcc(sel),fcc(scope),el)
SYS=1; TARGET=48000.0
def main():
    a=A('dOut'); sz=ctypes.c_uint32(4); dev=ctypes.c_uint32(0)
    if ca.AudioObjectGetPropertyData(SYS,ctypes.byref(a),0,None,ctypes.byref(sz),ctypes.byref(dev))!=0:
        print("no default output"); return 0
    d=dev.value
    a=A('nsrt'); sz=ctypes.c_uint32(8); r=ctypes.c_double(0)
    ca.AudioObjectGetPropertyData(d,ctypes.byref(a),0,None,ctypes.byref(sz),ctypes.byref(r))
    changed=False
    # streams
    a=A('stm#','outp'); sz=ctypes.c_uint32(0)
    if ca.AudioObjectGetPropertyDataSize(d,ctypes.byref(a),0,None,ctypes.byref(sz))!=0 or sz.value==0:
        print("no output streams"); return 0
    n=sz.value//4; buf=(ctypes.c_uint32*n)()
    ca.AudioObjectGetPropertyData(d,ctypes.byref(a),0,None,ctypes.byref(sz),buf)
    for sid in list(buf):
        a=A('pfta'); s2=ctypes.c_uint32(0)
        if ca.AudioObjectGetPropertyDataSize(sid,ctypes.byref(a),0,None,ctypes.byref(s2))!=0 or s2.value==0: continue
        cnt=s2.value//ctypes.sizeof(ASBD); arr=(ASBD*cnt)(); s3=ctypes.c_uint32(s2.value)
        if ca.AudioObjectGetPropertyData(sid,ctypes.byref(a),0,None,ctypes.byref(s3),arr)!=0: continue
        fmts=list(arr)
        # current physical format
        a=A('pft '); cur=ASBD(); s4=ctypes.c_uint32(ctypes.sizeof(ASBD))
        ca.AudioObjectGetPropertyData(sid,ctypes.byref(a),0,None,ctypes.byref(s4),ctypes.byref(cur))
        if abs(cur.mSampleRate-TARGET)<1: continue
        cands=[f for f in fmts if abs(f.mSampleRate-TARGET)<1 and f.mChannelsPerFrame==2 and f.mFormatID==1819304813]
        prio={24:0,32:1,20:2,16:3}
        cands.sort(key=lambda f: prio.get(f.mBitsPerChannel,9))
        if cands:
            a=A('pft ')
            st=ca.AudioObjectSetPropertyData(sid,ctypes.byref(a),0,None,ctypes.c_int32(ctypes.sizeof(ASBD)),ctypes.byref(cands[0]))
            if st==0: changed=True; print("set stream %d -> 48000/%dbit"%(sid,cands[0].mBitsPerChannel))
    if abs(r.value-TARGET)>1:
        a=A('nsrt'); v=ctypes.c_double(TARGET)
        if ca.AudioObjectSetPropertyData(d,ctypes.byref(a),0,None,8,ctypes.byref(v))==0:
            changed=True; print("set nominal -> 48000")
    if not changed: print("already 48000 (dev %d)"%d)
    return 0
sys.exit(main())
