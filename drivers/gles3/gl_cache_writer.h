#pragma once

#include "core/io/dir_access.h"
#include "core/io/file_access.h"
#include "core/os/os.h"
#include "core/os/semaphore.h"
#include "core/os/thread.h"

#ifdef WINDOWS_ENABLED
#include "drivers/windows/dir_access_windows.h"
#endif

namespace GLES3 {
class GLCacheWriter {
	Mutex mutex;
	Semaphore wake;
	Thread thread;
	HashMap<String, PackedByteArray> pending;
	String active_path;
	PackedByteArray active_data;
	int64_t queued_bytes = 0;
	bool stopping = false;

	static void run(void *p_data) {
		static_cast<GLCacheWriter *>(p_data)->drain();
	}

	void drain() {
		while (true) {
			wake.wait();
			String path;
			PackedByteArray data;
			{
				MutexLock lock(mutex);
				if (pending.is_empty()) {
					if (stopping) {
						return;
					}
					continue;
				}
				auto first = pending.begin();
				path = first->key;
				data = first->value;
				queued_bytes -= data.size();
				pending.erase(path);
				active_path = path;
				active_data = data;
			}
			publish(path, data);
			MutexLock lock(mutex);
			active_path = String();
			active_data.clear();
		}
	}

	static Error replace_snapshot(const String &p_from, const String &p_to) {
#ifdef WINDOWS_ENABLED
		Ref<DirAccessWindows> directory = DirAccess::create_for_path(p_from);
		return directory->replace_file(p_from, p_to);
#else
		return DirAccess::rename_absolute(p_from, p_to);
#endif
	}

	static void publish(const String &p_path, const PackedByteArray &p_data) {
		// Publish only complete snapshots. Readers can still use the previous cache.
		const String tmp = p_path + "." + itos(OS::get_singleton()->get_process_id()) + ".tmp";
		Ref<FileAccess> file = FileAccess::open(tmp, FileAccess::WRITE);
		if (file.is_null()) {
			return;
		}
		bool ok = file->store_buffer(p_data);
		file->flush();
		ok = ok && file->get_error() == OK;
		file.unref();
		// A buffered flush may fail without updating FileAccess::get_error().
		if (!ok || FileAccess::get_size(tmp) != p_data.size() || replace_snapshot(tmp, p_path) != OK) {
			DirAccess::remove_absolute(tmp);
		}
	}

public:
	static GLCacheWriter &instance() {
		static GLCacheWriter writer;
		return writer;
	}

	static bool enabled() {
#ifdef THREADS_ENABLED
		static const bool enabled = OS::get_singleton()->get_environment("GODOT_NG_ASYNC_GL_CACHE") == "1";
		return enabled;
#else
		return false;
#endif
	}

	PackedByteArray latest(const String &p_path) {
		MutexLock lock(mutex);
		if (const PackedByteArray *newest = pending.getptr(p_path)) {
			return *newest;
		}
		return active_path == p_path ? active_data : PackedByteArray();
	}

	bool enqueue(const String &p_path, const PackedByteArray &p_data) {
		MutexLock lock(mutex);
		if (!thread.is_started()) {
			stopping = false;
			thread.start(run, this);
		}
		PackedByteArray *old = pending.getptr(p_path);
		const int64_t delta = p_data.size() - (old ? old->size() : 0);
		// Cache misses are preferable to unbounded growth on slow storage.
		if (queued_bytes + delta > 96 * 1024 * 1024) {
			return false;
		}
		queued_bytes += delta;
		if (old) {
			*old = p_data;
		} else {
			pending.insert(p_path, p_data);
			wake.post();
		}
		return true;
	}

	void finish() {
		if (thread.is_started()) {
			{
				MutexLock lock(mutex);
				stopping = true;
			}
			wake.post();
			thread.wait_to_finish();
		}
	}
};
} // namespace GLES3
