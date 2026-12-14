pub fn rand(io: std.Io) !void {
    try std.Io.File.stdout().writeStreamingAll(io, "Hello, World!\n");

    var random = std.Random.DefaultPrng.init(
        @bitCast(std.Io.Clock.boot.now(io).toMicroseconds()),
    );
    const rng = random.random();

    var a: u8 = 0;
    var b: u8 = 0;

    (&(if (rng.boolean()) a else b)).* += 1;
    std.debug.print("{} {}\n", .{ a, b });
}

pub fn errdef() !void {
    errdefer std.debug.print("error defered\n", .{});

    const result: error{A}!void = error.A;

    // return result;
    return try result;
}
pub fn main(init: Init) !void {
    _ = &init;

    std.debug.print("{}\n", .{@TypeOf("abc".*)});
}

const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;
const Clock = Io.Clock;
const Init = std.process.Init;
