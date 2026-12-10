const std: type = @import("std");

const c_time: type = @import("c_time");

pub fn main() void {
    var date_time: c_time.DateTime = c_time.DateTime{
        .year = 124,
        .mday = 1,
        .hour = 12,
    };

    std.debug.print("{d}\n", .{c_time.mkTime(&date_time)});
}
