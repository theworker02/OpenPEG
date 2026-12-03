// SPDX-License-Identifier: LGPL-2.1-or-later
//! Original, allocator-free multimedia primitives for OpenPEG.

const std = @import("std");

pub const abi_version: u32 = 1;

pub const Error = error{InvalidTimeBase};

pub const MediaType = enum {
    video,
    audio,
    subtitle,
    data,
    attachment,
};

pub const TimeBase = struct {
    num: i32,
    den: i32,

    pub fn init(num: i32, den: i32) Error!TimeBase {
        if (num <= 0 or den <= 0) return error.InvalidTimeBase;
        return .{ .num = num, .den = den };
    }

    pub fn seconds(self: TimeBase, timestamp: i64) f64 {
        return @as(f64, @floatFromInt(timestamp)) *
            @as(f64, @floatFromInt(self.num)) /
            @as(f64, @floatFromInt(self.den));
    }
};

pub const PacketFlags = packed struct(u8) {
    key: bool = false,
    corrupt: bool = false,
    discard: bool = false,
    trusted: bool = false,
    reserved: u4 = 0,
};

pub const Packet = struct {
    data: []const u8,
    stream_index: u32,
    pts: ?i64 = null,
    dts: ?i64 = null,
    duration: i64 = 0,
    flags: PacketFlags = .{},

    pub fn isKeyframe(self: Packet) bool {
        return self.flags.key;
    }
};

pub const Frame = struct {
    media_type: MediaType,
    pts: ?i64 = null,
    duration: i64 = 0,
    width: ?u32 = null,
    height: ?u32 = null,
    sample_rate: ?u32 = null,
    channels: ?u8 = null,
};

test "time base converts timestamps to seconds" {
    const base = try TimeBase.init(1, 1_000);
    try std.testing.expectApproxEqAbs(@as(f64, 1.5), base.seconds(1_500), 0.000_001);
}

test "time base rejects invalid values" {
    try std.testing.expectError(error.InvalidTimeBase, TimeBase.init(0, 1));
    try std.testing.expectError(error.InvalidTimeBase, TimeBase.init(1, 0));
}
