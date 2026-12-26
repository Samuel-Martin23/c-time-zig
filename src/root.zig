const std: type = @import("std");

const cdef: type = @import("c_time_header");

pub const clocks_per_sec: i32 = @intCast(cdef.CLOCKS_PER_SEC);

pub const YearConversionError: type = error{
    YearOutOfRange,
};

pub const TimeConversionError: type = error{
    ConversionFailed,
};

pub const FormatError: type = error{
    NothingWritten,
};

pub const DayOfWeek: type = enum {
    sunday,
    monday,
    tuesday,
    wednesday,
    thursday,
    friday,
    saturday,
};

pub const Month: type = enum {
    january,
    february,
    march,
    april,
    may,
    june,
    july,
    august,
    september,
    october,
    november,
    december,
};

pub const DateTime: type = struct {
    sec: u6,
    min: u6,
    hour: u5,
    mday: u5,
    mon: u4,
    year: i32,
    wday: u3,
    yday: u9,
    isdst: i32,

    pub fn dayOfWeek(self: DateTime) DayOfWeek {
        return @fromBackingInt(@intCast(self.wday));
    }

    pub fn dayOfYear(self: DateTime) u9 {
        return self.yday + 1;
    }

    pub fn daysInMonth(self: DateTime) u5 {
        return switch (self.month()) {
            .january, .march, .may, .july, .august, .october, .december => 31,
            .april, .june, .september, .november => 30,
            .february => if (self.isLeapYear()) 29 else 28,
        };
    }

    pub fn daysInYear(self: DateTime) u9 {
        return if (self.isLeapYear()) 366 else 365;
    }

    pub fn month(self: DateTime) Month {
        return @fromBackingInt(@intCast(self.mon));
    }

    pub fn monthNumber(self: DateTime) u4 {
        return self.mon + 1;
    }

    pub fn yearBCE(self: DateTime) YearConversionError!u32 {
        const year: i64 = @as(i64, self.year) + 1900;

        if (year > 0) {
            return YearConversionError.YearOutOfRange;
        }

        const year_bce: i64 = 1 - year;
        if (year_bce > std.math.maxInt(u32)) {
            return YearConversionError.YearOutOfRange;
        }

        return @intCast(year_bce);
    }

    pub fn yearCE(self: DateTime) YearConversionError!u32 {
        const year: i64 = @as(i64, self.year) + 1900;

        if (year <= 0 or year > std.math.maxInt(u32)) {
            return YearConversionError.YearOutOfRange;
        }

        return @intCast(year);
    }

    pub fn isLeapYear(self: DateTime) bool {
        const year: i64 = @as(i64, self.year) + 1900;
        return (@rem(year, 4) == 0 and @rem(year, 100) != 0) or @rem(year, 400) == 0;
    }
};

pub fn ascTime(buf: []u8, date_time: DateTime) FormatError![:0]u8 {
    return try strFmtTime(buf, "%a %b %e %H:%M:%S %Y\n", date_time);
}

pub fn ascTimeAlloc(allocator: std.mem.Allocator, date_time: DateTime) (FormatError || std.mem.Allocator.Error)![]u8 {
    var buf: [64]u8 = undefined;
    const formatted: [:0]u8 = try ascTime(buf[0..], date_time);

    return try allocator.dupe(u8, formatted);
}

pub fn ascTimeAllocSentinel(allocator: std.mem.Allocator, date_time: DateTime, comptime sentinel: u8) (FormatError || std.mem.Allocator.Error)![:sentinel]u8 {
    var buf: [64]u8 = undefined;
    const formatted: [:0]u8 = try ascTime(buf[0..], date_time);

    return try allocator.dupeSentinel(u8, formatted, sentinel);
}

pub fn clock() i32 {
    return @intCast(cdef.clock());
}

pub fn cTime(buf: []u8, t: i64) (TimeConversionError || FormatError)![:0]u8 {
    return try ascTime(buf, try localTime(t));
}

pub fn cTimeAlloc(allocator: std.mem.Allocator, t: i64) (TimeConversionError || FormatError || std.mem.Allocator.Error)![]u8 {
    return try ascTimeAlloc(allocator, try localTime(t));
}

pub fn cTimeAllocSentinel(allocator: std.mem.Allocator, t: i64, comptime sentinel: u8) (TimeConversionError || FormatError || std.mem.Allocator.Error)![:sentinel]u8 {
    return try ascTimeAllocSentinel(allocator, try localTime(t), sentinel);
}

pub fn diffTime(t1: i64, t2: i64) f64 {
    return cdef.difftime(@intCast(t1), @intCast(t2));
}

