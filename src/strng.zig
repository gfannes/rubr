// &todo Support avoiding escaping with balanced brackets
// &todo Implement escaping
// &todo Support creating file/folder tree for UTs (mod+cli)
// &todo Create spec
// - Support for post-body attributes?

const std = @import("std");

pub const Strange = struct {
    const Self = @This();

    // For performance, we use two pointers iso a slice: popping at the front does not require a len update.
    begin: [*]const u8,
    end: [*]const u8,

    pub fn init(content: []const u8) Self {
        return .{ .begin = content.ptr, .end = content.ptr + content.len };
    }

    const empty_slice: []const u8 = &.{};
    pub fn clear(self: *Self) void {
        self.begin = empty_slice.ptr;
        self.end = empty_slice.ptr;
    }

    pub fn empty(self: Self) bool {
        return self.begin == self.end;
    }
    pub fn size(self: Self) usize {
        return self.end - self.begin;
    }

    pub fn str(self: Self) []const u8 {
        return self.begin[0..self.size()];
    }

    pub fn front(self: Self) ?u8 {
        if (self.empty())
            return null;
        return self.begin[0];
    }
    pub fn back(self: Self) ?u8 {
        const s = self.size();
        if (s == 0)
            return null;
        return self.begin[s - 1];
    }

    pub fn popAll(self: *Self) ?[]const u8 {
        if (self.empty())
            return null;
        defer self.clear();
        return self.str();
    }

    pub fn popMany(self: *Self, ch: u8) usize {
        const s = self.size();
        for (0..s) |ix| {
            if (self.begin[ix] != ch) {
                self._popFront(ix);
                return ix;
            }
        }
        defer self.clear();
        return self.size();
    }
    pub fn popManyBack(self: *Self, ch: u8) usize {
        var count: usize = 0;
        {
            var s = self.size();
            while (s > 0 and self.begin[s - 1] == ch) {
                s -= 1;
                count += 1;
            }
        }
        self._popBack(count);
        return count;
    }

    // Pops ch as well but won't include this in the return slice
    pub fn popTo(self: *Self, ch: u8) ?[]const u8 {
        if (std.mem.indexOfScalar(u8, self.str(), ch)) |ix| {
            defer self._popFront(ix + 1);
            return self.begin[0..ix];
        } else {
            return null;
        }
    }

    pub fn popChar(self: *Self, ch: u8) bool {
        if (!self.empty() and self.begin[0] == ch) {
            self._popFront(1);
            return true;
        }
        return false;
    }
    pub fn popCharBack(self: *Self, ch: u8) bool {
        const s = self.size();
        if (s > 0 and self.begin[s - 1] == ch) {
            self._popBack(1);
            return true;
        }
        return false;
    }

    pub fn popOne(self: *Self) ?u8 {
        if (self.empty())
            return null;
        defer self._popFront(1);
        return self.begin[0];
    }
    pub fn popOneBack(self: *Self) ?u8 {
        const s = self.size();
        if (s == 0)
            return null;
        defer self._popBack(1);
        return self.begin[s - 1];
    }

    pub fn popStr(self: *Self, s: []const u8) bool {
        if (!std.mem.startsWith(u8, self.str(), s))
            return false;
        self._popFront(s.len);
        return true;
    }
    pub fn popStrBack(self: *Self, s: []const u8) bool {
        if (!std.mem.endsWith(u8, self.str(), s))
            return false;
        self._popBack(s.len);
        return true;
    }

    pub fn popLine(self: *Self) ?[]const u8 {
        if (self.empty())
            return null;

        var line = self.str();
        if (std.mem.indexOfScalar(u8, line, '\n')) |ix| {
            line.len = if (ix > 0 and line[ix - 1] == '\r') ix - 1 else ix;
            self._popFront(ix + 1);
        } else {
            self.clear();
        }

        return line;
    }

    pub fn popInt(self: *Self, T: type) ?T {
        // Find number of chars comprising number
        var slice = self.str();
        for (slice, 0..) |ch, ix| {
            switch (ch) {
                '0'...'9', '-', '+' => {},
                else => {
                    slice.len = ix;
                    break;
                },
            }
        }
        if (std.fmt.parseInt(T, slice, 10) catch null) |v| {
            self._popFront(slice.len);
            return v;
        }
        return null;
    }

    pub fn popIntMaxCount(self: *Self, T: type, max_count: usize) ?T {
        // Find number of chars comprising number
        const count = @min(max_count, self.size());
        var slice = self.begin[0..count];
        for (slice, 0..) |ch, ix| {
            switch (ch) {
                '0'...'9' => {},
                '-', '+' => if (ix > 0) {
                    slice.len = ix;
                    break;
                },
                else => {
                    slice.len = ix;
                    break;
                },
            }
        }
        if (std.fmt.parseInt(T, slice, 10) catch null) |v| {
            self._popFront(slice.len);
            return v;
        }
        return null;
    }

    pub fn popFront(self: *Self, count: usize) ?[]const u8 {
        if (self.size() < count)
            return null;
        defer self._popFront(count);
        return self.begin[0..count];
    }
    pub fn popBack(self: *Self, count: usize) ?[]const u8 {
        const s = self.size();
        if (s < count)
            return null;
        defer self._popBack(count);
        return self.begin[s - count .. s];
    }

    fn _popFront(self: *Self, count: usize) void {
        self.begin += count;
    }
    fn _popBack(self: *Self, count: usize) void {
        self.end -= count;
    }
};

