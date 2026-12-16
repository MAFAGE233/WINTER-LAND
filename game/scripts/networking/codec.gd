extends RefCounted
# 18 байтов на участника. Сантиметры и десятые доли м/с.
const SIZE := 18

static func encode(id: int,p: Vector3,v: Vector3,flags: int,yaw: float,team: int,freeze: int,points: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(SIZE)
	out.encode_u32(0,id)
	for axis in 3:
		out.encode_s16(4+axis*2,roundi(p[axis]*100))
		out.encode_s8(10+axis,clampi(roundi(v[axis]*10),-127,127))
	out[13] = flags | team<<4
	out.encode_s8(14,roundi(yaw*40))
	out[15] = freeze
	out.encode_u16(16,points)
	return out

static func decode(buf: PackedByteArray, roster: Dictionary) -> Dictionary:
	var players := {}
	for i in range(0,buf.size(),SIZE):
		var id := buf.decode_u32(i)
		var who: Array = roster.get(id,["…","orange","",0])
		var p := Vector3.ZERO
		var v := Vector3.ZERO
		for axis in 3:
			p[axis] = buf.decode_s16(i+4+axis*2)*.01
			v[axis] = buf.decode_s8(i+10+axis)*.1
		players[id] = [p,v,buf[i+13]&15,buf.decode_s8(i+14)*.025,who[0],buf[i+13]>>4,buf[i+15],buf.decode_u16(i+16),who[1],who[2],who[3]]
	return players
