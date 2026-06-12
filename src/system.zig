const std = @import("std");
const builtin = @import("builtin");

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

    // Get basic system information
    info.os_name = try getOSName(allocator);
    info.os_version = try getOSVersion(allocator);
    info.hostname = try getHostname(allocator);
    info.kernel = try getKernelVersion(allocator);
    info.uptime_seconds = try getUptime();
    info.cpu_name = try getCPUName(allocator);
    info.cpu_count = try getCPUCount();
    info.memory_total_mb = try getMemoryTotal();
    info.memory_used_mb = try getMemoryUsed();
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

fn getOSVersion(allocator: std.mem.Allocator) ![]const u8 {
    // TODO: Implement actual version detection
    return try allocator.dupe(u8, "Unknown");
}

fn getHostname(allocator: std.mem.Allocator) ![]const u8 {
    // TODO: Implement hostname detection
    return try allocator.dupe(u8, "unknown-host");
}

fn getKernelVersion(allocator: std.mem.Allocator) ![]const u8 {
    // TODO: Implement kernel version detection
    return try allocator.dupe(u8, "Unknown");
}

fn getUptime() !u64 {
    // TODO: Implement uptime detection
    return 0;
}

fn getCPUName(allocator: std.mem.Allocator) ![]const u8 {
    // TODO: Implement CPU name detection
    return try allocator.dupe(u8, "Unknown CPU");
}

fn getCPUCount() !u32 {
    return @as(u32, @intCast(try std.Thread.getCpuCount()));
}

fn getMemoryTotal() !u64 {
    // TODO: Implement memory detection
    return 0;
}

fn getMemoryUsed() !u64 {
    // TODO: Implement memory detection
    return 0;
}

fn getShell(allocator: std.mem.Allocator) ![]const u8 {
    // TODO: Implement shell detection
    return try allocator.dupe(u8, "Unknown");
}

fn getUsername(allocator: std.mem.Allocator) ![]const u8 {
    // TODO: Implement username detection
    return try allocator.dupe(u8, "Unknown");
}