pub fn gmTime(t: i64) TimeConversionError!DateTime {
    var tm: cdef.struct_tm = cdef.struct_tm{};

    if (@hasDecl(cdef, "_gmtime64_s")) {
        const casted_t: cdef.__time64_t = @intCast(t);

        if (cdef._gmtime64_s(&tm, &casted_t) != 0) {
            return TimeConversionError.ConversionFailed;
        }

        return dateTimeFromTm(&tm);
    }

    const casted_t: cdef.time_t = @intCast(t);

    if (cdef.gmtime_r(&casted_t, &tm) == null) {
        return TimeConversionError.ConversionFailed;
    }

    return dateTimeFromTm(&tm);
}

pub fn localTime(t: i64) TimeConversionError!DateTime {
    var tm: cdef.struct_tm = cdef.struct_tm{};

    if (@hasDecl(cdef, "_localtime64_s")) {
        const casted_t: cdef.__time64_t = @intCast(t);

        if (cdef._localtime64_s(&tm, &casted_t) != 0) {
            return TimeConversionError.ConversionFailed;
        }

        return dateTimeFromTm(&tm);
    }

    const casted_t: cdef.time_t = @intCast(t);

    if (cdef.localtime_r(&casted_t, &tm) == null) {
        return TimeConversionError.ConversionFailed;
    }

    return dateTimeFromTm(&tm);
}

pub fn mkTime(date_time: *DateTime) i64 {
    var tm: cdef.struct_tm = tmFromDateTime(date_time);
    const return_value: i64 = @intCast(cdef.mktime(&tm));

    date_time.* = dateTimeFromTm(&tm);

    return return_value;
}

pub fn strFmtTime(buf: []u8, format: [:0]const u8, date_time: DateTime) FormatError![:0]u8 {
    const tm: cdef.struct_tm = tmFromDateTime(&date_time);
    const bytes_written: usize = cdef.strftime(buf.ptr, buf.len, format.ptr, &tm);

    if (bytes_written == 0) {
        return FormatError.NothingWritten;
    }

    return buf[0..bytes_written :0];
}

pub fn strFmtTimeAlloc(
    allocator: std.mem.Allocator,
    format: [:0]const u8,
    date_time: DateTime,
) (std.mem.Allocator.Error || FormatError)![]u8 {
    var buf: []u8 = &.{};
    defer allocator.free(buf);

    const formatted: [:0]u8 = try fmtTimeAlloc(allocator, &buf, format, date_time);
    return try allocator.dupe(u8, formatted);
}

pub fn strFmtTimeAllocSentinel(
    allocator: std.mem.Allocator,
    format: [:0]const u8,
    date_time: DateTime,
    comptime sentinel: u8,
) (std.mem.Allocator.Error || FormatError)![:sentinel]u8 {
    var buf: []u8 = &.{};
    defer allocator.free(buf);

    const formatted: [:0]u8 = try fmtTimeAlloc(allocator, &buf, format, date_time);
    return try allocator.dupeSentinel(u8, formatted, sentinel);
}

pub fn time() i64 {
    return @intCast(cdef.time(null));
}

fn dateTimeFromTm(tm: *const cdef.struct_tm) DateTime {
    return DateTime{
        .sec = @intCast(tm.tm_sec),
        .min = @intCast(tm.tm_min),
        .hour = @intCast(tm.tm_hour),
        .mday = @intCast(tm.tm_mday),
        .mon = @intCast(tm.tm_mon),
        .year = @intCast(tm.tm_year),
        .wday = @intCast(tm.tm_wday),
        .yday = @intCast(tm.tm_yday),
        .isdst = @intCast(tm.tm_isdst),
    };
}

fn tmFromDateTime(date_time: *const DateTime) cdef.struct_tm {
    return cdef.struct_tm{
        .tm_sec = @intCast(date_time.sec),
        .tm_min = @intCast(date_time.min),
        .tm_hour = @intCast(date_time.hour),
        .tm_mday = @intCast(date_time.mday),
        .tm_mon = @intCast(date_time.mon),
        .tm_year = @intCast(date_time.year),
        .tm_wday = @intCast(date_time.wday),
        .tm_yday = @intCast(date_time.yday),
        .tm_isdst = @intCast(date_time.isdst),
    };
}

/// Based on the CPython implementation of `time.strftime`.
fn fmtTimeAlloc(
    allocator: std.mem.Allocator,
    buf: *[]u8,
    format: [:0]const u8,
    date_time: DateTime,
) (std.mem.Allocator.Error || FormatError)![:0]u8 {
    buf.* = try allocator.alloc(u8, 1024);

    while (true) {
        const formatted: [:0]u8 = strFmtTime(buf.*, format, date_time) catch |err| {
            if (buf.len < (format.len *| 256)) {
                if ((buf.len *| 2) > std.math.maxInt(isize)) {
                    return err;
                }

                buf.* = try allocator.realloc(buf.*, buf.len * 2);
                continue;
            }

            return err;
        };

        return formatted;
    }
}
