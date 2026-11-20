const std = @import("std");
const Env = @import("Env.zig");

// Allocates everything on env.aa: no need for deinit() or lifetime management
pub const Args = struct {
    const Self = @This();

    a: std.mem.Allocator,
    argv: [][]const u8 = &.{},
    orig_len: ?usize = null,
    head: usize = 0,

    pub fn deinit(self: *Self) void {
        for (self.argv) |arg|
            self.a.free(arg);
        if (self.orig_len) |orig_len|
            self.argv.len = orig_len;
        self.a.free(self.argv);
    }

    pub fn setupFromOS(self: *Self, os_args: std.process.Args) !void {
        self.argv = try self.a.alloc([]const u8, os_args.vector.len);

        var it = try os_args.iterateAllocator(self.a);
        defer it.deinit();

        var ix: usize = 0;
        while (it.next()) |os_arg| : (ix += 1)
            self.argv[ix] = try self.a.dupe(u8, os_arg);

        // This is necessary for Windows: os_args.vector.len is too long.
        self.orig_len = self.argv.len;
        self.argv.len = ix;
    }
    pub fn setupFromData(self: *Self, argv: []const []const u8) !void {
        self.argv = try self.a.alloc([]const u8, argv.len);

        for (argv, 0..) |slice, ix|
            self.argv[ix] = try self.a.dupe(u8, slice);
    }

    pub fn pop(self: *Self) ?Arg {
        if (self.head == self.argv.len)
            return null;

        defer self.head += 1;
        return Arg{ .arg = self.argv[self.head] };
    }

    // Can only be called when there was something popped first
    pub fn unpop(self: *Self) void {
        if (self.head > 0)
            self.head -= 1;
    }
};

pub const Arg = struct {
    const Self = @This();

    arg: []const u8,

    pub fn is(self: Arg, sh: []const u8, lh: []const u8) bool {
        return std.mem.eql(u8, self.arg, sh) or std.mem.eql(u8, self.arg, lh);
    }

    pub fn as(self: Self, T: type) !T {
        return try std.fmt.parseInt(T, self.arg, 10);
    }
};

test "cli" {
    const ut = std.testing;

    var args: Args = .{ .a = ut.allocator };
    defer args.deinit();

    try args.setupFromData(&[_][]const u8{ "exe", "-h" });

    {
        const exe = args.pop() orelse unreachable;
        try ut.expectEqualSlices(u8, "exe", exe.arg);
        try ut.expectEqual(true, exe.is("exe", "exe"));
        try ut.expectEqual(false, exe.is("???", "???"));
    }

    args.unpop();

    {
        const exe = args.pop() orelse unreachable;
        try ut.expectEqualSlices(u8, "exe", exe.arg);
        try ut.expectEqual(true, exe.is("exe", "exe"));
        try ut.expectEqual(false, exe.is("???", "???"));
    }

    const help = args.pop() orelse unreachable;
    try ut.expectEqualSlices(u8, "-h", help.arg);
    try ut.expectEqual(true, help.is("-h", "--help"));
    try ut.expectEqual(true, help.is("--help", "-h"));
    try ut.expectEqual(false, help.is("-o", "--output"));

    try ut.expectEqual(null, args.pop());
    try ut.expectEqual(null, args.pop());
}
