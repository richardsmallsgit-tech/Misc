local unpack = table.unpack or unpack
local function move(a, first, last, dest, out)
	out = out or a
	if dest > first and out == a then
		for i = last, first, -1 do
			out[dest + i - first] = a[i]
		end
	else
		for i = first, last do
			out[dest + i - first] = a[i]
		end
	end
	return out
end
local function clear(t)
	for k in pairs(t) do
		t[k] = nil
	end
end
local function clone(t)
	local r = {}
	for k, v in pairs(t) do
		r[k] = v
	end
	return r
end
local function create(n, value)
	local t = {}
	if value ~= nil then
		for i = 1, n do
			t[i] = value
		end
	end
	return t
end
local bit32 = bit32
if not bit32 then
	local function norm(x)
		return math.floor(x) % 4294967296
	end
	local function bitop(a, b, mode)
		a, b = norm(a), norm(b)
		local r, p = 0, 1
		for _ = 1, 32 do
			local x, y = a % 2, b % 2
			if (mode == "xor" and x ~= y) or (mode == "and" and x == 1 and y == 1) then
				r = r + p
			end
			a = math.floor(a / 2)
			b = math.floor(b / 2)
			p = p * 2
		end
		return r
	end
	bit32 = {}
	function bit32.band(a, b, ...)
		local r = bitop(a, b, "and")
		for i = 1, select("#", ...) do
			r = bitop(r, select(i, ...), "and")
		end
		return r
	end
	function bit32.bxor(a, b, ...)
		local r = bitop(a, b, "xor")
		for i = 1, select("#", ...) do
			r = bitop(r, select(i, ...), "xor")
		end
		return r
	end
	function bit32.lshift(x, n)
		return (norm(x) * 2 ^ n) % 4294967296
	end
	function bit32.rshift(x, n)
		return math.floor(norm(x) / 2 ^ n)
	end
