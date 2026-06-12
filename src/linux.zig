const std = @import("std");
const builtin = @import("builtin");

/// Read /proc/cpuinfo and extract CPU information
pub fn getCPUInfoLinux(allocator: std.mem.Allocator) !struct { name: []const u8, count: u32 } {
    var result = struct { name: []const u8, count: u32 }{
        .name = try allocator.dupe(u8, "Unknown CPU"),
        .count = 0,
    };

    const file = std.fs.openFileAbsolute("/proc/cpuinfo", .{}) catch |err| {
        std.debug.print("Warning: Could not open /proc/cpuinfo: {}\n", .{err});
        result.count = @as(u32, @intCast(try std.Thread.getCpuCount()));
        return result;
    };
    defer file.close();

    var buf_reader = std.io.bufferedReader(file.reader());
    const reader = buf_reader.reader();

    var buffer: [1024]u8 = undefined;
    var cpu_name: ?[]const u8 = null;
    var cpu_count: u32 = 0;
    var seen_cpus = std.AutoHashMap(u32, void).init(allocator);
    defer seen_cpus.deinit();

    while (reader.readUntilDelimiterOrEof(&buffer, '\n') catch null) |line| {
        if (std.mem.startsWith(u8, line, "model name")) {
            if (std.mem.indexOf(u8, line, ":")) |idx| {
                const name_part = std.mem.trim(u8, line[idx + 1 ..], " \t\r");
                if (cpu_name == null) {
                    cpu_name = try allocator.dupe(u8, name_part);
                }
            }
        } else if (std.mem.startsWith(u8, line, "processor")) {
            if (std.mem.indexOf(u8, line, ":")) |idx| {
                const proc_str = std.mem.trim(u8, line[idx + 1 ..], " \t\r");
                if (std.fmt.parseInt(u32, proc_str, 10)) |proc_id| {
                    try seen_cpus.put(proc_id, {});
                } else |_| {}
            }
        }
    }

    if (cpu_name) |name| {
        allocator.free(result.name);
        result.name = name;
    }

    result.count = @as(u32, @intCast(seen_cpus.count()));
    if (result.count == 0) {
        result.count = @as(u32, @intCast(try std.Thread.getCpuCount()));
    }

    return result;
}

/// Read /proc/meminfo and extract memory information
pub fn getMemoryInfoLinux(allocator: std.mem.Allocator) !struct { total_mb: u64, available_mb: u64 } {
    var result = struct { total_mb: u64, available_mb: u64 }{
        .total_mb = 0,
        .available_mb = 0,
    };

    const file = std.fs.openFileAbsolute("/proc/meminfo", .{}) catch |err| {
        std.debug.print("Warning: Could not open /proc/meminfo: {}\n", .{err});
        return result;
    };
    defer file.close();

    var buf_reader = std.io.bufferedReader(file.reader());
    const reader = buf_reader.reader();

    var buffer: [256]u8 = undefined;

    while (reader.readUntilDelimiterOrEof(&buffer, '\n') catch null) |line| {
        if (std.mem.startsWith(u8, line, "MemTotal:")) {
            if (std.mem.indexOf(u8, line, ":")) |idx| {
                const value_str = std.mem.trim(u8, line[idx + 1 ..], " \t\r");
                // Remove "kB" suffix and convert to MB
                const kb_str = if (std.mem.endsWith(u8, value_str, "kB"))
                    value_str[0 .. value_str.len - 2]
                else
                    value_str;
                if (std.fmt.parseInt(u64, std.mem.trim(u8, kb_str, " \t"), 10)) |kb| {
                    result.total_mb = kb / 1024;
                } else |_| {}
            }
        } else if (std.mem.startsWith(u8, line, "MemAvailable:")) {
            if (std.mem.indexOf(u8, line, ":")) |idx| {
                const value_str = std.mem.trim(u8, line[idx + 1 ..], " \t\r");
                const kb_str = if (std.mem.endsWith(u8, value_str, "kB"))
                    value_str[0 .. value_str.len - 2]
                else
                    value_str;
                if (std.fmt.parseInt(u64, std.mem.trim(u8, kb_str, " \t"), 10)) |kb| {
                    result.available_mb = kb / 1024;
                } else |_| {}
            }
        }
    }

    return result;
}

