// Unit test of the "Send and move to trash" rules (custom_send_trash_rules.h),
// run by CI against the patched tree like trust_rules_test.cpp.
#include "custom/custom_send_trash_rules.h"

#include <fcntl.h>
#include <unistd.h>

#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <thread>

using namespace Custom::SendTrash;
namespace fs = std::filesystem;

namespace {

int failures = 0;

void Expect(bool ok, const char *what) {
	if (!ok) {
		++failures;
		std::printf("FAIL: %s\n", what);
	}
}

void Write(const std::string &path, const char *text) {
	// File times tick with the kernel timer, step over one tick.
	std::this_thread::sleep_for(std::chrono::milliseconds(20));
	std::ofstream(path, std::ios::trunc) << text;
}

} // namespace

int main() {
	char pattern[] = "/tmp/send_trash_XXXXXX";
	const auto made = mkdtemp(pattern);
	if (!made) {
		return 1;
	}
	const auto dir = std::string(made);
	const auto a = dir + "/a.txt";
	const auto b = dir + "/b.txt";

	// What may be trashed at all
	Write(a, "one");
	const auto stamp = StampOf(a);
	Expect(stamp.valid, "regular file");
	Expect(!StampOf("").valid, "pasted image, no path");
	Expect(!StampOf(dir).valid, "folder");
	Expect(!StampOf(dir + "/none").valid, "missing file");
	fs::create_symlink(a, dir + "/link");
	Expect(!StampOf(dir + "/link").valid, "symlink");
	Expect(!Unchanged(dir + "/none", Stamp()), "no stamp never matches");

	// Changed since attached
	Expect(Unchanged(a, stamp), "untouched");
	std::ifstream(a).get();
	Expect(Unchanged(a, stamp), "only read");
	Write(a, "two");
	Expect(!Unchanged(a, stamp), "same size, other content");
	const auto times = StampOf(a);
	Write(a, "six");
	const timespec old[2] = {
		{ .tv_sec = 0, .tv_nsec = UTIME_OMIT },
		{ .tv_sec = time_t(times.modified / 1'000'000'000),
			.tv_nsec = long(times.modified % 1'000'000'000) },
	};
	utimensat(AT_FDCWD, a.c_str(), old, 0);
	Expect(StampOf(a).modified == times.modified, "mtime was put back");
	Expect(!Unchanged(a, times), "edited, mtime put back");
	const auto before = StampOf(a);
	Write(b, "six");
	fs::rename(b, a);
	Expect(!Unchanged(a, before), "replaced by another file");
	fs::remove(a);
	Expect(!Unchanged(a, before), "gone");

	// Released only on delivery, once
	auto batch = Batch();
	batch.add("x", stamp);
	batch.add("y", stamp);
	batch.add("y", stamp); // attached twice
	batch.add("pasted", Stamp());
	Expect(!batch.has("pasted"), "nothing to trash for a pasted image");
	Expect(!batch.delivered("other"), "a file of another send");
	Expect(batch.delivered("x") == stamp, "delivered");
	Expect(!batch.delivered("x"), "only once");
	Expect(!batch.delivered("y"), "second copy still uploading");
	Expect(!batch.empty(), "a cancelled copy keeps its file");
	Expect(batch.delivered("y") == stamp, "both copies delivered");
	Expect(batch.empty(), "all released");

	fs::remove_all(dir);
	if (failures) {
		std::printf("%d failure(s)\n", failures);
		return 1;
	}
	std::printf("ok: send and trash rules\n");
	return 0;
}
