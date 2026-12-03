// SPDX-License-Identifier: LGPL-2.1-or-later
//! ADTS transport-header parsing for the initial AAC demuxing path.
//!
//! This parser only validates and describes a single ADTS access unit. Actual
//! AAC decoding is intentionally a later `libavcodec` implementation phase.

const std = @import("std");

pub const Error = error{
    TruncatedHeader,
    InvalidSyncWord,
    InvalidLayer,
    InvalidSampleRateIndex,
    InvalidFrameLength,
    MultipleRawDataBlocksUnsupported,
    TruncatedAccessUnit,
};

pub const SampleRate = enum(u4) {
    hz_96000 = 0,
    hz_88200 = 1,
    hz_64000 = 2,
    hz_48000 = 3,
    hz_44100 = 4,
    hz_32000 = 5,
    hz_24000 = 6,
    hz_22050 = 7,
    hz_16000 = 8,
    hz_12000 = 9,
    hz_11025 = 10,
    hz_8000 = 11,
    hz_7350 = 12,

    pub fn hertz(self: SampleRate) u32 {
        return switch (self) {
            .hz_96000 => 96_000,
            .hz_88200 => 88_200,
            .hz_64000 => 64_000,
            .hz_48000 => 48_000,
            .hz_44100 => 44_100,
            .hz_32000 => 32_000,
            .hz_24000 => 24_000,
            .hz_22050 => 22_050,
            .hz_16000 => 16_000,
            .hz_12000 => 12_000,
            .hz_11025 => 11_025,
            .hz_8000 => 8_000,
            .hz_7350 => 7_350,
        };
    }
};

pub const Header = struct {
    /// MPEG-4 Audio Object Type, encoded in ADTS as `profile + 1`.
    audio_object_type: u3,
    sample_rate: SampleRate,
    channel_configuration: u3,
    frame_length: u13,
    header_length: u4,
    has_crc: bool,
};

/// A validated ADTS access unit that borrows its input bytes. The payload
/// excludes the transport header and is ready for a future AAC decoder.
pub const AccessUnit = struct {
    header: Header,
    payload: []const u8,
};

/// Parses the fixed and variable portions of one ADTS header.
///
pub fn parse(bytes: []const u8) Error!Header {
    if (bytes.len < 7) return error.TruncatedHeader;
    if (bytes[0] != 0xff or (bytes[1] & 0xf0) != 0xf0) return error.InvalidSyncWord;
    if ((bytes[1] & 0x06) != 0) return error.InvalidLayer;

    const has_crc = (bytes[1] & 0x01) == 0;
    const header_length: u4 = if (has_crc) 9 else 7;
    if (bytes.len < header_length) return error.TruncatedHeader;

    const raw_sample_rate_index: u4 = @intCast((bytes[2] >> 2) & 0x0f);
    const sample_rate: SampleRate = switch (raw_sample_rate_index) {
        0 => .hz_96000,
        1 => .hz_88200,
        2 => .hz_64000,
        3 => .hz_48000,
        4 => .hz_44100,
        5 => .hz_32000,
        6 => .hz_24000,
        7 => .hz_22050,
        8 => .hz_16000,
        9 => .hz_12000,
        10 => .hz_11025,
        11 => .hz_8000,
        12 => .hz_7350,
        else => return error.InvalidSampleRateIndex,
    };

    const audio_object_type: u3 = @intCast(((bytes[2] >> 6) & 0x03) + 1);
    const channel_configuration: u3 = @intCast(((bytes[2] & 0x01) << 2) | ((bytes[3] >> 6) & 0x03));
    const frame_length: u13 = @intCast(((@as(u16, bytes[3] & 0x03) << 11) |
        (@as(u16, bytes[4]) << 3) |
        (@as(u16, bytes[5]) >> 5)));
    if (frame_length < header_length) return error.InvalidFrameLength;
    if ((bytes[6] & 0x03) != 0) return error.MultipleRawDataBlocksUnsupported;

    return .{
        .audio_object_type = audio_object_type,
        .sample_rate = sample_rate,
        .channel_configuration = channel_configuration,
        .frame_length = frame_length,
        .header_length = header_length,
        .has_crc = has_crc,
    };
}

/// Returns one complete ADTS access unit from the front of `bytes`.
/// Additional concatenated frames remain untouched for the caller to consume.
pub fn readAccessUnit(bytes: []const u8) Error!AccessUnit {
    const header = try parse(bytes);
    const frame_length: usize = @intCast(header.frame_length);
    const header_length: usize = @intCast(header.header_length);
    if (bytes.len < frame_length) return error.TruncatedAccessUnit;

    return .{
        .header = header,
        .payload = bytes[header_length..frame_length],
    };
}

test "parses a CRC-free stereo AAC-LC ADTS header" {
    const header = try parse(&.{ 0xff, 0xf1, 0x50, 0x80, 0x0c, 0x9f, 0xfc });

    try std.testing.expectEqual(@as(u3, 2), header.audio_object_type);
    try std.testing.expectEqual(@as(u32, 44_100), header.sample_rate.hertz());
    try std.testing.expectEqual(@as(u3, 2), header.channel_configuration);
    try std.testing.expectEqual(@as(u13, 100), header.frame_length);
    try std.testing.expectEqual(@as(u4, 7), header.header_length);
    try std.testing.expect(!header.has_crc);
}

test "rejects an invalid ADTS sync word" {
    try std.testing.expectError(error.InvalidSyncWord, parse(&.{ 0x00, 0xf1, 0x50, 0x80, 0x0c, 0x9f, 0xfc }));
}

test "rejects an unsupported multiple raw-data-block frame" {
    try std.testing.expectError(error.MultipleRawDataBlocksUnsupported, parse(&.{ 0xff, 0xf1, 0x50, 0x80, 0x0c, 0x9f, 0xfd }));
}

test "reads one complete ADTS access unit without copying its payload" {
    const frame = [_]u8{ 0xff, 0xf1, 0x50, 0x80, 0x01, 0x1f, 0xfc, 0xab };
    const unit = try readAccessUnit(&frame);

    try std.testing.expectEqual(@as(u13, 8), unit.header.frame_length);
    try std.testing.expectEqualSlices(u8, &.{0xab}, unit.payload);
}

test "rejects an incomplete ADTS access unit" {
    try std.testing.expectError(error.TruncatedAccessUnit, readAccessUnit(&.{ 0xff, 0xf1, 0x50, 0x80, 0x01, 0x1f, 0xfc }));
}

