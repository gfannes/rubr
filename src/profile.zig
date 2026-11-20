const std = @import("std");

pub fn now(io: std.Io) std.Io.Timestamp {
    return std.Io.Clock.now(.real, io);
}

const Timestamp = i128;

const Measurement = struct {
    pub const Self = @This();

    name: ?[]const u8 = null,
    sum: Timestamp = 0,
    max: Timestamp = 0,
};

const Descriptor = struct {
    ix: usize,
    name: ?[]const u8 = null,
};

pub const Scope = struct {
    const Self = @This();

    a: std.mem.Allocator,
    io: std.Io,

    ix: usize = 0,
    start_ts: std.Io.Timestamp = undefined,

    measurements: []?Measurement = &.{},
    running: bool = false,

    pub fn init(self: *Self, max_measurements: usize) !void {
        self.deinit();
        self.measurements = try self.a.alloc(?Measurement, max_measurements);
        for (self.measurements) |*m|
            m.* = .{};
    }

    pub fn deinit(self: *Self) void {
        self.a.free(self.measurements);
        self.measurements = &.{};
    }

    pub fn start(self: *Self, desc: Descriptor) !void {
        self.running = true;
        try self.setup_(desc, now(self.io));
    }

    pub fn stop(self: *Self) !void {
        try self.mark(.{ .ix = self.ix });
        self.running = false;
    }

    pub fn mark(self: *Self, desc: Descriptor) !void {
        if (!self.running)
            return error.NotRunning;

        const now_ts = now(self.io);

        var m = self.measurements[self.ix].?;
        {
            const elapse_ns = self.start_ts.durationTo(now_ts).nanoseconds;
            m.sum += elapse_ns;
            m.max = @max(m.max, elapse_ns);
        }
        self.measurements[self.ix] = m;

        try self.setup_(desc, now_ts);
    }

    pub fn measurement(self: Self, ix: usize) !?Measurement {
        if (self.running)
            return error.StillRunning;
        return self.measurements[ix];
    }

    pub fn format(self: Self, w: *std.Io.Writer) !void {
        for (self.measurements, 0..) |maybe_measurement, ix| {
            if (maybe_measurement) |m| {
                try w.print("[Measurement]", .{});
                const Local = struct {
                    fn print(ts: Timestamp, desc: []const u8, ww: *std.Io.Writer) !void {
                        const a = @divFloor(ts, 1_000_000_000);
                        const b = ts - a * 1_000_000_000;
                        try ww.print("({s}:{}.{:0>9.9}s)", .{ desc, a, @as(u64, @intCast(b)) });
                    }
                };
                try Local.print(m.sum, "sum", w);
                try Local.print(m.max, "max", w);
                if (m.name) |name|
                    try w.print("(name:{s})", .{name});
                try w.print("(ix:{})\n", .{ix});
                try w.flush();
            }
        }
    }

    fn setup_(self: *Self, desc: Descriptor, now_ts: std.Io.Timestamp) !void {
        if (desc.ix >= self.measurements.len)
            return error.OutOfRange;

        if (self.measurements[desc.ix]) |*m| {
            if (desc.name) |name| {
                if (m.name) |m_name| {
                    if (!std.mem.eql(u8, name, m_name))
                        return error.NameMismatch;
                } else {
                    m.name = name;
                }
            }
        } else {
            self.measurements[desc.ix] = Measurement{ .name = desc.name };
        }

        self.ix = desc.ix;
        self.start_ts = now_ts;
    }
};

test "profile.Scope" {
    const ut = std.testing;

    {
        var s: Scope = .{ .a = ut.allocator, .io = ut.io };
        try s.init(2);
        defer s.deinit();

        try s.start(.{ .ix = 0 });
        std.debug.print("0\n", .{});
        try s.mark(.{ .ix = 1 });
        std.debug.print("1\n", .{});
        try s.mark(.{ .ix = 0, .name = "all" });
        std.debug.print("0\n", .{});
        try s.stop();

        std.debug.print("{f}\n", .{s});
    }
}
