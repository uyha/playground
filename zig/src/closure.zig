pub fn Closure(Context: type, callback: anytype) type {
    return struct {
        context: Context,

        pub const Self = @This();

        const Callback = @TypeOf(callback);
        const info = @typeInfo(Callback).@"fn";
        const Return = info.return_type.?;
        const len = info.param_types.len;
        const param_types: [len]type = .{*const anyopaque} ++ types: {
            var types: [len - 1]type = undefined;
            for (1..len) |i| {
                types[i - 1] = info.param_types[i].?;
            }
            break :types types;
        };
        pub const Erased = *const @Fn(
            &param_types,
            &@splat(.{}),
            info.return_type.?,
            info.attrs,
        );

        pub fn erased(_: *const Self) Erased {
            return switch (len) {
                1 => struct {
                    fn f(ctx: *const anyopaque) Return {
                        const self: *const Self = @ptrCast(@alignCast(ctx));
                        return callback(self.context);
                    }
                }.f,
                2 => struct {
                    fn f(ctx: *const anyopaque, t1: param_types[1]) Return {
                        const self: *const Self = @ptrCast(@alignCast(ctx));
                        return callback(self.context, t1);
                    }
                }.f,
                3 => struct {
                    fn f(
                        ctx: *const anyopaque,
                        t1: param_types[1],
                        t2: param_types[2],
                    ) Return {
                        const self: *const Self = @ptrCast(@alignCast(ctx));
                        return callback(self.context, t1, t2);
                    }
                }.f,
                else => @compileError("Unsupported amount of parameters"),
            };
        }
    };
}
pub fn closure(context: anytype, callback: anytype) Closure(@TypeOf(context), callback) {
    return .{ .context = context };
}

pub const DataSource = struct {
    contexts: std.ArrayList(*const anyopaque),
    callbacks: std.ArrayList(Callback),

    pub const empty: DataSource = .{ .contexts = .empty, .callbacks = .empty };

    pub const Callback = *const fn (*const anyopaque, message: []const u8) void;

    pub fn deinit(self: *DataSource, gpa: std.mem.Allocator) void {
        self.contexts.deinit(gpa);
        self.callbacks.deinit(gpa);
    }

    pub fn onData(
        self: *DataSource,
        gpa: std.mem.Allocator,
        context: *const anyopaque,
        callback: Callback,
    ) !void {
        try self.contexts.append(gpa, context);
        errdefer _ = self.contexts.pop();

        try self.callbacks.append(gpa, callback);
    }

    pub fn invoke(self: *const DataSource, message: []const u8) void {
        for (self.contexts.items, self.callbacks.items) |context, callback| {
            callback(context, message);
        }
    }
};

pub fn main(init: std.process.Init) !void {
    var source: DataSource = .empty;
    defer source.deinit(init.gpa);

    var total: u8 = 0;
    const count = closure(&total, struct {
        fn f(ctx: *u8, message: []const u8) void {
            ctx.* += 1;
            std.debug.print("Received {s}, total {}\n", .{ message, ctx.* });
        }
    }.f);
    try source.onData(init.gpa, &count, count.erased());

    const announce = closure("closure", struct {
        fn f(ctx: []const u8, message: []const u8) void {
            std.debug.print("{s} received {s}\n", .{ ctx, message });
        }
    }.f);
    try source.onData(init.gpa, &announce, announce.erased());

    const annonymous = closure(.{ .some = .field }, struct {
        fn f(ctx: anytype, message: []const u8) void {
            std.debug.print("no name struct {} received {s}\n", .{ ctx, message });
        }
    }.f);
    try source.onData(init.gpa, &annonymous, annonymous.erased());

    source.invoke("hello");
    source.invoke("world");
}

const std = @import("std");
