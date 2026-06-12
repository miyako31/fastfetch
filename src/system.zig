const std = @import("std");
const builtin = @import("builtin");
const linux = @import("linux.zig");

pub const SystemInfo = struct {
    os_name: []const u8,
    os_version: []const u8,
    hostname: []const u8,
    kernel: []const u8,
    uptime_seconds: u64,
    cpu_name: []const u8,
    cpu_count: u32,
    memory_total_mb: u64,
    memory_used_mb: u64,
    shell: []const u8,
    username: []const u8,

    pub fn deinit(self: *SystemInfo, allocator: std.mem.Allocator) void {
        allocator.free(self.os_name);
        allocator.free(self.os_version);
        allocator.free(self.hostname);
        allocator.free(self.kernel);
        allocator.free(self.cpu_name);
        allocator.free(self.shell);
        allocator.free(self.username);
    }
};

pub fn getSystemInfo(allocator: std.mem.Allocator) !SystemInfo {
    var info: SystemInfo = undefined;

    info.os_name = try getOSName(allocator);

    if (builtin.os.tag == .linux) {
        info.os_version = try linux.getOSVersionLinux(allocator);
        info.hostname = try linux.getHostnameLinux(allocator);
        info.kernel = try linux.getKernelVersionLinux(allocator);
        const cpu_info = try linux.getCPUInfoLinux(allocator);
        info.cpu_name = cpu_info.name;
        info.cpu_count = cpu_info.count;
        const mem_info = try linux.getMemoryInfoLinux(allocator);
        info.memory_total_mb = mem_info.total_mb;
        info.memory_used_mb = mem_info.total_mb - mem_info.available_mb;
    } else {
        info.os_version = try allocator.dupe(u8, "Unknown");
        info.hostname = try allocator.dupe(u8, "unknown");
        info.kernel = try allocator.dupe(u8, "Unknown");
        info.cpu_name = try allocator.dupe(u8, "Unknown CPU");
        info.cpu_count = @as(u32, @intCast(try std.Thread.getCpuCount()));
        info.memory_total_mb = 0;
        info.memory_used_mb = 0;
    }

    info.uptime_seconds = try getUptime();
    info.shell = try getShell(allocator);
    info.username = try getUsername(allocator);

    return info;
}

fn getOSName(allocator: std.mem.Allocator) ![]const u8 {
    return switch (builtin.os.tag) {
        .linux => try allocator.dupe(u8, "Linux"),
        .macos => try allocator.dupe(u8, "macOS"),
        .windows => try allocator.dupe(u8, "Windows"),
        .freebsd => try allocator.dupe(u8, "FreeBSD"),
        else => try allocator.dupe(u8, "Unknown"),
    };
}

fn getUptime() !u64 {
    if (builtin.os.tag == .linux) {
        const file = std.fs.openFileAbsolute("/proc/uptime", .{}) catch {
            return 0;
        };
        defer file.close();

        var buffer: [64]u8 = undefined;
        const bytes_read = file.readAll(&buffer) catch {
            return 0;
        };

        if (bytes_read > 0) {
            const line = buffer[0..bytes_read];
            if (std.mem.indexOf(u8, line, " ")) |idx| {
                const uptime_str = line[0..idx];
                if (std.fmt.parseFloat(f64, uptime_str)) |seconds| {
                    return @as(u64, @intFromFloat(seconds));
                } else |_| {
                    return 0;
                }
            }
        }
    }
    return 0;
}

fn getShell(allocator: std.mem.Allocator) ![]const u8 {
    if (std.process.getEnvVarOwned(allocator, "SHELL")) |shell| {
        if (std.mem.lastIndexOfScalar(u8, shell, '/')) |idx| {
            return allocator.dupe(u8, shell[idx + 1 ..]);
        }
        return shell;
    } else |_| {
        return try allocator.dupe(u8, "Unknown");
    }
}

fn getUsername(allocator: std.mem.Allocator) ![]const u8 {
    if (std.process.getEnvVarOwned(allocator, "USER")) |user| {
        return user;
    } else |_| {
        return try allocator.dupe(u8, "Unknown");
    }
}
