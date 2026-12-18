#pragma once

#include "core/os/mutex.h"
#include "core/os/os.h"
#include "core/templates/hash_map.h"
#include "core/variant/variant.h"

namespace GLES3 {
// Reuse only successful program-binary extractions. The caller invalidates an
// entry before deleting its GL program; the owner separates renderer instances.
// This is an optional cache of bytes, not a second GL context or compiler.
class GLBinarySnapshots {
	struct Key {
		const void *owner = nullptr;
		uint32_t program = 0;
		bool operator==(const Key &p_other) const {
			return owner == p_other.owner && program == p_other.program;
		}
	};
	struct Hasher {
		static uint32_t hash(const Key &p_key) {
			return hash_murmur3_one_32(p_key.program, hash_murmur3_one_64(uint64_t(uintptr_t(p_key.owner))));
		}
	};
	struct Entry {
		PackedByteArray bytes;
		uint32_t format = 0;
		uint64_t last_used = 0;
	};
	Mutex mutex;
	HashMap<Key, Entry, Hasher> entries;
	uint64_t clock = 0;
	uint64_t resident_bytes = 0;
	uint64_t hits = 0;
	uint64_t misses = 0;
	uint64_t evictions = 0;
	static constexpr uint64_t CAPACITY = 32 * 1024 * 1024;

public:
	static bool enabled() {
		static const bool enabled = OS::get_singleton()->get_environment("GODOT_NG_REUSE_GL_BINARIES") == "1";
		return enabled;
	}
	static GLBinarySnapshots &instance() {
		static GLBinarySnapshots cache;
		return cache;
	}
	bool get(const void *p_owner, uint32_t p_program, PackedByteArray &r_bytes, uint32_t &r_format) {
		MutexLock lock(mutex);
		Entry *entry = entries.getptr(Key{ p_owner, p_program });
		if (!entry) {
			misses++;
			return false;
		}
		entry->last_used = ++clock;
		r_bytes = entry->bytes;
		r_format = entry->format;
		hits++;
		return true;
	}
	void put(const void *p_owner, uint32_t p_program, const PackedByteArray &p_bytes, uint32_t p_format) {
		if (p_bytes.is_empty() || uint64_t(p_bytes.size()) > CAPACITY) {
			return;
		}
		MutexLock lock(mutex);
		const Key key{ p_owner, p_program };
		if (const Entry *old = entries.getptr(key)) {
			resident_bytes -= old->bytes.size();
			entries.erase(key);
		}
		while (resident_bytes + p_bytes.size() > CAPACITY) {
			auto oldest = entries.begin();
			for (auto it = entries.begin(); it != entries.end(); ++it) {
				if (it->value.last_used < oldest->value.last_used) {
					oldest = it;
				}
			}
			resident_bytes -= oldest->value.bytes.size();
			entries.erase(oldest->key);
			evictions++;
		}
		Entry entry;
		entry.bytes = p_bytes;
		entry.format = p_format;
		entry.last_used = ++clock;
		entries.insert(key, entry);
		resident_bytes += p_bytes.size();
	}
	void erase(const void *p_owner, uint32_t p_program) {
		MutexLock lock(mutex);
		const Key key{ p_owner, p_program };
		if (const Entry *entry = entries.getptr(key)) {
			resident_bytes -= entry->bytes.size();
			entries.erase(key);
		}
	}
	String stats() {
		MutexLock lock(mutex);
		return vformat("resident=%d capacity=%d entries=%d hits=%d misses=%d evictions=%d", resident_bytes, CAPACITY, entries.size(), hits, misses, evictions);
	}
};
} // namespace GLES3
