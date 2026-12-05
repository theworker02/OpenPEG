// SPDX-License-Identifier: LGPL-2.1-or-later
//! In-memory ADTS demuxer. The input slice must outlive every returned packet.
//! This layer identifies AAC access units; it does not decode AAC samples.

const std = @import("std");
const avutil = @import("../libavutil.zig");
const codec_adts = @import("../libavcodec/adts.zig");

pub const Error = codec_adts.Error || error{
    SampleRateChanged,
    TimestampOverflow,
};

pub const Reader = struct {
    bytes: []const u8,
    offset: usize = 0,
    sample_rate: ?codec_adts.SampleRate = null,
    next_pts: i64 = 0,

    pub fn init(bytes: []const u8) Reader {
        return .{ .bytes = bytes };
    }

    /// Returns null at the end of the input. An error leaves the position and
    /// timestamp unchanged, allowing the caller to inspect or replace input.
    pub fn next(self: *Reader) Error!?avutil.Packet {
        if (self.offset == self.bytes.len) return null;
        const unit = try codec_adts.readAccessUnit(self.bytes[self.offset..]);
        if (self.sample_rate) |rate| {
            if (rate != unit.header.sample_rate) return error.SampleRateChanged;
        }
        const following_pts = std.math.add(i64, self.next_pts, 1024) catch
            return error.TimestampOverflow;
        const packet = avutil.Packet{
            .data = unit.payload,
            .stream_index = 0,
            .pts = self.next_pts,
            .dts = self.next_pts,
            .duration = 1024,
        };
        self.sample_rate = unit.header.sample_rate;
        self.next_pts = following_pts;
        self.offset += @as(usize, unit.header.frame_length);
        return packet;
    }

    /// The time base becomes known after the first successful packet read.
    pub fn timeBase(self: Reader) ?avutil.TimeBase {
        const rate = self.sample_rate orelse return null;
        return avutil.TimeBase.init(1, @intCast(rate.hertz())) catch unreachable;
    }
};

test "reads two ADTS frames with sample timestamps" {
    const bytes = [_]u8{
        0xff, 0xf1, 0x50, 0x80, 0x01, 0x1f, 0xfc, 0xab,
        0xff, 0xf1, 0x50, 0x80, 0x01, 0x1f, 0xfc, 0xcd,
    };
    var reader = Reader.init(&bytes);
    try std.testing.expect(reader.timeBase() == null);
    const first = (try reader.next()).?;
    try std.testing.expectEqualSlices(u8, &.{0xab}, first.data);
    try std.testing.expectEqual(@as(?i64, 0), first.pts);
    try std.testing.expectEqual(@as(i64, 1024), first.duration);
    try std.testing.expectEqual(@as(i32, 44100), reader.timeBase().?.den);
    const second = (try reader.next()).?;
    try std.testing.expectEqualSlices(u8, &.{0xcd}, second.data);
    try std.testing.expectEqual(@as(?i64, 1024), second.pts);
    try std.testing.expect((try reader.next()) == null);
}

test "empty input ends cleanly" {
    var reader = Reader.init(&.{});
    try std.testing.expect((try reader.next()) == null);
}

test "truncated frame does not advance the reader" {
    var reader = Reader.init(&.{ 0xff, 0xf1, 0x50, 0x80, 0x01, 0x1f, 0xfc });
    try std.testing.expectError(error.TruncatedAccessUnit, reader.next());
    try std.testing.expectEqual(@as(usize, 0), reader.offset);
}

test "sample-rate changes fail without consuming the second frame" {
    const bytes = [_]u8{
        0xff, 0xf1, 0x50, 0x80, 0x01, 0x1f, 0xfc, 0xab,
        0xff, 0xf1, 0x4c, 0x80, 0x01, 0x1f, 0xfc, 0xcd,
    };
    var reader = Reader.init(&bytes);
    _ = try reader.next();
    try std.testing.expectError(error.SampleRateChanged, reader.next());
    try std.testing.expectEqual(@as(usize, 8), reader.offset);
    try std.testing.expectEqual(@as(i64, 1024), reader.next_pts);
}
