const std: type = @import("std");

const c_time: type = @import("c_time");

pub fn main() !void {
    var buf: [64]u8 = undefined;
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

    const s: []u8 = try c_time.ascTime(buf[0..], date_time);
    std.debug.print("{s}", .{s});
}