test "Strange.empty Strange.size" {
    const ut = std.testing;

    const strange: Strange = .init("abc");
    try ut.expectEqual(false, strange.empty());
    try ut.expectEqual(3, strange.size());
}

test "Strange.popLine" {
    const ut = std.testing;

    var strange: Strange = .init("abc\ndef\r\nghi");
    if (strange.popLine()) |line| {
        try ut.expectEqualSlices(u8, "abc", line);
    } else unreachable;
    if (strange.popLine()) |line| {
        try ut.expectEqualSlices(u8, "def", line);
    } else unreachable;
    if (strange.popLine()) |line| {
        try ut.expectEqualSlices(u8, "ghi", line);
    } else unreachable;
    if (strange.popLine()) |_| unreachable;
    try ut.expectEqual(true, strange.empty());
}

test "Strange.popChar" {
    const ut = std.testing;

    var strange: Strange = .init("abc");
    try ut.expectEqual(true, strange.popChar('a'));
    try ut.expectEqual(false, strange.popChar('a'));
    try ut.expectEqual(true, strange.popChar('b'));
    try ut.expectEqual(true, strange.popChar('c'));
    try ut.expectEqual(false, strange.popChar('c'));
}

test "Strange.popCharBack" {
    const ut = std.testing;

    var strange: Strange = .init("abc");
    try ut.expectEqual(true, strange.popCharBack('c'));
    try ut.expectEqual(false, strange.popCharBack('c'));
    try ut.expectEqual(true, strange.popCharBack('b'));
    try ut.expectEqual(true, strange.popCharBack('a'));
    try ut.expectEqual(false, strange.popCharBack('a'));
}

test "Strange.popOne" {
    const ut = std.testing;

    var strange: Strange = .init("abc");
    try ut.expectEqual('a', strange.popOne());
    try ut.expectEqual('b', strange.popOne());
    try ut.expectEqual('c', strange.popOne());
    try ut.expectEqual(null, strange.popOne());
}

test "Strange.popOneBack" {
    const ut = std.testing;

    var strange: Strange = .init("abc");
    try ut.expectEqual('c', strange.popOneBack());
    try ut.expectEqual('b', strange.popOneBack());
    try ut.expectEqual('a', strange.popOneBack());
    try ut.expectEqual(null, strange.popOneBack());
}

test "Strange.popStr" {
    const ut = std.testing;

    var strange: Strange = .init("abc");
    try ut.expectEqual(true, strange.popStr("ab"));
    try ut.expectEqual(false, strange.popStr("ab"));
    try ut.expectEqual(true, strange.popStr("c"));
    try ut.expectEqual(false, strange.popStr("c"));
}

