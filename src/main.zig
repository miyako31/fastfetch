const std = @import("std");
const builtin = @import("builtin");

const system = @import("system.zig");
const output = @import("output.zig");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    const stdout = std.io.getStdOut().writer();

    try stdout.print("fastfetch - Zig Rewrite\n", .{});
    try stdout.print("======================\n\n", .{});

    var info = try system.getSystemInfo(allocator);
    defer info.deinit(allocator);

    try output.displaySystemInfo(stdout, &info);
}
