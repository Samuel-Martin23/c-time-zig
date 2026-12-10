const std: type = @import("std");

const c_time: type = @import("c_time");

pub fn main(init: std.process.Init) !void {
    const allocator: std.mem.Allocator = init.gpa;

    const time: i64 = c_time.time();
    const s: [:0]const u8 = try c_time.cTimeAllocSentinel(allocator, time, 0);
    defer allocator.free(s);

    std.debug.print("{s}", .{s});
}
