pub inline fn comptimeKnown(value: anytype) bool {
    const v: struct { u8, @TypeOf(value) } = .{ 0, value };
    return @TypeOf("0"[0..v.@"0"]) == *const [0]u8;
}

pub inline fn inlineAssert(ok: bool) void {
    if (comptimeKnown(ok)) {
        comptime if (!ok) {
            unreachable;
        };
    } else if (!ok) {
        unreachable;
    }
}

inline fn checkSliceLength(slice: []const u8) void {
    inlineAssert(slice.len >= 8);
}

pub fn main(init: Init) !void {
    _ = &init;

    var random = std.Random.DefaultPrng.init(
        @bitCast(Clock.boot.now(init.io).toMicroseconds()),
    );
    const rng = random.random();

    const ptr = if (rng.boolean()) "1234567" else "12345678";
    const coerced: []const u8 = ptr;
    checkSliceLength(coerced); // runtime unreachable

    // const slice: []const u8 = "";
    // checkSliceLength(slice); // comptime unreachable
    //
    // checkSliceLength(&.{}); // comptime unreachable
}

const std = @import("std");
const Io = std.Io;
const Clock = Io.Clock;
const Init = std.process.Init;
