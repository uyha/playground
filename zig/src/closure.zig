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
        const param_attrs: [len]std.lang.Type.Fn.ParamAttributes = @splat(.{});

        pub const Erased = *const @Fn(
            &param_types,
            &param_attrs,
            info.return_type.?,
            info.attrs,
        );

        pub fn erased(_: *const Self) Erased {
            return comptime switch (len) {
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
                else => @compileError(""),
            };
        }
    };
}
pub fn closure(context: anytype, callback: anytype) Closure(@TypeOf(context), callback) {
    return .{ .context = context };
}

pub const Message = struct { a: usize };

pub const MessageSource = struct {
    contexts: std.ArrayList(*const anyopaque),
    callbacks: std.ArrayList(Callback),

    pub const empty: MessageSource = .{ .contexts = .empty, .callbacks = .empty };

    pub const Callback = *const fn (*const anyopaque, message: Message) void;

    pub fn deinit(self: *MessageSource, gpa: std.mem.Allocator) void {
        self.contexts.deinit(gpa);
        self.callbacks.deinit(gpa);
    }

    pub fn onMessage(
        self: *MessageSource,
        gpa: std.mem.Allocator,
        context: *const anyopaque,
        callback: Callback,
    ) !void {
        try self.contexts.append(gpa, context);
        errdefer _ = self.contexts.pop();

        try self.callbacks.append(gpa, callback);
    }

    pub fn invoke(self: *const MessageSource, message: Message) void {
        for (self.contexts.items, self.callbacks.items) |context, callback| {
            callback(context, message);
        }
    }
};

pub fn main(init: std.process.Init) !void {
    const c = closure(.{ .a = 1 }, struct {
        fn f(ctx: anytype, message: Message) void {
            std.debug.print("{} {}\n", .{ ctx, message });
        }
    }.f);
    const d = closure(.{ .b = 1 }, struct {
        fn f(ctx: anytype, message: Message) void {
            std.debug.print("{} {}\n", .{ ctx, message });
        }
    }.f);

    var source: MessageSource = .empty;
    defer source.deinit(init.gpa);

    try source.onMessage(init.gpa, &c, c.erased());
    try source.onMessage(init.gpa, &d, d.erased());

    source.invoke(.{ .a = 1 });
    source.invoke(.{ .a = 2 });
}

const std = @import("std");
