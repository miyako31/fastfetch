const std = @import("std");
const system = @import("system.zig");

pub fn displaySystemInfo(writer: std.fs.File.Writer, info: *const system.SystemInfo) !void {
    try writer.print("OS:          {s}\n", .{info.os_name});
    try writer.print("Version:     {s}\n", .{info.os_version});
    try writer.print("Hostname:    {s}\n", .{info.hostname});
    try writer.print("Kernel:      {s}\n", .{info.kernel});
    try writer.print("Uptime:      {} seconds\n", .{info.uptime_seconds});
    try writer.print("CPU:         {s}\n", .{info.cpu_name});
    try writer.print("CPU Count:   {}\n", .{info.cpu_count});
    try writer.print("Memory:      {} MB / {} MB\n", .{ info.memory_used_mb, info.memory_total_mb });
    try writer.print("Shell:       {s}\n", .{info.shell});
    try writer.print("User:        {s}\n", .{info.username});
}