test "Strange.popStrBack" {
    const ut = std.testing;

    var strange: Strange = .init("abc");
    try ut.expectEqual(true, strange.popStrBack("bc"));
    try ut.expectEqual(false, strange.popStrBack("bc"));
    try ut.expectEqual(true, strange.popStrBack("a"));
    try ut.expectEqual(false, strange.popStrBack("a"));
}

test "Strange.popInt" {
    const ut = std.testing;

    const scns = [_]struct { []const u8, ?i32 }{ .{ "42", 42 }, .{ "-42", -42 }, .{ "+42", 42 }, .{ "not a number", null }, .{ "42 ", 42 } };
    for (scns) |scn| {
        const str, const exp = scn;
        var strange: Strange = .init(str);
        try ut.expectEqual(exp, strange.popInt(i32));
    }
}

test "Strange.popIntMaxCount" {
    const ut = std.testing;

    const scns = [_]struct { []const u8, usize, ?i32 }{ .{ "42", 2, 42 }, .{ "42", 1, 4 }, .{ "123", 2, 12 }, .{ "1-", 2, 1 } };
    for (scns) |scn| {
        const str, const max_count, const exp = scn;
        var strange: Strange = .init(str);
        try ut.expectEqual(exp, strange.popIntMaxCount(i32, max_count));
    }
}

test "Strange.popTo Strange.popAll" {
    const ut = std.testing;

    var strange: Strange = .init("abc");
    if (strange.popTo('b')) |part| {
        try ut.expectEqualSlices(u8, "a", part);
        try ut.expectEqualSlices(u8, "c", strange.str());
    } else unreachable;
}

test "Strange.popMany" {
    const ut = std.testing;

    var strange: Strange = .init("abbc");
    try ut.expectEqual(0, strange.popMany('z'));
    try ut.expectEqual(1, strange.popMany('a'));
    try ut.expectEqual(0, strange.popMany('a'));
    try ut.expectEqual(2, strange.popMany('b'));
    try ut.expectEqual(0, strange.popMany('b'));
    try ut.expectEqual(1, strange.popMany('c'));
    try ut.expectEqual(0, strange.popMany('c'));
}

test "Strange.popManyBack" {
    const ut = std.testing;

    var strange: Strange = .init("abbc");
    try ut.expectEqual(0, strange.popManyBack('z'));
    try ut.expectEqual(1, strange.popManyBack('c'));
    try ut.expectEqual(0, strange.popManyBack('c'));
    try ut.expectEqual(2, strange.popManyBack('b'));
    try ut.expectEqual(0, strange.popManyBack('b'));
    try ut.expectEqual(1, strange.popManyBack('a'));
    try ut.expectEqual(0, strange.popManyBack('a'));
}

test "Strange.front Strange.back" {
    const ut = std.testing;

    var strange: Strange = .init("abc");
    try ut.expectEqual(@as(?u8, 'a'), strange.front());
    try ut.expectEqual(@as(?u8, 'c'), strange.back());
    _ = strange.popAll();
    try ut.expectEqual(@as(?u8, null), strange.front());
    try ut.expectEqual(@as(?u8, null), strange.back());
}

test "Strange.popFront" {
    const ut = std.testing;

    var strange: Strange = .init("abc");
    try ut.expectEqual(null, strange.popFront(4));
    try ut.expectEqualStrings("ab", strange.popFront(2) orelse return error.TestFailed);
    try ut.expectEqualStrings("c", strange.popFront(1) orelse return error.TestFailed);
    try ut.expectEqual(null, strange.popFront(1));
}

test "Strange.popBack" {
    const ut = std.testing;

    var strange: Strange = .init("abc");
    try ut.expectEqual(null, strange.popBack(4));
    try ut.expectEqualStrings("bc", strange.popBack(2) orelse return error.TestFailed);
    try ut.expectEqualStrings("a", strange.popBack(1) orelse return error.TestFailed);
    try ut.expectEqual(null, strange.popBack(1));
}
