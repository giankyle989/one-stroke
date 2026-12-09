class_name StateHash
extends RefCounted
## Checksum of a saved simulation state for desync detection (ADR 0006).
## 32-bit FNV-1a over each int64 taken as two unsigned 32-bit words, low word first. Every
## product is masked back to 32 bits, so no intermediate value overflows a 64-bit int.

const _OFFSET_BASIS: int = 2166136261  # not-tuning: FNV-1a 32-bit offset basis
const _PRIME: int = 16777619  # not-tuning: FNV-1a 32-bit prime
const _WORD_BITS: int = 32  # not-tuning: words are 32 bits
const _WORD_MASK: int = (1 << _WORD_BITS) - 1


static func of(data: PackedInt64Array) -> int:
	var h: int = _OFFSET_BASIS
	for value: int in data:
		h = ((h ^ (value & _WORD_MASK)) * _PRIME) & _WORD_MASK
		h = ((h ^ ((value >> _WORD_BITS) & _WORD_MASK)) * _PRIME) & _WORD_MASK
	return h
