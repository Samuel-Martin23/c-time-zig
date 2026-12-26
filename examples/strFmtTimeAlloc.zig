const std: type = @import("std");

const c_time: type = @import("c_time");

pub fn main(init: std.process.Init) !void {
    const allocator: std.mem.Allocator = init.gpa;

    const date_time: c_time.DateTime = c_time.DateTime{
        .sec = 0,
        .min = 0,
        .hour = 12,
        .mday = 1,
        .mon = 0,
        .year = 124,
        .wday = 0,
        .yday = 0,
        .isdst = 0,
    };

    const s: []const u8 = try c_time.strFmtTimeAlloc(allocator, "%Y-%m-%d %H:%M", date_time);
    defer allocator.free(s);

    std.debug.print("{s}\n", .{s});
}