end
local AES = {}
do
	local s_box = {
		99,
		124,
		119,
		123,
		242,
		107,
		111,
		197,
		48,
		1,
		103,
		43,
		254,
		215,
		171,
		118,
		202,
		130,
		201,
		125,
		250,
		89,
		71,
		240,
		173,
		212,
		162,
		175,
		156,
		164,
		114,
		192,
		183,
		253,
		147,
		38,
		54,
		63,
		247,
		204,
		52,
		165,
		229,
		241,
		113,
		216,
		49,
		21,
		4,
		199,
		35,
		195,
		24,
		150,
		5,
		154,
		7,
		18,
		128,
		226,
		235,
		39,
		178,
		117,
		9,
		131,
		44,
		26,
		27,
		110,
		90,
		160,
		82,
		59,
		214,
		179,
		41,
		227,
		47,
		132,
		83,
		209,
		0,
		237,
		32,
		252,
		177,
		91,
		106,
		203,
		190,
		57,
		74,
		76,
		88,
		207,
		208,
		239,
		170,
		251,
		67,
		77,
		51,
		133,
		69,
		249,
		2,
		127,
		80,
		60,
		159,
		168,
		81,
		163,
		64,
		143,
		146,
		157,
		56,
		245,
		188,
		182,
		218,
		33,
		16,
		255,
		243,
		210,
		205,
		12,
		19,
		236,
		95,
		151,
		68,
		23,
		196,
		167,
		126,
		61,
		100,
		93,
		25,
		115,
		96,
		129,
		79,
		220,
		34,
		42,
		144,
		136,
		70,
		238,
		184,
		20,
		222,
		94,
		11,
		219,
		224,
		50,
		58,
		10,
		73,
		6,
		36,
		92,
		194,
		211,
		172,
		98,
		145,
		149,
		228,
		121,
		231,
		200,
		55,
		109,
		141,
		213,
		78,
		169,
		108,
		86,
		244,
		234,
		101,
		122,
		174,
		8,
		186,
		120,
		37,
		46,
		28,
		166,
		180,
		198,
		232,
		221,
		116,
		31,
		75,
		189,
		139,
		138,
		112,
		62,
		181,
		102,
		72,
		3,
		246,
		14,
		97,
		53,
		87,
		185,
		134,
		193,
		29,
		158,
		225,
		248,
		152,
		17,
		105,
		217,
		142,
		148,
		155,
		30,
		135,
		233,
		206,
		85,
		40,
		223,
		140,
		161,
		137,
		13,
		191,
		230,
		66,
		104,
		65,
		153,
		45,
		15,
		176,
		84,
		187,
		22,
	}
	local inv_s_box = {
		82,
		9,
		106,
		213,
		48,
		54,
		165,
		56,
		191,
		64,
		163,
		158,
		129,
		243,
		215,
		251,
		124,
		227,
		57,
		130,
		155,
		47,
		255,
		135,
		52,
		142,
		67,
		68,
		196,
		222,
		233,
		203,
		84,
		123,
		148,
		50,
		166,
		194,
		35,
		61,
		238,
		76,
		149,
		11,
		66,
		250,
		195,
		78,
		8,
		46,
		161,
		102,
		40,
		217,
		36,
		178,
		118,
		91,
		162,
		73,
		109,
		139,
		209,
		37,
		114,
		248,
		246,
		100,
		134,
		104,
		152,
		22,
		212,
		164,
		92,
		204,
		93,
		101,
		182,
		146,
		108,
		112,
		72,
		80,
		253,
		237,
		185,
		218,
		94,
		21,
		70,
		87,
		167,
		141,
		157,
		132,
		144,
		216,
		171,
		0,
		140,
		188,
		211,
		10,
		247,
		228,
		88,
		5,
		184,
		179,
		69,
		6,
		208,
		44,
		30,
		143,
		202,
		63,
		15,
		2,
		193,
		175,
		189,
		3,
		1,
		19,
		138,
		107,
		58,
		145,
		17,
		65,
		79,
		103,
		220,
		234,
		151,
		242,
		207,
		206,
		240,
		180,
		230,
		115,
		150,
		172,
		116,
		34,
		231,
		173,
		53,
		133,
		226,
		249,
		55,
		232,
		28,
		117,
		223,
		110,
		71,
		241,
		26,
		113,
		29,
		41,
		197,
		137,
		111,
		183,
		98,
		14,
		170,
		24,
		190,
		27,
		252,
		86,
		62,
		75,
		198,
		210,
		121,
		32,
		154,
		219,
		192,
		254,
		120,
		205,
		90,
		244,
		31,
		221,
		168,
		51,
		136,
		7,
		199,
		49,
		177,
		18,
		16,
		89,
		39,
		128,
		236,
		95,
		96,
		81,
		127,
		169,
		25,
		181,
		74,
		13,
		45,
		229,
		122,
		159,
		147,
		201,
		156,
		239,
		160,
		224,
		59,
		77,
		174,
		42,
		245,
		176,
		200,
		235,
		187,
		60,
		131,
		83,
		153,
		97,
		23,
		43,
		4,
		126,
		186,
		119,
		214,
		38,
		225,
		105,
		20,
		99,
		85,
		33,
		12,
		125,
	}
	local rcon = {
		0,
		1,
		2,
		4,
		8,
		16,
		32,
		64,
		128,
		27,
		54,
		108,
		216,
		171,
		77,
		154,
		47,
		94,
		188,
		99,
		198,
		151,
		53,
		106,
		212,
		179,
		125,
		250,
		239,
		197,
		145,
		57,
	}
	local function xtime(x)
		local i = bit32.lshift(x, 1)
		return (bit32.band(x, 128) == 0) and (i % 256) or (bit32.bxor(i, 27) % 256)
	end
	local function subBytes(s, inv)
		inv = inv and inv_s_box or s_box
		for i = 1, 4 do
			for j = 1, 4 do
				s[i][j] = inv[s[i][j] + 1]
			end
		end
	end
	local function shiftRows(s, inv)
		s[1][3], s[2][3], s[3][3], s[4][3] = s[3][3], s[4][3], s[1][3], s[2][3]
		if inv then
			s[1][2], s[2][2], s[3][2], s[4][2] = s[4][2], s[1][2], s[2][2], s[3][2]
			s[1][4], s[2][4], s[3][4], s[4][4] = s[2][4], s[3][4], s[4][4], s[1][4]
		else
			s[1][2], s[2][2], s[3][2], s[4][2] = s[2][2], s[3][2], s[4][2], s[1][2]
			s[1][4], s[2][4], s[3][4], s[4][4] = s[4][4], s[1][4], s[2][4], s[3][4]
		end
	end
	local function addRoundKey(s, k)
		for i = 1, 4 do
			for j = 1, 4 do
				s[i][j] = bit32.bxor(s[i][j], k[i][j])
			end
		end
	end
	local function mixColumns(s, inv)
		local t, u
		if inv then
			for i = 1, 4 do
				t = xtime(xtime(bit32.bxor(s[i][1], s[i][3])))
				u = xtime(xtime(bit32.bxor(s[i][2], s[i][4])))
				s[i][1], s[i][2] = bit32.bxor(s[i][1], t), bit32.bxor(s[i][2], u)
				s[i][3], s[i][4] = bit32.bxor(s[i][3], t), bit32.bxor(s[i][4], u)
			end
		end
		local i
		for j = 1, 4 do
			i = s[j]
			t, u = bit32.bxor(i[1], i[2], i[3], i[4]), i[1]
			for k = 1, 4 do
				i[k] = bit32.bxor(i[k], t, xtime(bit32.bxor(i[k], i[k + 1] or u)))
			end
		end
	end
	local function bytesToMatrix(t, c, inv)
		if inv then
			move(c[1], 1, 4, 1, t)
			move(c[2], 1, 4, 5, t)
			move(c[3], 1, 4, 9, t)
			move(c[4], 1, 4, 13, t)
		else
			for i = 1, #c / 4 do
				clear(t[i])
				move(c, i * 4 - 3, i * 4, 1, t[i])
			end
		end
		return t
	end
	local function xorBytes(t, a, b)
		clear(t)
		for i = 1, math.min(#a, #b) do
			table.insert(t, bit32.bxor(a[i], b[i]))
		end
		return t
	end
	local function expandKey(key)
		local initial = {}
		for i = 1, #key / 4 do
			initial[i] = {}
		end
		local kc = bytesToMatrix(initial, key)
		local is = #key / 4
		local i, t, w = 2, {}, nil
		while #kc < (#key / 4 + 7) * 4 do
			w = clone(kc[#kc])
			if #kc % is == 0 then
				table.insert(w, table.remove(w, 1))
				for j = 1, 4 do
					w[j] = s_box[w[j] + 1]
				end
				w[1] = bit32.bxor(w[1], rcon[i])
				i = i + 1
			elseif #key == 32 and #kc % is == 4 then
				for j = 1, 4 do
					w[j] = s_box[w[j] + 1]
				end
			end
			clear(t)
			xorBytes(w, move(w, 1, 4, 1, t), kc[#kc - is + 1])
			table.insert(kc, w)
		end
		clear(t)
		for i = 1, #kc / 4 do
			table.insert(t, {})
			move(kc, i * 4 - 3, i * 4, 1, t[#t])
		end
		return t
	end
	local function encryptBlock(key, km, pt, ps, r)
		bytesToMatrix(ps, pt)
		addRoundKey(ps, km[1])
		for i = 2, #key / 4 + 6 do
			subBytes(ps)
			shiftRows(ps)
			mixColumns(ps)
			addRoundKey(ps, km[i])
		end
		subBytes(ps)
		shiftRows(ps)
		addRoundKey(ps, km[#km])
		return bytesToMatrix(r, ps, true)
	end
	local function decryptBlock(key, km, ct, cs, r)
		bytesToMatrix(cs, ct)
		addRoundKey(cs, km[#km])
		shiftRows(cs, true)
		subBytes(cs, true)
		for i = #key / 4 + 6, 2, -1 do
			addRoundKey(cs, km[i])
			mixColumns(cs, true)
			shiftRows(cs, true)
			subBytes(cs, true)
		end
		addRoundKey(cs, km[1])
		return bytesToMatrix(r, cs, true)
	end
	local function to_bytes(a)
		if type(a) == "string" then
			local r = {}
			for i = 1, #a do
				r[i] = a:byte(i)
			end
			return r
		elseif type(a) == "table" then
			for _, i in ipairs(a) do
				assert(
					type(i) == "number" and math.floor(i) == i and 0 <= i and i < 256,
					"Unable to cast value to bytes"
				)
			end
			return a
		else
			error("Unable to cast value to bytes", 0)
		end
	end
	local function to_string(t)
		local parts = {}
		for i = 1, #t, 7997 do
			parts[#parts + 1] = string.char(unpack(t, i, math.min(i + 7996, #t)))
		end
		return table.concat(parts)
	end
	function AES.encrypt_CBC(key, plainText, initVector)
		key = to_bytes(key)
		assert(#key == 16 or #key == 24 or #key == 32, "Key must be either 16, 24 or 32 bytes long")
		plainText = to_bytes(plainText)
		initVector = initVector and to_bytes(initVector) or create(16, 0)
		assert(#initVector == 16, "Initialization vector must be 16 bytes long")
		local km = expandKey(key)
		local b, k, p, s, t = {}, {}, initVector, { {}, {}, {}, {} }, {}
		for i = 1, #plainText, 16 do
			move(plainText, i, i + 15, 1, k)
			move(encryptBlock(key, km, xorBytes(t, k, p), s, p), 1, 16, i, b)
		end
		return b
	end
	function AES.decrypt_CBC(key, cipherText, initVector)
		key = to_bytes(key)
		assert(#key == 16 or #key == 24 or #key == 32, "Key must be either 16, 24 or 32 bytes long")
		cipherText = to_bytes(cipherText)
		assert(#cipherText % 16 == 0, "Input must be a multiple of 16 bytes in length")
		initVector = initVector and to_bytes(initVector) or create(16, 0)
		assert(#initVector == 16, "Initialization vector must be 16 bytes long")
		local km = expandKey(key)
		local b, k, p, s, t = {}, {}, initVector, { {}, {}, {}, {} }, {}
		for i = 1, #cipherText, 16 do
			move(cipherText, i, i + 15, 1, k)
			move(xorBytes(k, decryptBlock(key, km, k, s, t), p), 1, 16, i, b)
			move(cipherText, i, i + 15, 1, p)
		end
		return b
	end
	AES.to_string = to_string
	AES.to_bytes = to_bytes
end
local b64_alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local b64_lookup = {}
for i = 1, #b64_alphabet do
	b64_lookup[b64_alphabet:byte(i)] = i - 1
end
function base64encode(data)
	assert(type(data) == "string", "base64encode expects a string")
	local out = {}
	for i = 1, #data, 3 do
		local a, b, c = data:byte(i, i + 2)
		local n = a * 65536 + (b or 0) * 256 + (c or 0)
		out[#out + 1] = b64_alphabet:sub(math.floor(n / 262144) % 64 + 1, math.floor(n / 262144) % 64 + 1)
		out[#out + 1] = b64_alphabet:sub(math.floor(n / 4096) % 64 + 1, math.floor(n / 4096) % 64 + 1)
		out[#out + 1] = b and b64_alphabet:sub(math.floor(n / 64) % 64 + 1, math.floor(n / 64) % 64 + 1) or "="
		out[#out + 1] = c and b64_alphabet:sub(n % 64 + 1, n % 64 + 1) or "="
	end
	return table.concat(out)
end
function base64decode(data)
	assert(type(data) == "string", "base64decode expects a string")
	assert(#data % 4 == 0, "invalid base64 length")
	local out = {}
	for i = 1, #data, 4 do
		local a, b, c, d = data:byte(i, i + 3)
		local x, y = b64_lookup[a], b64_lookup[b]
		local z, w = c == 61 and 0 or b64_lookup[c], d == 61 and 0 or b64_lookup[d]
		assert(x and y and z and w, "invalid base64 character")
		assert(not (c == 61 and d ~= 61), "invalid base64 padding")
		assert(d ~= 61 or i == #data - 3, "invalid base64 padding position")
		local n = x * 262144 + y * 4096 + z * 64 + w
		out[#out + 1] = string.char(math.floor(n / 65536) % 256)
		if c ~= 61 then
			out[#out + 1] = string.char(math.floor(n / 256) % 256)
		end
		if d ~= 61 then
			out[#out + 1] = string.char(n % 256)
		end
	end
	return table.concat(out)
end
crypt = {}
crypt.base64encode = base64encode
crypt.base64decode = base64decode
crypt.base64 = {
	encode = base64encode,
	decode = base64decode,
}
base64 = {
	encode = base64encode,
	decode = base64decode,
}
base64_encode = base64encode
base64_decode = base64decode
crypt.base64_encode = base64encode
crypt.base64_decode = base64decode
crypt.generatekey = function(len)
	len = len or 32
	local bytes = create(len)
	for i = 1, len do
		bytes[i] = math.random(0, 255)
	end
	return base64encode(string.char(unpack(bytes, 1, len)))
end
crypt.generatebytes = function(size)
	assert(
		type(size) == "number",
		"invalid argument #1 to 'crypt.generatebytes' (number expected, got " .. type(size) .. ")",
		2
	)
	return base64encode(crypt.random(size))
end
local random_charset
do
	local chars = {}
	for ascii = 33, 57 do
		chars[#chars + 1] = string.char(ascii)
	end
	for ascii = 65, 90 do
		chars[#chars + 1] = string.char(ascii)
	end
	for ascii = 97, 122 do
		chars[#chars + 1] = string.char(ascii)
	end
	random_charset = chars
end
crypt.random = function(size)
	size = tonumber(size) or error("Expected number within range (0, 1024), got: " .. tostring(size), 0)
	if size > 1024 or size < 0 then
		error("Expected number within range (0, 1024), got: " .. tostring(size), 0)
	end
	local randomString = create(size)
	for i = 1, size do
		randomString[i] = random_charset[math.random(1, #random_charset)]
	end
	return table.concat(randomString)
end
crypt.encrypt = function(data, key, initVector, mode)
	mode = mode or "CBC"
	if mode ~= "CBC" then
		error("Unsupported crypt.encrypt mode: " .. tostring(mode), 0)
	end
	local keyBytes = AES.to_bytes(base64decode(key))
	assert(#keyBytes == 16 or #keyBytes == 24 or #keyBytes == 32, "Key must be either 16, 24 or 32 bytes long")
	local ivBytes = AES.to_bytes(base64decode(initVector))
	assert(#ivBytes == 16, "Initialization vector must be 16 bytes long")
	local plain = AES.to_bytes(tostring(data))
	local pad = 16 - (#plain % 16)
	for _ = 1, pad do
		plain[#plain + 1] = pad
	end
	local cipher = AES.encrypt_CBC(keyBytes, plain, ivBytes)
	return base64encode(AES.to_string(cipher))
end
crypt.decrypt = function(data, key, initVector, mode)
	mode = mode or "CBC"
	if mode ~= "CBC" then
		error("Unsupported crypt.decrypt mode: " .. tostring(mode), 0)
	end
	local keyBytes = AES.to_bytes(base64decode(key))
	assert(#keyBytes == 16 or #keyBytes == 24 or #keyBytes == 32, "Key must be either 16, 24 or 32 bytes long")
	local ivBytes = AES.to_bytes(base64decode(initVector))
	assert(#ivBytes == 16, "Initialization vector must be 16 bytes long")
	local plain = AES.decrypt_CBC(keyBytes, AES.to_bytes(base64decode(data)), ivBytes)
	local pad = plain[#plain]
	if pad and pad >= 1 and pad <= 16 and #plain >= pad then
		local valid = true
		for i = #plain - pad + 1, #plain do
			if plain[i] ~= pad then
				valid = false
				break
			end
		end
		if valid then
			for _ = 1, pad do
				table.remove(plain)
			end
		end
	end
	return AES.to_string(plain)
end
local compression = (function()
	local zstd = {}
	local assert = assert
	local error = error
	local pairs = pairs
	local string_byte = string.byte
	local string_char = string.char
	local string_find = string.find
	local string_gsub = string.gsub
	local string_sub = string.sub
	local table_concat = table.concat
	local table_sort = table.sort
	local tostring = tostring
	local type = type
	local _pow2 = {}
	local _byte_to_char = {}
	local _reverse_bits_tbl = {}
	local _length_to_dehydrate_code = {}
	local _length_to_dehydrate_extra_bits = {}
	local _length_to_dehydrate_extra_bitlen = {}
	local _dist256_to_dehydrate_code = {}
	local _dist256_to_dehydrate_extra_bits = {}
	local _dist256_to_dehydrate_extra_bitlen = {}
	local _literal_dehydrate_code_to_base_len = {
		3,
		4,
		5,
		6,
		7,
		8,
		9,
		10,
		11,
		13,
		15,
		17,
		19,
		23,
		27,
		31,
		35,
		43,
		51,
		59,
		67,
		83,
		99,
		115,
		131,
		163,
		195,
		227,
		258,
	}
	local _literal_dehydrate_code_to_extra_bitlen = {
		0,
		0,
		0,
		0,
		0,
		0,
		0,
		0,
		1,
		1,
		1,
		1,
		2,
		2,
		2,
		2,
		3,
		3,
		3,
		3,
		4,
		4,
		4,
		4,
		5,
		5,
		5,
		5,
		0,
	}
	local _dist_dehydrate_code_to_base_dist = {
		[0] = 1,
		2,
		3,
		4,
		5,
		7,
		9,
		13,
		17,
		25,
		33,
		49,
		65,
		97,
		129,
		193,
		257,
		385,
		513,
		769,
		1025,
		1537,
		2049,
		3073,
		4097,
		6145,
		8193,
		12289,
		16385,
		24577,
	}
	local _dist_dehydrate_code_to_extra_bitlen = {
		[0] = 0,
		0,
		0,
		0,
		1,
		1,
		2,
		2,
		3,
		3,
		4,
		4,
		5,
		5,
		6,
		6,
		7,
		7,
		8,
		8,
		9,
		9,
		10,
		10,
		11,
		11,
		12,
		12,
		13,
		13,
	}
	local _rle_codes_codec_bitlen_order = {
		16,
		17,
		18,
		0,
		8,
		7,
		9,
		6,
		10,
		5,
		11,
		4,
		12,
		3,
		13,
		2,
		14,
		1,
		15,
	}
	local _fix_block_literal_codec_code
	local _fix_block_literal_codec_to_dehydrate_code
	local _fix_block_literal_codec_bitlen
	local _fix_block_literal_codec_bitlen_count
	local _fix_block_dist_codec_code
	local _fix_block_dist_codec_to_dehydrate_code
	local _fix_block_dist_codec_bitlen
	local _fix_block_dist_codec_bitlen_count
	for i = 0, 255 do
		_byte_to_char[i] = string_char(i)
	end
	do
		local pow = 1
		for i = 0, 32 do
			_pow2[i] = pow
			pow = pow * 2
		end
	end
	for i = 1, 9 do
		_reverse_bits_tbl[i] = {}
		for j = 0, _pow2[i + 1] - 1 do
			local reverse = 0
			local value = j
			for _ = 1, i do
				reverse = reverse - reverse % 2 + (((reverse % 2 == 1) or (value % 2) == 1) and 1 or 0)
				value = (value - value % 2) / 2
				reverse = reverse * 2
			end
			_reverse_bits_tbl[i][j] = (reverse - reverse % 2) / 2
		end
	end
	do
		local a = 18
		local b = 16
		local c = 265
		local bitlen = 1
		for len = 3, 258 do
			if len <= 10 then
				_length_to_dehydrate_code[len] = len + 254
				_length_to_dehydrate_extra_bitlen[len] = 0
			elseif len == 258 then
				_length_to_dehydrate_code[len] = 285
				_length_to_dehydrate_extra_bitlen[len] = 0
			else
				if len > a then
					a = a + b
					b = b * 2
					c = c + 4
					bitlen = bitlen + 1
				end
				local t = len - a - 1 + b / 2
				_length_to_dehydrate_code[len] = (t - (t % (b / 8))) / (b / 8) + c
				_length_to_dehydrate_extra_bitlen[len] = bitlen
				_length_to_dehydrate_extra_bits[len] = t % (b / 8)
			end
		end
	end
	do
		_dist256_to_dehydrate_code[1] = 0
		_dist256_to_dehydrate_code[2] = 1
		_dist256_to_dehydrate_extra_bitlen[1] = 0
		_dist256_to_dehydrate_extra_bitlen[2] = 0
		local a = 3
		local b = 4
		local code = 2
		local bitlen = 0
		for dist = 3, 256 do
			if dist > b then
				a = a * 2
				b = b * 2
				code = code + 2
				bitlen = bitlen + 1
			end
			_dist256_to_dehydrate_code[dist] = (dist <= a) and code or (code + 1)
			_dist256_to_dehydrate_extra_bitlen[dist] = (bitlen < 0) and 0 or bitlen
			if b >= 8 then
				_dist256_to_dehydrate_extra_bits[dist] = (dist - b / 2 - 1) % (b / 4)
			end
		end
	end
	function zstd:Adler32(str)
		if type(str) ~= "string" then
			error(("Usage: zstd:Adler32(str):" .. " 'str' - string expected got '%s'."):format(type(str)), 2)
		end
		local strlen = #str
		local i = 1
		local a = 1
		local b = 0
		while i <= strlen - 15 do
			local x1, x2, x3, x4, x5, x6, x7, x8, x9, x10, x11, x12, x13, x14, x15, x16 = string_byte(str, i, i + 15)
			b = (
				b
				+ 16 * a
				+ 16 * x1
				+ 15 * x2
				+ 14 * x3
				+ 13 * x4
				+ 12 * x5
				+ 11 * x6
				+ 10 * x7
				+ 9 * x8
				+ 8 * x9
				+ 7 * x10
				+ 6 * x11
				+ 5 * x12
				+ 4 * x13
				+ 3 * x14
				+ 2 * x15
				+ x16
			) % 65521
			a = (a + x1 + x2 + x3 + x4 + x5 + x6 + x7 + x8 + x9 + x10 + x11 + x12 + x13 + x14 + x15 + x16) % 65521
			i = i + 16
		end
		while i <= strlen do
			local x = string_byte(str, i, i)
			a = (a + x) % 65521
			b = (b + a) % 65521
			i = i + 1
		end
		return (b * 65536 + a) % 4294967296
	end
	local function IsEqualAdler32(actual, expected)
		return (actual % 4294967296) == (expected % 4294967296)
	end
	function zstd:CreateDictionary(str, strlen, adler32)
		if type(str) ~= "string" then
			error(
				("Usage: zstd:CreateDictionary(str, strlen, adler32):" .. " 'str' - string expected got '%s'."):format(
					type(str)
				),
				2
			)
		end
		if type(strlen) ~= "number" then
			error(
				("Usage: zstd:CreateDictionary(str, strlen, adler32):" .. " 'strlen' - number expected got '%s'."):format(
					type(strlen)
				),
				2
			)
		end
		if type(adler32) ~= "number" then
			error(
				("Usage: zstd:CreateDictionary(str, strlen, adler32):" .. " 'adler32' - number expected got '%s'."):format(
					type(adler32)
				),
				2
			)
		end
		if strlen ~= #str then
			error(
				(
					"Usage: zstd:CreateDictionary(str, strlen, adler32):"
					.. " 'strlen' does not match the actual length of 'str'."
					.. " 'strlen': %u, '#str': %u ."
					.. " Please check if 'str' is modified unintentionally."
				):format(strlen, #str)
			)
		end
		if strlen == 0 then
			error(("Usage: zstd:CreateDictionary(str, strlen, adler32):" .. " 'str' - Empty string is not allowed."), 2)
		end
		if strlen > 32768 then
			error(
				(
					"Usage: zstd:CreateDictionary(str, strlen, adler32):"
					.. " 'str' - string longer than 32768 bytes is not allowed."
					.. " Got %d bytes."
				):format(strlen),
				2
			)
		end
		local actual_adler32 = self:Adler32(str)
		if not IsEqualAdler32(adler32, actual_adler32) then
			error(
				(
					"Usage: zstd:CreateDictionary(str, strlen, adler32):"
					.. " 'adler32' does not match the actual adler32 of 'str'."
					.. " 'adler32': %u, 'Adler32(str)': %u ."
					.. " Please check if 'str' is modified unintentionally."
				):format(adler32, actual_adler32)
			)
		end
		local dictionary = {}
		dictionary.adler32 = adler32
		dictionary.hash_tables = {}
		dictionary.string_table = {}
		dictionary.strlen = strlen
		local string_table = dictionary.string_table
		local hash_tables = dictionary.hash_tables
		string_table[1] = string_byte(str, 1, 1)
		string_table[2] = string_byte(str, 2, 2)
		if strlen >= 3 then
			local i = 1
			local hash = string_table[1] * 256 + string_table[2]
			while i <= strlen - 2 - 3 do
				local x1, x2, x3, x4 = string_byte(str, i + 2, i + 5)
				string_table[i + 2] = x1
				string_table[i + 3] = x2
				string_table[i + 4] = x3
				string_table[i + 5] = x4
				hash = (hash * 256 + x1) % 16777216
				local t = hash_tables[hash]
				if not t then
					t = {}
					hash_tables[hash] = t
				end
				t[#t + 1] = i - strlen
				i = i + 1
				hash = (hash * 256 + x2) % 16777216
				t = hash_tables[hash]
				if not t then
					t = {}
					hash_tables[hash] = t
				end
				t[#t + 1] = i - strlen
				i = i + 1
				hash = (hash * 256 + x3) % 16777216
				t = hash_tables[hash]
				if not t then
					t = {}
					hash_tables[hash] = t
				end
				t[#t + 1] = i - strlen
				i = i + 1
				hash = (hash * 256 + x4) % 16777216
				t = hash_tables[hash]
				if not t then
					t = {}
					hash_tables[hash] = t
				end
				t[#t + 1] = i - strlen
				i = i + 1
			end
			while i <= strlen - 2 do
				local x = string_byte(str, i + 2)
				string_table[i + 2] = x
				hash = (hash * 256 + x) % 16777216
				local t = hash_tables[hash]
				if not t then
					t = {}
					hash_tables[hash] = t
				end
				t[#t + 1] = i - strlen
				i = i + 1
			end
		end
		return dictionary
	end
	local function IsValidDictionary(dictionary)
		if type(dictionary) ~= "table" then
			return false, ("'dictionary' - table expected got '%s'."):format(type(dictionary))
		end
		if
			type(dictionary.adler32) ~= "number"
			or type(dictionary.string_table) ~= "table"
			or type(dictionary.strlen) ~= "number"
			or dictionary.strlen <= 0
			or dictionary.strlen > 32768
			or dictionary.strlen ~= #dictionary.string_table
			or type(dictionary.hash_tables) ~= "table"
		then
			return false, ("'dictionary' - corrupted dictionary."):format(type(dictionary))
		end
		return true, ""
	end
	local _compression_level_configs = {
		[0] = { false, nil, 0, 0, 0 },
		[1] = { false, nil, 4, 8, 4 },
		[2] = { false, nil, 5, 18, 8 },
		[3] = { false, nil, 6, 32, 32 },
		[4] = { true, 4, 4, 16, 16 },
		[5] = { true, 8, 16, 32, 32 },
		[6] = { true, 8, 16, 128, 128 },
		[7] = { true, 8, 32, 128, 256 },
		[8] = { true, 32, 128, 258, 1024 },
		[9] = { true, 32, 258, 258, 4096 },
	}
	local function IsValidArguments(str, check_dictionary, dictionary, check_configs, configs)
		if type(str) ~= "string" then
			return false, ("'str' - string expected got '%s'."):format(type(str))
		end
		if check_dictionary then
			local dict_valid, dict_err = IsValidDictionary(dictionary)
			if not dict_valid then
				return false, dict_err
			end
		end
		if check_configs then
			local type_configs = type(configs)
			if type_configs ~= "nil" and type_configs ~= "table" then
				return false, ("'configs' - nil or table expected got '%s'."):format(type(configs))
			end
			if type_configs == "table" then
				for k, v in pairs(configs) do
					if k ~= "level" and k ~= "strategy" then
						return false, ("'configs' - unsupported table key in the configs: '%s'."):format(k)
					elseif k == "level" and not _compression_level_configs[v] then
						return false, ("'configs' - unsupported 'level': %s."):format(tostring(v))
					elseif k == "strategy" and v ~= "fixed" and v ~= "codec_only" and v ~= "dynamic" then
						return false, ("'configs' - unsupported 'strategy': '%s'."):format(tostring(v))
					end
				end
			end
		end
		return true, ""
	end
	local _FLUSH_MODE_MEMORY_CLEANUP = 0
	local _FLUSH_MODE_OUTPUT = 1
	local _FLUSH_MODE_BYTE_BOUNDARY = 2
	local _FLUSH_MODE_NO_FLUSH = 3
	local function CreateWriter()
		local buffer_size = 0
		local cache = 0
		local cache_bitlen = 0
		local total_bitlen = 0
		local buffer = {}
		local result_buffer = {}
		local function WriteBits(value, bitlen)
			cache = cache + value * _pow2[cache_bitlen]
			cache_bitlen = cache_bitlen + bitlen
			total_bitlen = total_bitlen + bitlen
			if cache_bitlen >= 32 then
				buffer_size = buffer_size + 1
				buffer[buffer_size] = _byte_to_char[cache % 256]
					.. _byte_to_char[((cache - cache % 256) / 256 % 256)]
					.. _byte_to_char[((cache - cache % 65536) / 65536 % 256)]
					.. _byte_to_char[((cache - cache % 16777216) / 16777216 % 256)]
				local rshift_mask = _pow2[32 - cache_bitlen + bitlen]
				cache = (value - value % rshift_mask) / rshift_mask
				cache_bitlen = cache_bitlen - 32
			end
		end
		local function WriteString(str)
			for _ = 1, cache_bitlen, 8 do
				buffer_size = buffer_size + 1
				buffer[buffer_size] = string_char(cache % 256)
				cache = (cache - cache % 256) / 256
			end
			cache_bitlen = 0
			buffer_size = buffer_size + 1
			buffer[buffer_size] = str
			total_bitlen = total_bitlen + #str * 8
		end
		local function FlushWriter(mode)
			if mode == _FLUSH_MODE_NO_FLUSH then
				return total_bitlen
			end
			if mode == _FLUSH_MODE_OUTPUT or mode == _FLUSH_MODE_BYTE_BOUNDARY then
				local padding_bitlen = (8 - cache_bitlen % 8) % 8
				if cache_bitlen > 0 then
					cache = cache - _pow2[cache_bitlen] + _pow2[cache_bitlen + padding_bitlen]
					for _ = 1, cache_bitlen, 8 do
						buffer_size = buffer_size + 1
						buffer[buffer_size] = _byte_to_char[cache % 256]
						cache = (cache - cache % 256) / 256
					end
					cache = 0
					cache_bitlen = 0
				end
				if mode == _FLUSH_MODE_BYTE_BOUNDARY then
					total_bitlen = total_bitlen + padding_bitlen
					return total_bitlen
				end
			end
			local flushed = table_concat(buffer)
			buffer = {}
			buffer_size = 0
			result_buffer[#result_buffer + 1] = flushed
			if mode == _FLUSH_MODE_MEMORY_CLEANUP then
				return total_bitlen
			else
				return total_bitlen, table_concat(result_buffer)
			end
		end
		return WriteBits, WriteString, FlushWriter
	end
	local function MinHeapPush(heap, e, heap_size)
		heap_size = heap_size + 1
		heap[heap_size] = e
		local value = e[1]
		local pos = heap_size
		local parent_pos = (pos - pos % 2) / 2
		while parent_pos >= 1 and heap[parent_pos][1] > value do
			local t = heap[parent_pos]
			heap[parent_pos] = e
			heap[pos] = t
			pos = parent_pos
			parent_pos = (parent_pos - parent_pos % 2) / 2
		end
	end
	local function MinHeapPop(heap, heap_size)
		local top = heap[1]
		local e = heap[heap_size]
		local value = e[1]
		heap[1] = e
		heap[heap_size] = top
		heap_size = heap_size - 1
		local pos = 1
		local left_child_pos = pos * 2
		local right_child_pos = left_child_pos + 1
		while left_child_pos <= heap_size do
			local left_child = heap[left_child_pos]
			if right_child_pos <= heap_size and heap[right_child_pos][1] < left_child[1] then
				local right_child = heap[right_child_pos]
				if right_child[1] < value then
					heap[right_child_pos] = e
					heap[pos] = right_child
					pos = right_child_pos
					left_child_pos = pos * 2
					right_child_pos = left_child_pos + 1
				else
					break
				end
			else
				if left_child[1] < value then
					heap[left_child_pos] = e
					heap[pos] = left_child
					pos = left_child_pos
					left_child_pos = pos * 2
					right_child_pos = left_child_pos + 1
				else
					break
				end
			end
		end
		return top
	end
	local function GetcodecCodeFromBitlen(bitlen_counts, symbol_bitlens, max_symbol, max_bitlen)
		local codec_code = 0
		local next_codes = {}
		local symbol_codec_codes = {}
		for bitlen = 1, max_bitlen do
			codec_code = (codec_code + (bitlen_counts[bitlen - 1] or 0)) * 2
			next_codes[bitlen] = codec_code
		end
		for symbol = 0, max_symbol do
			local bitlen = symbol_bitlens[symbol]
			if bitlen then
				codec_code = next_codes[bitlen]
				next_codes[bitlen] = codec_code + 1
				if bitlen <= 9 then
					symbol_codec_codes[symbol] = _reverse_bits_tbl[bitlen][codec_code]
				else
					local reverse = 0
					for _ = 1, bitlen do
						reverse = reverse - reverse % 2 + (((reverse % 2 == 1) or (codec_code % 2) == 1) and 1 or 0)
						codec_code = (codec_code - codec_code % 2) / 2
						reverse = reverse * 2
					end
					symbol_codec_codes[symbol] = (reverse - reverse % 2) / 2
				end
			end
		end
		return symbol_codec_codes
	end
	local function SortByFirstThenSecond(a, b)
		return a[1] < b[1] or (a[1] == b[1] and a[2] < b[2])
	end
	local function GetcodecBitlenAndCode(symbol_counts, max_bitlen, max_symbol)
		local heap_size
		local max_non_zero_bitlen_symbol = -1
		local leafs = {}
		local heap = {}
		local symbol_bitlens = {}
		local symbol_codes = {}
		local bitlen_counts = {}
		local number_unique_symbols = 0
		for symbol, count in pairs(symbol_counts) do
			number_unique_symbols = number_unique_symbols + 1
			leafs[number_unique_symbols] = { count, symbol }
		end
		if number_unique_symbols == 0 then
			return {}, {}, -1
		elseif number_unique_symbols == 1 then
			local symbol = leafs[1][2]
			symbol_bitlens[symbol] = 1
			symbol_codes[symbol] = 0
			return symbol_bitlens, symbol_codes, symbol
		else
			table_sort(leafs, SortByFirstThenSecond)
			heap_size = number_unique_symbols
			for i = 1, heap_size do
				heap[i] = leafs[i]
			end
			while heap_size > 1 do
				local leftChild = MinHeapPop(heap, heap_size)
				heap_size = heap_size - 1
				local rightChild = MinHeapPop(heap, heap_size)
				heap_size = heap_size - 1
				local newNode = { leftChild[1] + rightChild[1], -1, leftChild, rightChild }
				MinHeapPush(heap, newNode, heap_size)
				heap_size = heap_size + 1
			end
			local number_bitlen_overflow = 0
			local fifo = { heap[1], 0, 0, 0 }
			local fifo_size = 1
			local index = 1
			heap[1][1] = 0
			while index <= fifo_size do
				local e = fifo[index]
				local bitlen = e[1]
				local symbol = e[2]
				local left_child = e[3]
				local right_child = e[4]
				if left_child then
					fifo_size = fifo_size + 1
					fifo[fifo_size] = left_child
					left_child[1] = bitlen + 1
				end
				if right_child then
					fifo_size = fifo_size + 1
					fifo[fifo_size] = right_child
					right_child[1] = bitlen + 1
				end
				index = index + 1
				if bitlen > max_bitlen then
					number_bitlen_overflow = number_bitlen_overflow + 1
					bitlen = max_bitlen
				end
				if symbol >= 0 then
					symbol_bitlens[symbol] = bitlen
					max_non_zero_bitlen_symbol = (symbol > max_non_zero_bitlen_symbol) and symbol
						or max_non_zero_bitlen_symbol
					bitlen_counts[bitlen] = (bitlen_counts[bitlen] or 0) + 1
				end
			end
			if number_bitlen_overflow > 0 then
				repeat
					local bitlen = max_bitlen - 1
					while (bitlen_counts[bitlen] or 0) == 0 do
						bitlen = bitlen - 1
					end
					bitlen_counts[bitlen] = bitlen_counts[bitlen] - 1
					bitlen_counts[bitlen + 1] = (bitlen_counts[bitlen + 1] or 0) + 2
					bitlen_counts[max_bitlen] = bitlen_counts[max_bitlen] - 1
					number_bitlen_overflow = number_bitlen_overflow - 2
				until number_bitlen_overflow <= 0
				index = 1
				for bitlen = max_bitlen, 1, -1 do
					local n = bitlen_counts[bitlen] or 0
					while n > 0 do
						local symbol = leafs[index][2]
						symbol_bitlens[symbol] = bitlen
						n = n - 1
						index = index + 1
					end
				end
			end
			symbol_codes = GetcodecCodeFromBitlen(bitlen_counts, symbol_bitlens, max_symbol, max_bitlen)
			return symbol_bitlens, symbol_codes, max_non_zero_bitlen_symbol
		end
	end
	local function RunLengthEncodecodecBitlen(
		lcode_bitlens,
		max_non_zero_bitlen_lcode,
		dcode_bitlens,
		max_non_zero_bitlen_dcode
	)
		local rle_code_tblsize = 0
		local rle_codes = {}
		local rle_code_counts = {}
		local rle_extra_bits_tblsize = 0
		local rle_extra_bits = {}
		local prev = nil
		local count = 0
		max_non_zero_bitlen_dcode = (max_non_zero_bitlen_dcode < 0) and 0 or max_non_zero_bitlen_dcode
		local max_code = max_non_zero_bitlen_lcode + max_non_zero_bitlen_dcode + 1
		for code = 0, max_code + 1 do
			local len = (code <= max_non_zero_bitlen_lcode) and (lcode_bitlens[code] or 0)
				or ((code <= max_code) and (dcode_bitlens[code - max_non_zero_bitlen_lcode - 1] or 0) or nil)
			if len == prev then
				count = count + 1
				if len ~= 0 and count == 6 then
					rle_code_tblsize = rle_code_tblsize + 1
					rle_codes[rle_code_tblsize] = 16
					rle_extra_bits_tblsize = rle_extra_bits_tblsize + 1
					rle_extra_bits[rle_extra_bits_tblsize] = 3
					rle_code_counts[16] = (rle_code_counts[16] or 0) + 1
					count = 0
				elseif len == 0 and count == 138 then
					rle_code_tblsize = rle_code_tblsize + 1
					rle_codes[rle_code_tblsize] = 18
					rle_extra_bits_tblsize = rle_extra_bits_tblsize + 1
					rle_extra_bits[rle_extra_bits_tblsize] = 127
					rle_code_counts[18] = (rle_code_counts[18] or 0) + 1
					count = 0
				end
			else
				if count == 1 then
					rle_code_tblsize = rle_code_tblsize + 1
					rle_codes[rle_code_tblsize] = prev
					rle_code_counts[prev] = (rle_code_counts[prev] or 0) + 1
				elseif count == 2 then
					rle_code_tblsize = rle_code_tblsize + 1
					rle_codes[rle_code_tblsize] = prev
					rle_code_tblsize = rle_code_tblsize + 1
					rle_codes[rle_code_tblsize] = prev
					rle_code_counts[prev] = (rle_code_counts[prev] or 0) + 2
				elseif count >= 3 then
					rle_code_tblsize = rle_code_tblsize + 1
					local rleCode = (prev ~= 0) and 16 or (count <= 10 and 17 or 18)
					rle_codes[rle_code_tblsize] = rleCode
					rle_code_counts[rleCode] = (rle_code_counts[rleCode] or 0) + 1
					rle_extra_bits_tblsize = rle_extra_bits_tblsize + 1
					rle_extra_bits[rle_extra_bits_tblsize] = (count <= 10) and (count - 3) or (count - 11)
				end
				prev = len
				if len and len ~= 0 then
					rle_code_tblsize = rle_code_tblsize + 1
					rle_codes[rle_code_tblsize] = len
					rle_code_counts[len] = (rle_code_counts[len] or 0) + 1
					count = 0
				else
					count = 1
				end
			end
		end
		return rle_codes, rle_extra_bits, rle_code_counts
	end
	local function LoadStringToTable(str, t, start, stop, offset)
		local i = start - offset
		while i <= stop - 15 - offset do
			t[i], t[i + 1], t[i + 2], t[i + 3], t[i + 4], t[i + 5], t[i + 6], t[i + 7], t[i + 8], t[i + 9], t[i + 10], t[i + 11], t[i + 12], t[i + 13], t[i + 14], t[i + 15] =
				string_byte(str, i + offset, i + 15 + offset)
			i = i + 16
		end
		while i <= stop - offset do
			t[i] = string_byte(str, i + offset, i + offset)
			i = i + 1
		end
		return t
	end
	local function GetBlockLZ77Result(level, string_table, hash_tables, block_start, block_end, offset, dictionary)
		local config = _compression_level_configs[level]
		local config_use_lazy, config_good_prev_length, config_max_lazy_match, config_nice_length, config_max_hash_chain =
			config[1], config[2], config[3], config[4], config[5]
		local config_max_insert_length = (not config_use_lazy) and config_max_lazy_match or 2147483646
		local config_good_hash_chain = (config_max_hash_chain - config_max_hash_chain % 4 / 4)
		local hash
		local dict_hash_tables
		local dict_string_table
		local dict_string_len = 0
		if dictionary then
			dict_hash_tables = dictionary.hash_tables
			dict_string_table = dictionary.string_table
			dict_string_len = dictionary.strlen
			assert(block_start == 1)
			if block_end >= block_start and dict_string_len >= 2 then
				hash = dict_string_table[dict_string_len - 1] * 65536
					+ dict_string_table[dict_string_len] * 256
					+ string_table[1]
				local t = hash_tables[hash]
				if not t then
					t = {}
					hash_tables[hash] = t
				end
				t[#t + 1] = -1
			end
			if block_end >= block_start + 1 and dict_string_len >= 1 then
				hash = dict_string_table[dict_string_len] * 65536 + string_table[1] * 256 + string_table[2]
				local t = hash_tables[hash]
				if not t then
					t = {}
					hash_tables[hash] = t
				end
				t[#t + 1] = 0
			end
		end
		local dict_string_len_plus3 = dict_string_len + 3
		hash = (string_table[block_start - offset] or 0) * 256 + (string_table[block_start + 1 - offset] or 0)
		local lcodes = {}
		local lcode_tblsize = 0
		local lcodes_counts = {}
		local dcodes = {}
		local dcodes_tblsize = 0
		local dcodes_counts = {}
		local lextra_bits = {}
		local lextra_bits_tblsize = 0
		local dextra_bits = {}
		local dextra_bits_tblsize = 0
		local match_available = false
		local prev_len
		local prev_dist
		local cur_len = 0
		local cur_dist = 0
		local index = block_start
		local index_end = block_end + (config_use_lazy and 1 or 0)
		while index <= index_end do
			local string_table_index = index - offset
			local offset_minus_three = offset - 3
			prev_len = cur_len
			prev_dist = cur_dist
			cur_len = 0
			hash = (hash * 256 + (string_table[string_table_index + 2] or 0)) % 16777216
			local chain_index
			local cur_chain
			local hash_chain = hash_tables[hash]
			local chain_old_size
			if not hash_chain then
				chain_old_size = 0
				hash_chain = {}
				hash_tables[hash] = hash_chain
				if dict_hash_tables then
					cur_chain = dict_hash_tables[hash]
					chain_index = cur_chain and #cur_chain or 0
				else
					chain_index = 0
				end
			else
				chain_old_size = #hash_chain
				cur_chain = hash_chain
				chain_index = chain_old_size
			end
			if index <= block_end then
				hash_chain[chain_old_size + 1] = index
			end
			if
				chain_index > 0
				and index + 2 <= block_end
				and (not config_use_lazy or prev_len < config_max_lazy_match)
			then
				local depth = (config_use_lazy and prev_len >= config_good_prev_length) and config_good_hash_chain
					or config_max_hash_chain
				local max_len_minus_one = block_end - index
				max_len_minus_one = (max_len_minus_one >= 257) and 257 or max_len_minus_one
				max_len_minus_one = max_len_minus_one + string_table_index
				local string_table_index_plus_three = string_table_index + 3
				while chain_index >= 1 and depth > 0 do
					local prev = cur_chain[chain_index]
					if index - prev > 32768 then
						break
					end
					if prev < index then
						local sj = string_table_index_plus_three
						if prev >= -257 then
							local pj = prev - offset_minus_three
							while sj <= max_len_minus_one and string_table[pj] == string_table[sj] do
								sj = sj + 1
								pj = pj + 1
							end
						else
							local pj = dict_string_len_plus3 + prev
							while sj <= max_len_minus_one and dict_string_table[pj] == string_table[sj] do
								sj = sj + 1
								pj = pj + 1
							end
						end
						local j = sj - string_table_index
						if j > cur_len then
							cur_len = j
							cur_dist = index - prev
						end
						if cur_len >= config_nice_length then
							break
						end
					end
					chain_index = chain_index - 1
					depth = depth - 1
					if chain_index == 0 and prev > 0 and dict_hash_tables then
						cur_chain = dict_hash_tables[hash]
						chain_index = cur_chain and #cur_chain or 0
					end
				end
			end
			if not config_use_lazy then
				prev_len, prev_dist = cur_len, cur_dist
			end
			if
				(not config_use_lazy or match_available)
				and (prev_len > 3 or (prev_len == 3 and prev_dist < 4096))
				and cur_len <= prev_len
			then
				local code = _length_to_dehydrate_code[prev_len]
				local length_extra_bits_bitlen = _length_to_dehydrate_extra_bitlen[prev_len]
				local dist_code, dist_extra_bits_bitlen, dist_extra_bits
				if prev_dist <= 256 then
					dist_code = _dist256_to_dehydrate_code[prev_dist]
					dist_extra_bits = _dist256_to_dehydrate_extra_bits[prev_dist]
					dist_extra_bits_bitlen = _dist256_to_dehydrate_extra_bitlen[prev_dist]
				else
					dist_code = 16
					dist_extra_bits_bitlen = 7
					local a = 384
					local b = 512
					while true do
						if prev_dist <= a then
							dist_extra_bits = (prev_dist - (b / 2) - 1) % (b / 4)
							break
						elseif prev_dist <= b then
							dist_extra_bits = (prev_dist - (b / 2) - 1) % (b / 4)
							dist_code = dist_code + 1
							break
						else
							dist_code = dist_code + 2
							dist_extra_bits_bitlen = dist_extra_bits_bitlen + 1
							a = a * 2
							b = b * 2
						end
					end
				end
				lcode_tblsize = lcode_tblsize + 1
				lcodes[lcode_tblsize] = code
				lcodes_counts[code] = (lcodes_counts[code] or 0) + 1
				dcodes_tblsize = dcodes_tblsize + 1
				dcodes[dcodes_tblsize] = dist_code
				dcodes_counts[dist_code] = (dcodes_counts[dist_code] or 0) + 1
				if length_extra_bits_bitlen > 0 then
					local lenExtraBits = _length_to_dehydrate_extra_bits[prev_len]
					lextra_bits_tblsize = lextra_bits_tblsize + 1
					lextra_bits[lextra_bits_tblsize] = lenExtraBits
				end
				if dist_extra_bits_bitlen > 0 then
					dextra_bits_tblsize = dextra_bits_tblsize + 1
					dextra_bits[dextra_bits_tblsize] = dist_extra_bits
				end
				for i = index + 1, index + prev_len - (config_use_lazy and 2 or 1) do
					hash = (hash * 256 + (string_table[i - offset + 2] or 0)) % 16777216
					if prev_len <= config_max_insert_length then
						hash_chain = hash_tables[hash]
						if not hash_chain then
							hash_chain = {}
							hash_tables[hash] = hash_chain
						end
						hash_chain[#hash_chain + 1] = i
					end
				end
				index = index + prev_len - (config_use_lazy and 1 or 0)
				match_available = false
			elseif (not config_use_lazy) or match_available then
				local code = string_table[config_use_lazy and (string_table_index - 1) or string_table_index]
				lcode_tblsize = lcode_tblsize + 1
				lcodes[lcode_tblsize] = code
				lcodes_counts[code] = (lcodes_counts[code] or 0) + 1
				index = index + 1
			else
				match_available = true
				index = index + 1
			end
		end
		lcode_tblsize = lcode_tblsize + 1
		lcodes[lcode_tblsize] = 256
		lcodes_counts[256] = (lcodes_counts[256] or 0) + 1
		return lcodes, lextra_bits, lcodes_counts, dcodes, dextra_bits, dcodes_counts
	end
	local function GetBlockDynamiccodecHeader(lcodes_counts, dcodes_counts)
		local lcodes_codec_bitlens, lcodes_codec_codes, max_non_zero_bitlen_lcode =
			GetcodecBitlenAndCode(lcodes_counts, 15, 285)
		local dcodes_codec_bitlens, dcodes_codec_codes, max_non_zero_bitlen_dcode =
			GetcodecBitlenAndCode(dcodes_counts, 15, 29)
		local rle_dehydrate_codes, rle_extra_bits, rle_codes_counts = RunLengthEncodecodecBitlen(
			lcodes_codec_bitlens,
			max_non_zero_bitlen_lcode,
			dcodes_codec_bitlens,
			max_non_zero_bitlen_dcode
		)
		local rle_codes_codec_bitlens, rle_codes_codec_codes = GetcodecBitlenAndCode(rle_codes_counts, 7, 18)
		local HCLEN = 0
		for i = 1, 19 do
			local symbol = _rle_codes_codec_bitlen_order[i]
			local length = rle_codes_codec_bitlens[symbol] or 0
			if length ~= 0 then
				HCLEN = i
			end
		end
		HCLEN = HCLEN - 4
		local HLIT = max_non_zero_bitlen_lcode + 1 - 257
		local HDIST = max_non_zero_bitlen_dcode + 1 - 1
		if HDIST < 0 then
			HDIST = 0
		end
		return HLIT,
			HDIST,
			HCLEN,
			rle_codes_codec_bitlens,
			rle_codes_codec_codes,
			rle_dehydrate_codes,
			rle_extra_bits,
			lcodes_codec_bitlens,
			lcodes_codec_codes,
			dcodes_codec_bitlens,
			dcodes_codec_codes
	end
	local function GetDynamiccodecBlockSize(
		lcodes,
		dcodes,
		HCLEN,
		rle_codes_codec_bitlens,
		rle_dehydrate_codes,
		lcodes_codec_bitlens,
		dcodes_codec_bitlens
	)
		local block_bitlen = 17
		block_bitlen = block_bitlen + (HCLEN + 4) * 3
		for i = 1, #rle_dehydrate_codes do
			local code = rle_dehydrate_codes[i]
			block_bitlen = block_bitlen + rle_codes_codec_bitlens[code]
			if code >= 16 then
				block_bitlen = block_bitlen + ((code == 16) and 2 or (code == 17 and 3 or 7))
			end
		end
		local length_code_count = 0
		for i = 1, #lcodes do
			local code = lcodes[i]
			local codec_bitlen = lcodes_codec_bitlens[code]
			block_bitlen = block_bitlen + codec_bitlen
			if code > 256 then
				length_code_count = length_code_count + 1
				if code > 264 and code < 285 then
					local extra_bits_bitlen = _literal_dehydrate_code_to_extra_bitlen[code - 256]
					block_bitlen = block_bitlen + extra_bits_bitlen
				end
				local dist_code = dcodes[length_code_count]
				local dist_codec_bitlen = dcodes_codec_bitlens[dist_code]
				block_bitlen = block_bitlen + dist_codec_bitlen
				if dist_code > 3 then
					local dist_extra_bits_bitlen = (dist_code - dist_code % 2) / 2 - 1
					block_bitlen = block_bitlen + dist_extra_bits_bitlen
				end
			end
		end
		return block_bitlen
	end
	local function CompressDynamiccodecBlock(
		WriteBits,
		is_last_block,
		lcodes,
		lextra_bits,
		dcodes,
		dextra_bits,
		HLIT,
		HDIST,
		HCLEN,
		rle_codes_codec_bitlens,
		rle_codes_codec_codes,
		rle_dehydrate_codes,
		rle_extra_bits,
		lcodes_codec_bitlens,
		lcodes_codec_codes,
		dcodes_codec_bitlens,
		dcodes_codec_codes
	)
		WriteBits(is_last_block and 1 or 0, 1)
		WriteBits(2, 2)
		WriteBits(HLIT, 5)
		WriteBits(HDIST, 5)
		WriteBits(HCLEN, 4)
		for i = 1, HCLEN + 4 do
			local symbol = _rle_codes_codec_bitlen_order[i]
			local length = rle_codes_codec_bitlens[symbol] or 0
			WriteBits(length, 3)
		end
		local rleExtraBitsIndex = 1
		for i = 1, #rle_dehydrate_codes do
			local code = rle_dehydrate_codes[i]
			WriteBits(rle_codes_codec_codes[code], rle_codes_codec_bitlens[code])
			if code >= 16 then
				local extraBits = rle_extra_bits[rleExtraBitsIndex]
				WriteBits(extraBits, (code == 16) and 2 or (code == 17 and 3 or 7))
				rleExtraBitsIndex = rleExtraBitsIndex + 1
			end
		end
		local length_code_count = 0
		local length_code_with_extra_count = 0
		local dist_code_with_extra_count = 0
		for i = 1, #lcodes do
			local dehydrate_codee = lcodes[i]
			local codec_code = lcodes_codec_codes[dehydrate_codee]
			local codec_bitlen = lcodes_codec_bitlens[dehydrate_codee]
			WriteBits(codec_code, codec_bitlen)
			if dehydrate_codee > 256 then
				length_code_count = length_code_count + 1
				if dehydrate_codee > 264 and dehydrate_codee < 285 then
					length_code_with_extra_count = length_code_with_extra_count + 1
					local extra_bits = lextra_bits[length_code_with_extra_count]
					local extra_bits_bitlen = _literal_dehydrate_code_to_extra_bitlen[dehydrate_codee - 256]
					WriteBits(extra_bits, extra_bits_bitlen)
				end
				local dist_dehydrate_code = dcodes[length_code_count]
				local dist_codec_code = dcodes_codec_codes[dist_dehydrate_code]
				local dist_codec_bitlen = dcodes_codec_bitlens[dist_dehydrate_code]
				WriteBits(dist_codec_code, dist_codec_bitlen)
				if dist_dehydrate_code > 3 then
					dist_code_with_extra_count = dist_code_with_extra_count + 1
					local dist_extra_bits = dextra_bits[dist_code_with_extra_count]
					local dist_extra_bits_bitlen = (dist_dehydrate_code - dist_dehydrate_code % 2) / 2 - 1
					WriteBits(dist_extra_bits, dist_extra_bits_bitlen)
				end
			end
		end
	end
	local function GetFixedcodecBlockSize(lcodes, dcodes)
		local block_bitlen = 3
		local length_code_count = 0
		for i = 1, #lcodes do
			local code = lcodes[i]
			local codec_bitlen = _fix_block_literal_codec_bitlen[code]
			block_bitlen = block_bitlen + codec_bitlen
			if code > 256 then
				length_code_count = length_code_count + 1
				if code > 264 and code < 285 then
					local extra_bits_bitlen = _literal_dehydrate_code_to_extra_bitlen[code - 256]
					block_bitlen = block_bitlen + extra_bits_bitlen
				end
				local dist_code = dcodes[length_code_count]
				block_bitlen = block_bitlen + 5
				if dist_code > 3 then
					local dist_extra_bits_bitlen = (dist_code - dist_code % 2) / 2 - 1
					block_bitlen = block_bitlen + dist_extra_bits_bitlen
				end
			end
		end
		return block_bitlen
	end
	local function CompressFixedcodecBlock(WriteBits, is_last_block, lcodes, lextra_bits, dcodes, dextra_bits)
		WriteBits(is_last_block and 1 or 0, 1)
		WriteBits(1, 2)
		local length_code_count = 0
		local length_code_with_extra_count = 0
		local dist_code_with_extra_count = 0
		for i = 1, #lcodes do
			local dehydrate_code = lcodes[i]
			local codec_code = _fix_block_literal_codec_code[dehydrate_code]
			local codec_bitlen = _fix_block_literal_codec_bitlen[dehydrate_code]
			WriteBits(codec_code, codec_bitlen)
			if dehydrate_code > 256 then
				length_code_count = length_code_count + 1
				if dehydrate_code > 264 and dehydrate_code < 285 then
					length_code_with_extra_count = length_code_with_extra_count + 1
					local extra_bits = lextra_bits[length_code_with_extra_count]
					local extra_bits_bitlen = _literal_dehydrate_code_to_extra_bitlen[dehydrate_code - 256]
					WriteBits(extra_bits, extra_bits_bitlen)
				end
				local dist_code = dcodes[length_code_count]
				local dist_codec_code = _fix_block_dist_codec_code[dist_code]
				WriteBits(dist_codec_code, 5)
				if dist_code > 3 then
					dist_code_with_extra_count = dist_code_with_extra_count + 1
					local dist_extra_bits = dextra_bits[dist_code_with_extra_count]
					local dist_extra_bits_bitlen = (dist_code - dist_code % 2) / 2 - 1
					WriteBits(dist_extra_bits, dist_extra_bits_bitlen)
				end
			end
		end
	end
	local function GetStoreBlockSize(block_start, block_end, total_bitlen)
		assert(block_end - block_start + 1 <= 65535)
		local block_bitlen = 3
		total_bitlen = total_bitlen + 3
		local padding_bitlen = (8 - total_bitlen % 8) % 8
		block_bitlen = block_bitlen + padding_bitlen
		block_bitlen = block_bitlen + 32
		block_bitlen = block_bitlen + (block_end - block_start + 1) * 8
		return block_bitlen
	end
	local function CompressStoreBlock(WriteBits, WriteString, is_last_block, str, block_start, block_end, total_bitlen)
		assert(block_end - block_start + 1 <= 65535)
		WriteBits(is_last_block and 1 or 0, 1)
		WriteBits(0, 2)
		total_bitlen = total_bitlen + 3
		local padding_bitlen = (8 - total_bitlen % 8) % 8
		if padding_bitlen > 0 then
			WriteBits(_pow2[padding_bitlen] - 1, padding_bitlen)
		end
		local size = block_end - block_start + 1
		WriteBits(size, 16)
		local comp = (255 - size % 256) + (255 - (size - size % 256) / 256) * 256
		WriteBits(comp, 16)
		WriteString(str:sub(block_start, block_end))
	end
	local function dehydrate(configs, WriteBits, WriteString, FlushWriter, str, dictionary)
		local string_table = {}
		local hash_tables = {}
		local is_last_block = nil
		local block_start
		local block_end
		local bitlen_written
		local total_bitlen = FlushWriter(_FLUSH_MODE_NO_FLUSH)
		local strlen = #str
		local offset
		local level
		local strategy
		if configs then
			if configs.level then
				level = configs.level
			end
			if configs.strategy then
				strategy = configs.strategy
			end
		end
		if not level then
			if strlen < 2048 then
				level = 7
			elseif strlen > 65536 then
				level = 3
			else
				level = 5
			end
		end
		while not is_last_block do
			if not block_start then
				block_start = 1
				block_end = 64 * 1024 - 1
				offset = 0
			else
				block_start = block_end + 1
				block_end = block_end + 32 * 1024
				offset = block_start - 32 * 1024 - 1
			end
			if block_end >= strlen then
				block_end = strlen
				is_last_block = true
			else
				is_last_block = false
			end
			local lcodes, lextra_bits, lcodes_counts, dcodes, dextra_bits, dcodes_counts
			local HLIT, HDIST, HCLEN, rle_codes_codec_bitlens, rle_codes_codec_codes, rle_dehydrate_codes, rle_extra_bits, lcodes_codec_bitlens, lcodes_codec_codes, dcodes_codec_bitlens, dcodes_codec_codes
			local dynamic_block_bitlen
			local fixed_block_bitlen
			local store_block_bitlen
			if level ~= 0 then
				LoadStringToTable(str, string_table, block_start, block_end + 3, offset)
				if block_start == 1 and dictionary then
					local dict_string_table = dictionary.string_table
					local dict_strlen = dictionary.strlen
					for i = 0, (-dict_strlen + 1) < -257 and -257 or (-dict_strlen + 1), -1 do
						string_table[i] = dict_string_table[dict_strlen + i]
					end
				end
				if strategy == "codec_only" then
					lcodes = {}
					LoadStringToTable(str, lcodes, block_start, block_end, block_start - 1)
					lextra_bits = {}
					lcodes_counts = {}
					lcodes[block_end - block_start + 2] = 256
					for i = 1, block_end - block_start + 2 do
						local code = lcodes[i]
						lcodes_counts[code] = (lcodes_counts[code] or 0) + 1
					end
					dcodes = {}
					dextra_bits = {}
					dcodes_counts = {}
				else
					lcodes, lextra_bits, lcodes_counts, dcodes, dextra_bits, dcodes_counts =
						GetBlockLZ77Result(level, string_table, hash_tables, block_start, block_end, offset, dictionary)
				end
				HLIT, HDIST, HCLEN, rle_codes_codec_bitlens, rle_codes_codec_codes, rle_dehydrate_codes, rle_extra_bits, lcodes_codec_bitlens, lcodes_codec_codes, dcodes_codec_bitlens, dcodes_codec_codes =
					GetBlockDynamiccodecHeader(lcodes_counts, dcodes_counts)
				dynamic_block_bitlen = GetDynamiccodecBlockSize(
					lcodes,
					dcodes,
					HCLEN,
					rle_codes_codec_bitlens,
					rle_dehydrate_codes,
					lcodes_codec_bitlens,
					dcodes_codec_bitlens
				)
				fixed_block_bitlen = GetFixedcodecBlockSize(lcodes, dcodes)
			end
			store_block_bitlen = GetStoreBlockSize(block_start, block_end, total_bitlen)
			local min_bitlen = store_block_bitlen
			min_bitlen = (fixed_block_bitlen and fixed_block_bitlen < min_bitlen) and fixed_block_bitlen or min_bitlen
			min_bitlen = (dynamic_block_bitlen and dynamic_block_bitlen < min_bitlen) and dynamic_block_bitlen
				or min_bitlen
			if level == 0 or (strategy ~= "fixed" and strategy ~= "dynamic" and store_block_bitlen == min_bitlen) then
				CompressStoreBlock(WriteBits, WriteString, is_last_block, str, block_start, block_end, total_bitlen)
				total_bitlen = total_bitlen + store_block_bitlen
			elseif strategy ~= "dynamic" and (strategy == "fixed" or fixed_block_bitlen == min_bitlen) then
				CompressFixedcodecBlock(WriteBits, is_last_block, lcodes, lextra_bits, dcodes, dextra_bits)
				total_bitlen = total_bitlen + fixed_block_bitlen
			elseif strategy == "dynamic" or dynamic_block_bitlen == min_bitlen then
				CompressDynamiccodecBlock(
					WriteBits,
					is_last_block,
					lcodes,
					lextra_bits,
					dcodes,
					dextra_bits,
					HLIT,
					HDIST,
					HCLEN,
					rle_codes_codec_bitlens,
					rle_codes_codec_codes,
					rle_dehydrate_codes,
					rle_extra_bits,
					lcodes_codec_bitlens,
					lcodes_codec_codes,
					dcodes_codec_bitlens,
					dcodes_codec_codes
				)
				total_bitlen = total_bitlen + dynamic_block_bitlen
			end
			if is_last_block then
				bitlen_written = FlushWriter(_FLUSH_MODE_NO_FLUSH)
			else
				bitlen_written = FlushWriter(_FLUSH_MODE_MEMORY_CLEANUP)
			end
			assert(bitlen_written == total_bitlen)
			if not is_last_block then
				local j
				if dictionary and block_start == 1 then
					j = 0
					while string_table[j] do
						string_table[j] = nil
						j = j - 1
					end
				end
				dictionary = nil
				j = 1
				for i = block_end - 32767, block_end do
					string_table[j] = string_table[i - offset]
					j = j + 1
				end
				for k, t in pairs(hash_tables) do
					local tSize = #t
					if tSize > 0 and block_end + 1 - t[1] > 32768 then
						if tSize == 1 then
							hash_tables[k] = nil
						else
							local new = {}
							local newSize = 0
							for i = 2, tSize do
								j = t[i]
								if block_end + 1 - j <= 32768 then
									newSize = newSize + 1
									new[newSize] = j
								end
							end
							hash_tables[k] = new
						end
					end
				end
			end
		end
	end
	local function CompressdehydrateInternal(str, dictionary, configs)
		local WriteBits, WriteString, FlushWriter = CreateWriter()
		dehydrate(configs, WriteBits, WriteString, FlushWriter, str, dictionary)
		local total_bitlen, result = FlushWriter(_FLUSH_MODE_OUTPUT)
		local padding_bitlen = (8 - total_bitlen % 8) % 8
		return result, padding_bitlen
	end
	local function CompressZlibInternal(str, dictionary, configs)
		local WriteBits, WriteString, FlushWriter = CreateWriter()
		local CM = 8
		local CINFO = 7
		local CMF = CINFO * 16 + CM
		WriteBits(CMF, 8)
		local FDIST = dictionary and 1 or 0
		local FLEVEL = 2
		local FLG = FLEVEL * 64 + FDIST * 32
		local FCHECK = (31 - (CMF * 256 + FLG) % 31)
		FLG = FLG + FCHECK
		WriteBits(FLG, 8)
		if FDIST == 1 then
			local adler32 = dictionary.adler32
			local byte0 = adler32 % 256
			adler32 = (adler32 - byte0) / 256
			local byte1 = adler32 % 256
			adler32 = (adler32 - byte1) / 256
			local byte2 = adler32 % 256
			adler32 = (adler32 - byte2) / 256
			local byte3 = adler32 % 256
			WriteBits(byte3, 8)
			WriteBits(byte2, 8)
			WriteBits(byte1, 8)
			WriteBits(byte0, 8)
		end
		dehydrate(configs, WriteBits, WriteString, FlushWriter, str, dictionary)
		FlushWriter(_FLUSH_MODE_BYTE_BOUNDARY)
		local adler32 = zstd:Adler32(str)
		local byte3 = adler32 % 256
		adler32 = (adler32 - byte3) / 256
		local byte2 = adler32 % 256
		adler32 = (adler32 - byte2) / 256
		local byte1 = adler32 % 256
		adler32 = (adler32 - byte1) / 256
		local byte0 = adler32 % 256
		WriteBits(byte0, 8)
		WriteBits(byte1, 8)
		WriteBits(byte2, 8)
		WriteBits(byte3, 8)
		local total_bitlen, result = FlushWriter(_FLUSH_MODE_OUTPUT)
		local padding_bitlen = (8 - total_bitlen % 8) % 8
		return result, padding_bitlen
	end
	function zstd:Compressdehydrate(str, configs)
		local arg_valid, arg_err = IsValidArguments(str, false, nil, true, configs)
		if not arg_valid then
			error(("Usage: zstd:Compressdehydrate(str, configs): " .. arg_err), 2)
		end
		return CompressdehydrateInternal(str, nil, configs)
	end
	function zstd:CompressdehydrateWithDict(str, dictionary, configs)
		local arg_valid, arg_err = IsValidArguments(str, true, dictionary, true, configs)
		if not arg_valid then
			error(("Usage: zstd:CompressdehydrateWithDict" .. "(str, dictionary, configs): " .. arg_err), 2)
		end
		return CompressdehydrateInternal(str, dictionary, configs)
	end
	function zstd:CompressZlib(str, configs)
		local arg_valid, arg_err = IsValidArguments(str, false, nil, true, configs)
		if not arg_valid then
			error(("Usage: zstd:CompressZlib(str, configs): " .. arg_err), 2)
		end
		return CompressZlibInternal(str, nil, configs)
	end
	function zstd:CompressZlibWithDict(str, dictionary, configs)
		local arg_valid, arg_err = IsValidArguments(str, true, dictionary, true, configs)
		if not arg_valid then
			error(("Usage: zstd:CompressZlibWithDict" .. "(str, dictionary, configs): " .. arg_err), 2)
		end
		return CompressZlibInternal(str, dictionary, configs)
	end
	local function CreateReader(input_string)
		local input = input_string
		local input_strlen = #input_string
		local input_next_byte_pos = 1
		local cache_bitlen = 0
		local cache = 0
		local function ReadBits(bitlen)
			local rshift_mask = _pow2[bitlen]
			local code
			if bitlen <= cache_bitlen then
				code = cache % rshift_mask
				cache = (cache - code) / rshift_mask
				cache_bitlen = cache_bitlen - bitlen
			else
				local lshift_mask = _pow2[cache_bitlen]
				local byte1, byte2, byte3, byte4 = string_byte(input, input_next_byte_pos, input_next_byte_pos + 3)
				cache = cache
					+ ((byte1 or 0) + (byte2 or 0) * 256 + (byte3 or 0) * 65536 + (byte4 or 0) * 16777216) * lshift_mask
				input_next_byte_pos = input_next_byte_pos + 4
				cache_bitlen = cache_bitlen + 32 - bitlen
				code = cache % rshift_mask
				cache = (cache - code) / rshift_mask
			end
			return code
		end
		local function ReadBytes(bytelen, buffer, buffer_size)
			assert(cache_bitlen % 8 == 0)
			local byte_from_cache = (cache_bitlen / 8 < bytelen) and (cache_bitlen / 8) or bytelen
			for _ = 1, byte_from_cache do
				local byte = cache % 256
				buffer_size = buffer_size + 1
				buffer[buffer_size] = string_char(byte)
				cache = (cache - byte) / 256
			end
			cache_bitlen = cache_bitlen - byte_from_cache * 8
			bytelen = bytelen - byte_from_cache
			if (input_strlen - input_next_byte_pos - bytelen + 1) * 8 + cache_bitlen < 0 then
				return -1
			end
			for i = input_next_byte_pos, input_next_byte_pos + bytelen - 1 do
				buffer_size = buffer_size + 1
				buffer[buffer_size] = string_sub(input, i, i)
			end
			input_next_byte_pos = input_next_byte_pos + bytelen
			return buffer_size
		end
		local function Decode(codec_bitlen_counts, codec_symbols, min_bitlen)
			local code = 0
			local first = 0
			local index = 0
			local count
			if min_bitlen > 0 then
				if cache_bitlen < 15 and input then
					local lshift_mask = _pow2[cache_bitlen]
					local byte1, byte2, byte3, byte4 = string_byte(input, input_next_byte_pos, input_next_byte_pos + 3)
					cache = cache
						+ ((byte1 or 0) + (byte2 or 0) * 256 + (byte3 or 0) * 65536 + (byte4 or 0) * 16777216) * lshift_mask
					input_next_byte_pos = input_next_byte_pos + 4
					cache_bitlen = cache_bitlen + 32
				end
				local rshift_mask = _pow2[min_bitlen]
				cache_bitlen = cache_bitlen - min_bitlen
				code = cache % rshift_mask
				cache = (cache - code) / rshift_mask
				code = _reverse_bits_tbl[min_bitlen][code]
				count = codec_bitlen_counts[min_bitlen]
				if code < count then
					return codec_symbols[code]
				end
				index = count
				first = count * 2
				code = code * 2
			end
			for bitlen = min_bitlen + 1, 15 do
				local bit
				bit = cache % 2
				cache = (cache - bit) / 2
				cache_bitlen = cache_bitlen - 1
				code = (bit == 1) and (code + 1 - code % 2) or code
				count = codec_bitlen_counts[bitlen] or 0
				local diff = code - first
				if diff < count then
					return codec_symbols[index + diff]
				end
				index = index + count
				first = first + count
				first = first * 2
				code = code * 2
			end
			return -10
		end
		local function ReaderBitlenLeft()
			return (input_strlen - input_next_byte_pos + 1) * 8 + cache_bitlen
		end
		local function SkipToByteBoundary()
			local skipped_bitlen = cache_bitlen % 8
			local rshift_mask = _pow2[skipped_bitlen]
			cache_bitlen = cache_bitlen - skipped_bitlen
			cache = (cache - cache % rshift_mask) / rshift_mask
		end
		return ReadBits, ReadBytes, Decode, ReaderBitlenLeft, SkipToByteBoundary
	end
	local function CreateDecompressState(str, dictionary)
		local ReadBits, ReadBytes, Decode, ReaderBitlenLeft, SkipToByteBoundary = CreateReader(str)
		local state = {
			ReadBits = ReadBits,
			ReadBytes = ReadBytes,
			Decode = Decode,
			ReaderBitlenLeft = ReaderBitlenLeft,
			SkipToByteBoundary = SkipToByteBoundary,
			buffer_size = 0,
			buffer = {},
			result_buffer = {},
			dictionary = dictionary,
		}
		return state
	end
	local function GetcodecForDecode(codec_bitlens, max_symbol, max_bitlen)
		local codec_bitlen_counts = {}
		local min_bitlen = max_bitlen
		for symbol = 0, max_symbol do
			local bitlen = codec_bitlens[symbol] or 0
			min_bitlen = (bitlen > 0 and bitlen < min_bitlen) and bitlen or min_bitlen
			codec_bitlen_counts[bitlen] = (codec_bitlen_counts[bitlen] or 0) + 1
		end
		if codec_bitlen_counts[0] == max_symbol + 1 then
			return 0, codec_bitlen_counts, {}, 0
		end
		local left = 1
		for len = 1, max_bitlen do
			left = left * 2
			left = left - (codec_bitlen_counts[len] or 0)
			if left < 0 then
				return left
			end
		end
		local offsets = {}
		offsets[1] = 0
		for len = 1, max_bitlen - 1 do
			offsets[len + 1] = offsets[len] + (codec_bitlen_counts[len] or 0)
		end
		local codec_symbols = {}
		for symbol = 0, max_symbol do
			local bitlen = codec_bitlens[symbol] or 0
			if bitlen ~= 0 then
				local offset = offsets[bitlen]
				codec_symbols[offset] = symbol
				offsets[bitlen] = offsets[bitlen] + 1
			end
		end
		return left, codec_bitlen_counts, codec_symbols, min_bitlen
	end
	local function DecodeUntilEndOfBlock(
		state,
		lcodes_codec_bitlens,
		lcodes_codec_symbols,
		lcodes_codec_min_bitlen,
		dcodes_codec_bitlens,
		dcodes_codec_symbols,
		dcodes_codec_min_bitlen
	)
		local buffer, buffer_size, ReadBits, Decode, ReaderBitlenLeft, result_buffer =
			state.buffer, state.buffer_size, state.ReadBits, state.Decode, state.ReaderBitlenLeft, state.result_buffer
		local dictionary = state.dictionary
		local dict_string_table
		local dict_strlen
		local buffer_end = 1
		if dictionary and not buffer[0] then
			dict_string_table = dictionary.string_table
			dict_strlen = dictionary.strlen
			buffer_end = -dict_strlen + 1
			for i = 0, (-dict_strlen + 1) < -257 and -257 or (-dict_strlen + 1), -1 do
				buffer[i] = _byte_to_char[dict_string_table[dict_strlen + i]]
			end
		end
		repeat
			local symbol = Decode(lcodes_codec_bitlens, lcodes_codec_symbols, lcodes_codec_min_bitlen)
			if symbol < 0 or symbol > 285 then
				return -10
			elseif symbol < 256 then
				buffer_size = buffer_size + 1
				buffer[buffer_size] = _byte_to_char[symbol]
			elseif symbol > 256 then
				symbol = symbol - 256
				local bitlen = _literal_dehydrate_code_to_base_len[symbol]
				bitlen = (symbol >= 8) and (bitlen + ReadBits(_literal_dehydrate_code_to_extra_bitlen[symbol]))
					or bitlen
				symbol = Decode(dcodes_codec_bitlens, dcodes_codec_symbols, dcodes_codec_min_bitlen)
				if symbol < 0 or symbol > 29 then
					return -10
				end
				local dist = _dist_dehydrate_code_to_base_dist[symbol]
				dist = (dist > 4) and (dist + ReadBits(_dist_dehydrate_code_to_extra_bitlen[symbol])) or dist
				local char_buffer_index = buffer_size - dist + 1
				if char_buffer_index < buffer_end then
					return -11
				end
				if char_buffer_index >= -257 then
					for _ = 1, bitlen do
						buffer_size = buffer_size + 1
						buffer[buffer_size] = buffer[char_buffer_index]
						char_buffer_index = char_buffer_index + 1
					end
				else
					char_buffer_index = dict_strlen + char_buffer_index
					for _ = 1, bitlen do
						buffer_size = buffer_size + 1
						buffer[buffer_size] = _byte_to_char[dict_string_table[char_buffer_index]]
						char_buffer_index = char_buffer_index + 1
					end
				end
			end
			if ReaderBitlenLeft() < 0 then
				return 2
			end
			if buffer_size >= 65536 then
				result_buffer[#result_buffer + 1] = table_concat(buffer, "", 1, 32768)
				for i = 32769, buffer_size do
					buffer[i - 32768] = buffer[i]
				end
				buffer_size = buffer_size - 32768
				buffer[buffer_size + 1] = nil
			end
		until symbol == 256
		state.buffer_size = buffer_size
		return 0
	end
	local function DecompressStoreBlock(state)
		local buffer, buffer_size, ReadBits, ReadBytes, ReaderBitlenLeft, SkipToByteBoundary, result_buffer =
			state.buffer,
			state.buffer_size,
			state.ReadBits,
			state.ReadBytes,
			state.ReaderBitlenLeft,
			state.SkipToByteBoundary,
			state.result_buffer
		SkipToByteBoundary()
		local bytelen = ReadBits(16)
		if ReaderBitlenLeft() < 0 then
			return 2
		end
		local bytelenComp = ReadBits(16)
		if ReaderBitlenLeft() < 0 then
			return 2
		end
		if bytelen % 256 + bytelenComp % 256 ~= 255 then
			return -2
		end
		if (bytelen - bytelen % 256) / 256 + (bytelenComp - bytelenComp % 256) / 256 ~= 255 then
			return -2
		end
		buffer_size = ReadBytes(bytelen, buffer, buffer_size)
		if buffer_size < 0 then
			return 2
		end
		if buffer_size >= 65536 then
			result_buffer[#result_buffer + 1] = table_concat(buffer, "", 1, 32768)
			for i = 32769, buffer_size do
				buffer[i - 32768] = buffer[i]
			end
			buffer_size = buffer_size - 32768
			buffer[buffer_size + 1] = nil
		end
		state.buffer_size = buffer_size
		return 0
	end
	local function DecompressFixBlock(state)
		return DecodeUntilEndOfBlock(
			state,
			_fix_block_literal_codec_bitlen_count,
			_fix_block_literal_codec_to_dehydrate_code,
			7,
			_fix_block_dist_codec_bitlen_count,
			_fix_block_dist_codec_to_dehydrate_code,
			5
		)
	end
	local function DecompressDynamicBlock(state)
		local ReadBits, Decode = state.ReadBits, state.Decode
		local nlen = ReadBits(5) + 257
		local ndist = ReadBits(5) + 1
		local ncode = ReadBits(4) + 4
		if nlen > 286 or ndist > 30 then
			return -3
		end
		local rle_codes_codec_bitlens = {}
		for i = 1, ncode do
			rle_codes_codec_bitlens[_rle_codes_codec_bitlen_order[i]] = ReadBits(3)
		end
		local rle_codes_err, rle_codes_codec_bitlen_counts, rle_codes_codec_symbols, rle_codes_codec_min_bitlen =
			GetcodecForDecode(rle_codes_codec_bitlens, 18, 7)
		if rle_codes_err ~= 0 then
			return -4
		end
		local lcodes_codec_bitlens = {}
		local dcodes_codec_bitlens = {}
		local index = 0
		while index < nlen + ndist do
			local symbol
			local bitlen
			symbol = Decode(rle_codes_codec_bitlen_counts, rle_codes_codec_symbols, rle_codes_codec_min_bitlen)
			if symbol < 0 then
				return symbol
			elseif symbol < 16 then
				if index < nlen then
					lcodes_codec_bitlens[index] = symbol
				else
					dcodes_codec_bitlens[index - nlen] = symbol
				end
				index = index + 1
			else
				bitlen = 0
				if symbol == 16 then
					if index == 0 then
						return -5
					end
					if index - 1 < nlen then
						bitlen = lcodes_codec_bitlens[index - 1]
					else
						bitlen = dcodes_codec_bitlens[index - nlen - 1]
					end
					symbol = 3 + ReadBits(2)
				elseif symbol == 17 then
					symbol = 3 + ReadBits(3)
				else
					symbol = 11 + ReadBits(7)
				end
				if index + symbol > nlen + ndist then
					return -6
				end
				while symbol > 0 do
					symbol = symbol - 1
					if index < nlen then
						lcodes_codec_bitlens[index] = bitlen
					else
						dcodes_codec_bitlens[index - nlen] = bitlen
					end
					index = index + 1
				end
			end
		end
		if (lcodes_codec_bitlens[256] or 0) == 0 then
			return -9
		end
		local lcodes_err, lcodes_codec_bitlen_counts, lcodes_codec_symbols, lcodes_codec_min_bitlen =
			GetcodecForDecode(lcodes_codec_bitlens, nlen - 1, 15)
		if
			lcodes_err ~= 0
			and (lcodes_err < 0 or nlen ~= (lcodes_codec_bitlen_counts[0] or 0) + (lcodes_codec_bitlen_counts[1] or 0))
		then
			return -7
		end
		local dcodes_err, dcodes_codec_bitlen_counts, dcodes_codec_symbols, dcodes_codec_min_bitlen =
			GetcodecForDecode(dcodes_codec_bitlens, ndist - 1, 15)
		if
			dcodes_err ~= 0
			and (dcodes_err < 0 or ndist ~= (dcodes_codec_bitlen_counts[0] or 0) + (dcodes_codec_bitlen_counts[1] or 0))
		then
			return -8
		end
		return DecodeUntilEndOfBlock(
			state,
			lcodes_codec_bitlen_counts,
			lcodes_codec_symbols,
			lcodes_codec_min_bitlen,
			dcodes_codec_bitlen_counts,
			dcodes_codec_symbols,
			dcodes_codec_min_bitlen
		)
	end
	local function rehydrate(state)
		local ReadBits = state.ReadBits
		local is_last_block
		while not is_last_block do
			is_last_block = (ReadBits(1) == 1)
			local block_type = ReadBits(2)
			local status
			if block_type == 0 then
				status = DecompressStoreBlock(state)
			elseif block_type == 1 then
				status = DecompressFixBlock(state)
			elseif block_type == 2 then
				status = DecompressDynamicBlock(state)
			else
				return nil, -1
			end
			if status ~= 0 then
				return nil, status
			end
		end
		state.result_buffer[#state.result_buffer + 1] = table_concat(state.buffer, "", 1, state.buffer_size)
		local result = table_concat(state.result_buffer)
		return result
	end
	local function DecompressdehydrateInternal(str, dictionary)
		local state = CreateDecompressState(str, dictionary)
		local result, status = rehydrate(state)
		if not result then
			return nil, status
		end
		local bitlen_left = state.ReaderBitlenLeft()
		local bytelen_left = (bitlen_left - bitlen_left % 8) / 8
		return result, bytelen_left
	end
	local function DecompressZlibInternal(str, dictionary)
		local state = CreateDecompressState(str, dictionary)
		local ReadBits = state.ReadBits
		local CMF = ReadBits(8)
		if state.ReaderBitlenLeft() < 0 then
			return nil, 2
		end
		local CM = CMF % 16
		local CINFO = (CMF - CM) / 16
		if CM ~= 8 then
			return nil, -12
		end
		if CINFO > 7 then
			return nil, -13
		end
		local FLG = ReadBits(8)
		if state.ReaderBitlenLeft() < 0 then
			return nil, 2
		end
		if (CMF * 256 + FLG) % 31 ~= 0 then
			return nil, -14
		end
		local FDIST = ((FLG - FLG % 32) / 32 % 2)
		local FLEVEL = ((FLG - FLG % 64) / 64 % 4)
		if FDIST == 1 then
			if not dictionary then
				return nil, -16
			end
			local byte3 = ReadBits(8)
			local byte2 = ReadBits(8)
			local byte1 = ReadBits(8)
			local byte0 = ReadBits(8)
			local actual_adler32 = byte3 * 16777216 + byte2 * 65536 + byte1 * 256 + byte0
			if state.ReaderBitlenLeft() < 0 then
				return nil, 2
			end
			if not IsEqualAdler32(actual_adler32, dictionary.adler32) then
				return nil, -17
			end
		end
		local result, status = rehydrate(state)
		if not result then
			return nil, status
		end
		state.SkipToByteBoundary()
		local adler_byte0 = ReadBits(8)
		local adler_byte1 = ReadBits(8)
		local adler_byte2 = ReadBits(8)
		local adler_byte3 = ReadBits(8)
		if state.ReaderBitlenLeft() < 0 then
			return nil, 2
		end
		local adler32_expected = adler_byte0 * 16777216 + adler_byte1 * 65536 + adler_byte2 * 256 + adler_byte3
		local adler32_actual = zstd:Adler32(result)
		if not IsEqualAdler32(adler32_expected, adler32_actual) then
			return nil, -15
		end
		local bitlen_left = state.ReaderBitlenLeft()
		local bytelen_left = (bitlen_left - bitlen_left % 8) / 8
		return result, bytelen_left
	end
	function zstd:Decompressdehydrate(str)
		local arg_valid, arg_err = IsValidArguments(str)
		if not arg_valid then
			error(("Usage: zstd:Decompressdehydrate(str): " .. arg_err), 2)
		end
		return DecompressdehydrateInternal(str)
	end
	function zstd:DecompressdehydrateWithDict(str, dictionary)
		local arg_valid, arg_err = IsValidArguments(str, true, dictionary)
		if not arg_valid then
			error(("Usage: zstd:DecompressdehydrateWithDict(str, dictionary): " .. arg_err), 2)
		end
		return DecompressdehydrateInternal(str, dictionary)
	end
	function zstd:DecompressZlib(str)
		local arg_valid, arg_err = IsValidArguments(str)
		if not arg_valid then
			error(("Usage: zstd:DecompressZlib(str): " .. arg_err), 2)
		end
		return DecompressZlibInternal(str)
	end
	function zstd:DecompressZlibWithDict(str, dictionary)
		local arg_valid, arg_err = IsValidArguments(str, true, dictionary)
		if not arg_valid then
			error(("Usage: zstd:DecompressZlibWithDict(str, dictionary): " .. arg_err), 2)
		end
		return DecompressZlibInternal(str, dictionary)
	end
	do
		_fix_block_literal_codec_bitlen = {}
		for sym = 0, 143 do
			_fix_block_literal_codec_bitlen[sym] = 8
		end
		for sym = 144, 255 do
			_fix_block_literal_codec_bitlen[sym] = 9
		end
		for sym = 256, 279 do
			_fix_block_literal_codec_bitlen[sym] = 7
		end
		for sym = 280, 287 do
			_fix_block_literal_codec_bitlen[sym] = 8
		end
		_fix_block_dist_codec_bitlen = {}
		for dist = 0, 31 do
			_fix_block_dist_codec_bitlen[dist] = 5
		end
		local status
		status, _fix_block_literal_codec_bitlen_count, _fix_block_literal_codec_to_dehydrate_code =
			GetcodecForDecode(_fix_block_literal_codec_bitlen, 287, 9)
		assert(status == 0)
		status, _fix_block_dist_codec_bitlen_count, _fix_block_dist_codec_to_dehydrate_code =
			GetcodecForDecode(_fix_block_dist_codec_bitlen, 31, 5)
		assert(status == 0)
		_fix_block_literal_codec_code =
			GetcodecCodeFromBitlen(_fix_block_literal_codec_bitlen_count, _fix_block_literal_codec_bitlen, 287, 9)
		_fix_block_dist_codec_code =
			GetcodecCodeFromBitlen(_fix_block_dist_codec_bitlen_count, _fix_block_dist_codec_bitlen, 31, 5)
	end
	local _gsub_escape_table = {
		["\000"] = "%z",
		["("] = "%(",
		[")"] = "%)",
		["."] = "%.",
		["%"] = "%%",
		["+"] = "%+",
		["-"] = "%-",
		["*"] = "%*",
		["?"] = "%?",
		["["] = "%[",
		["]"] = "%]",
		["^"] = "%^",
		["$"] = "%$",
	}
	local function escape_for_gsub(str)
		return str:gsub("([%z%(%)%.%%%+%-%*%?%[%]%^%$])", _gsub_escape_table)
	end
	function zstd:CreateCodec(reserved_chars, escape_chars, map_chars)
		if type(reserved_chars) ~= "string" or type(escape_chars) ~= "string" or type(map_chars) ~= "string" then
			error(
				"Usage: zstd:CreateCodec(reserved_chars,"
					.. " escape_chars, map_chars):"
					.. " All arguments must be string.",
				2
			)
		end
		if escape_chars == "" then
			return nil, "No escape characters supplied."
		end
		if #reserved_chars < #map_chars then
			return nil,
				"The number of reserved characters must be" .. " at least as many as the number of mapped chars."
		end
		if reserved_chars == "" then
			return nil, "No characters to encode."
		end
		local encode_bytes = reserved_chars .. escape_chars .. map_chars
		local taken = {}
		for i = 1, #encode_bytes do
			local byte = string_byte(encode_bytes, i, i)
			if taken[byte] then
				return nil,
					"There must be no duplicate characters in the"
						.. " concatenation of reserved_chars, escape_chars and"
						.. " map_chars."
			end
			taken[byte] = true
		end
		local decode_patterns = {}
		local decode_repls = {}
		local encode_search = {}
		local encode_translate = {}
		if #map_chars > 0 then
			local decode_search = {}
			local decode_translate = {}
			for i = 1, #map_chars do
				local from = string_sub(reserved_chars, i, i)
				local to = string_sub(map_chars, i, i)
				encode_translate[from] = to
				encode_search[#encode_search + 1] = from
				decode_translate[to] = from
				decode_search[#decode_search + 1] = to
			end
			decode_patterns[#decode_patterns + 1] = "([" .. escape_for_gsub(table_concat(decode_search)) .. "])"
			decode_repls[#decode_repls + 1] = decode_translate
		end
		local escape_char_index = 1
		local escape_char = string_sub(escape_chars, escape_char_index, escape_char_index)
		local r = 0
		local decode_search = {}
		local decode_translate = {}
		for i = 1, #encode_bytes do
			local c = string_sub(encode_bytes, i, i)
			if not encode_translate[c] then
				while r >= 256 or taken[r] do
					r = r + 1
					if r > 255 then
						decode_patterns[#decode_patterns + 1] = escape_for_gsub(escape_char)
							.. "(["
							.. escape_for_gsub(table_concat(decode_search))
							.. "])"
						decode_repls[#decode_repls + 1] = decode_translate
						escape_char_index = escape_char_index + 1
						escape_char = string_sub(escape_chars, escape_char_index, escape_char_index)
						r = 0
						decode_search = {}
						decode_translate = {}
						if not escape_char or escape_char == "" then
							return nil, "Out of escape characters."
						end
					end
				end
				local char_r = _byte_to_char[r]
				encode_translate[c] = escape_char .. char_r
				encode_search[#encode_search + 1] = c
				decode_translate[char_r] = c
				decode_search[#decode_search + 1] = char_r
				r = r + 1
			end
			if i == #encode_bytes then
				decode_patterns[#decode_patterns + 1] = escape_for_gsub(escape_char)
					.. "(["
					.. escape_for_gsub(table_concat(decode_search))
					.. "])"
				decode_repls[#decode_repls + 1] = decode_translate
			end
		end
		local codec = {}
		local encode_pattern = "([" .. escape_for_gsub(table_concat(encode_search)) .. "])"
		local encode_repl = encode_translate
		function codec:Encode(str)
			if type(str) ~= "string" then
				error(("Usage: codec:Encode(str):" .. " 'str' - string expected got '%s'."):format(type(str)), 2)
			end
			return string_gsub(str, encode_pattern, encode_repl)
		end
		local decode_tblsize = #decode_patterns
		local decode_fail_pattern = "([" .. escape_for_gsub(reserved_chars) .. "])"
		function codec:Decode(str)
			if type(str) ~= "string" then
				error(("Usage: codec:Decode(str):" .. " 'str' - string expected got '%s'."):format(type(str)), 2)
			end
			if string_find(str, decode_fail_pattern) then
				return nil
			end
			for i = 1, decode_tblsize do
				str = string_gsub(str, decode_patterns[i], decode_repls[i])
			end
			return str
		end
		return codec
	end
	local _addon_channel_codec
	local function GenerateWoWAddonChannelCodec()
		return zstd:CreateCodec("\000", "\001", "")
	end
	function zstd:EncodeForWoWAddonChannel(str)
		if type(str) ~= "string" then
			error(
				("Usage: zstd:EncodeForWoWAddonChannel(str):" .. " 'str' - string expected got '%s'."):format(type(str)),
				2
			)
		end
		if not _addon_channel_codec then
			_addon_channel_codec = GenerateWoWAddonChannelCodec()
		end
		return _addon_channel_codec:Encode(str)
	end
	function zstd:DecodeForWoWAddonChannel(str)
		if type(str) ~= "string" then
			error(
				("Usage: zstd:DecodeForWoWAddonChannel(str):" .. " 'str' - string expected got '%s'."):format(type(str)),
				2
			)
		end
		if not _addon_channel_codec then
			_addon_channel_codec = GenerateWoWAddonChannelCodec()
		end
		return _addon_channel_codec:Decode(str)
	end
	local function GenerateWoWChatChannelCodec()
		local r = {}
		for i = 128, 255 do
			r[#r + 1] = _byte_to_char[i]
		end
		local reserved_chars = "sS\000\010\013\124%" .. table_concat(r)
		return zstd:CreateCodec(reserved_chars, "\029\031", "\015\020")
	end
	local _chat_channel_codec
	function zstd:EncodeForWoWChatChannel(str)
		if type(str) ~= "string" then
			error(
				("Usage: zstd:EncodeForWoWChatChannel(str):" .. " 'str' - string expected got '%s'."):format(type(str)),
				2
			)
		end
		if not _chat_channel_codec then
			_chat_channel_codec = GenerateWoWChatChannelCodec()
		end
		return _chat_channel_codec:Encode(str)
	end
	function zstd:DecodeForWoWChatChannel(str)
		if type(str) ~= "string" then
			error(
				("Usage: zstd:DecodeForWoWChatChannel(str):" .. " 'str' - string expected got '%s'."):format(type(str)),
				2
			)
		end
		if not _chat_channel_codec then
			_chat_channel_codec = GenerateWoWChatChannelCodec()
		end
		return _chat_channel_codec:Decode(str)
	end
	local _byte_to_6bit_char = {
		[0] = "a",
		"b",
		"c",
		"d",
		"e",
		"f",
		"g",
		"h",
		"i",
		"j",
		"k",
		"l",
		"m",
		"n",
		"o",
		"p",
		"q",
		"r",
		"s",
		"t",
		"u",
		"v",
		"w",
		"x",
		"y",
		"z",
		"A",
		"B",
		"C",
		"D",
		"E",
		"F",
		"G",
		"H",
		"I",
		"J",
		"K",
		"L",
		"M",
		"N",
		"O",
		"P",
		"Q",
		"R",
		"S",
		"T",
		"U",
		"V",
		"W",
		"X",
		"Y",
		"Z",
		"0",
		"1",
		"2",
		"3",
		"4",
		"5",
		"6",
		"7",
		"8",
		"9",
		"(",
		")",
	}
	local _6bit_to_byte = {
		[97] = 0,
		[98] = 1,
		[99] = 2,
		[100] = 3,
		[101] = 4,
		[102] = 5,
		[103] = 6,
		[104] = 7,
		[105] = 8,
		[106] = 9,
		[107] = 10,
		[108] = 11,
		[109] = 12,
		[110] = 13,
		[111] = 14,
		[112] = 15,
		[113] = 16,
		[114] = 17,
		[115] = 18,
		[116] = 19,
		[117] = 20,
		[118] = 21,
		[119] = 22,
		[120] = 23,
		[121] = 24,
		[122] = 25,
		[65] = 26,
		[66] = 27,
		[67] = 28,
		[68] = 29,
		[69] = 30,
		[70] = 31,
		[71] = 32,
		[72] = 33,
		[73] = 34,
		[74] = 35,
		[75] = 36,
		[76] = 37,
		[77] = 38,
		[78] = 39,
		[79] = 40,
		[80] = 41,
		[81] = 42,
		[82] = 43,
		[83] = 44,
		[84] = 45,
		[85] = 46,
		[86] = 47,
		[87] = 48,
		[88] = 49,
		[89] = 50,
		[90] = 51,
		[48] = 52,
		[49] = 53,
		[50] = 54,
		[51] = 55,
		[52] = 56,
		[53] = 57,
		[54] = 58,
		[55] = 59,
		[56] = 60,
		[57] = 61,
		[40] = 62,
		[41] = 63,
	}
	function zstd:EncodeForPrint(str)
		if type(str) ~= "string" then
			error(("Usage: zstd:EncodeForPrint(str):" .. " 'str' - string expected got '%s'."):format(type(str)), 2)
		end
		local strlen = #str
		local strlenMinus2 = strlen - 2
		local i = 1
		local buffer = {}
		local buffer_size = 0
		while i <= strlenMinus2 do
			local x1, x2, x3 = string_byte(str, i, i + 2)
			i = i + 3
			local cache = x1 + x2 * 256 + x3 * 65536
			local b1 = cache % 64
			cache = (cache - b1) / 64
			local b2 = cache % 64
			cache = (cache - b2) / 64
			local b3 = cache % 64
			local b4 = (cache - b3) / 64
			buffer_size = buffer_size + 1
			buffer[buffer_size] = _byte_to_6bit_char[b1]
				.. _byte_to_6bit_char[b2]
				.. _byte_to_6bit_char[b3]
				.. _byte_to_6bit_char[b4]
		end
		local cache = 0
		local cache_bitlen = 0
		while i <= strlen do
			local x = string_byte(str, i, i)
			cache = cache + x * _pow2[cache_bitlen]
			cache_bitlen = cache_bitlen + 8
			i = i + 1
		end
		while cache_bitlen > 0 do
			local bit6 = cache % 64
			buffer_size = buffer_size + 1
			buffer[buffer_size] = _byte_to_6bit_char[bit6]
			cache = (cache - bit6) / 64
			cache_bitlen = cache_bitlen - 6
		end
		return table_concat(buffer)
	end
	function zstd:DecodeForPrint(str)
		if type(str) ~= "string" then
			error(("Usage: zstd:DecodeForPrint(str):" .. " 'str' - string expected got '%s'."):format(type(str)), 2)
		end
		str = str:gsub("^[%c ]+", "")
		str = str:gsub("[%c ]+$", "")
		local strlen = #str
		if strlen == 1 then
			return nil
		end
		local strlenMinus3 = strlen - 3
		local i = 1
		local buffer = {}
		local buffer_size = 0
		while i <= strlenMinus3 do
			local x1, x2, x3, x4 = string_byte(str, i, i + 3)
			x1 = _6bit_to_byte[x1]
			x2 = _6bit_to_byte[x2]
			x3 = _6bit_to_byte[x3]
			x4 = _6bit_to_byte[x4]
			if not (x1 and x2 and x3 and x4) then
				return nil
			end
			i = i + 4
			local cache = x1 + x2 * 64 + x3 * 4096 + x4 * 262144
			local b1 = cache % 256
			cache = (cache - b1) / 256
			local b2 = cache % 256
			local b3 = (cache - b2) / 256
			buffer_size = buffer_size + 1
			buffer[buffer_size] = _byte_to_char[b1] .. _byte_to_char[b2] .. _byte_to_char[b3]
		end
		local cache = 0
		local cache_bitlen = 0
		while i <= strlen do
			local x = string_byte(str, i, i)
			x = _6bit_to_byte[x]
			if not x then
				return nil
			end
			cache = cache + x * _pow2[cache_bitlen]
			cache_bitlen = cache_bitlen + 6
			i = i + 1
		end
		while cache_bitlen >= 8 do
			local byte = cache % 256
			buffer_size = buffer_size + 1
			buffer[buffer_size] = _byte_to_char[byte]
			cache = (cache - byte) / 256
			cache_bitlen = cache_bitlen - 8
		end
		return table_concat(buffer)
	end
	local function InternalClearCache()
		_chat_channel_codec = nil
		_addon_channel_codec = nil
	end
	zstd.internals = {
		LoadStringToTable = LoadStringToTable,
		IsValidDictionary = IsValidDictionary,
		IsEqualAdler32 = IsEqualAdler32,
		_byte_to_6bit_char = _byte_to_6bit_char,
		_6bit_to_byte = _6bit_to_byte,
		InternalClearCache = InternalClearCache,
	}
	return zstd
end)()
crypt.compress = function(data, configs)
	return compression:CompressZlib(data, configs)
end
crypt.decompress = function(data)
	return compression:DecompressZlib(data)
end
crypt.deflate = {
	compress = function(data, configs)
		return compression:Compressdehydrate(data, configs)
	end,
	decompress = function(data)
		return compression:Decompressdehydrate(data)
	end,
}
crypt.zlib = { compress = crypt.compress, decompress = crypt.decompress }
return crypt