/// Read /etc/os-release and extract OS version information
pub fn getOSVersionLinux(allocator: std.mem.Allocator) ![]const u8 {
    var paths = [_][]const u8{ "/etc/os-release", "/usr/lib/os-release" };

    for (paths) |path| {
        const file = std.fs.openFileAbsolute(path, .{}) catch continue;
        defer file.close();

        var buf_reader = std.io.bufferedReader(file.reader());
        const reader = buf_reader.reader();

        var buffer: [512]u8 = undefined;
        var version_id: ?[]const u8 = null;
        var pretty_name: ?[]const u8 = null;

        while (reader.readUntilDelimiterOrEof(&buffer, '\n') catch null) |line| {
            if (std.mem.startsWith(u8, line, "VERSION_ID=")) {
                if (std.mem.indexOf(u8, line, "=")) |idx| {
                    var value = line[idx + 1 ..];
                    if (value.len > 0 and value[0] == '"') {
                        value = value[1..];
                    }
                    if (value.len > 0 and value[value.len - 1] == '"') {
                        value = value[0 .. value.len - 1];
                    }
                    version_id = try allocator.dupe(u8, value);
                }
            } else if (std.mem.startsWith(u8, line, "PRETTY_NAME=")) {
                if (std.mem.indexOf(u8, line, "=")) |idx| {
                    var value = line[idx + 1 ..];
                    if (value.len > 0 and value[0] == '"') {
                        value = value[1..];
                    }
                    if (value.len > 0 and value[value.len - 1] == '"') {
                        value = value[0 .. value.len - 1];
                    }
                    pretty_name = try allocator.dupe(u8, value);
                }
            }
        }

        if (pretty_name) |name| {
            if (version_id) |vid| {
                allocator.free(vid);
            }
            return name;
        }
        if (version_id) |vid| {
            return vid;
        }
    }

    return try allocator.dupe(u8, "Unknown Linux");
}

/// Get kernel version from uname or /proc/version
pub fn getKernelVersionLinux(allocator: std.mem.Allocator) ![]const u8 {
    // Try reading from /proc/version first
    const file = std.fs.openFileAbsolute("/proc/version", .{}) catch {
        return try allocator.dupe(u8, "Unknown");
    };
    defer file.close();

    var buffer: [256]u8 = undefined;
    const bytes_read = file.readAll(&buffer) catch {
        return try allocator.dupe(u8, "Unknown");
    };

    if (bytes_read > 0) {
        // Extract version string (usually starts with "Linux version")
        const line = buffer[0..bytes_read];
        if (std.mem.indexOf(u8, line, "version")) |idx| {
            var end = idx + 8;
            while (end < line.len and line[end] != ' ') : (end += 1) {}
            if (end > idx + 8) {
                const version_str = std.mem.trim(u8, line[idx + 8 .. end], " \t\r\n");
                return try allocator.dupe(u8, version_str);
            }
        }
    }

    return try allocator.dupe(u8, "Unknown");
}

/// Get hostname from /etc/hostname
pub fn getHostnameLinux(allocator: std.mem.Allocator) ![]const u8 {
    const file = std.fs.openFileAbsolute("/etc/hostname", .{}) catch {
        return try allocator.dupe(u8, "unknown");
    };
    defer file.close();

    var buffer: [256]u8 = undefined;
    const bytes_read = file.readAll(&buffer) catch {
        return try allocator.dupe(u8, "unknown");
    };

    if (bytes_read > 0) {
        const hostname = std.mem.trim(u8, buffer[0..bytes_read], " \t\r\n");
        return try allocator.dupe(u8, hostname);
    }

    return try allocator.dupe(u8, "unknown");
}
