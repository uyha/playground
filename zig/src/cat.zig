pub fn main(init: std.process.Init) !void {
    var in: [512]u8 = @splat(0);
    var out: [512]u8 = @splat(0);

    var stdout_writer = std.Io.File.stdout().writer(init.io, &out);
    const writer = &stdout_writer.interface;

    var cwd = try std.Io.Dir.cwd().openDir(init.io, ".", .{});

    var args = init.minimal.args.iterate();
    _ = args.next();
    while (args.next()) |arg| {
        var file = try cwd.openFile(init.io, arg, .{});
        defer file.close(init.io);

        var file_reader = file.reader(init.io, &in);

        const reader = &file_reader.interface;

        while (reader.peekByte()) |c| {
            try writer.writeByte(c);
            _ = try reader.discard(.limited(1));
        } else |_| {
            continue;
        }
    }

    try writer.flush();
}

const std = @import("std");
