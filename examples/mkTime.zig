const std: type = @import("std");

const c_time: type = @import("c_time");

pub fn main() void {
    var date_time: c_time.DateTime = c_time.DateTime{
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

    std.debug.print("{d}\n", .{c_time.mkTime(&date_time)});
}
