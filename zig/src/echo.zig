pub fn main(init: std.process.Init) !void {
    var in: [512]u8 = @splat(0);
    var stdin_reader = std.Io.File.stdin().reader(init.io, &in);
    const reader: *std.Io.Reader = &stdin_reader.interface;

    var out: [512]u8 = @splat(0);
    var stdout_writer = std.Io.File.stdout().writer(init.io, &out);
    const writer: *std.Io.Writer = &stdout_writer.interface;

    while (reader.peekByte()) |c| : (_ = try reader.discard(.limited(1))) {
        try writer.writeByte(c);

        if (c == '\n') {
            try writer.flush();
        }
    } else |_| {}
    try writer.flush();
}

const std = @import("std");
