const std = @import("std");

/// OpenPEG's migration build.  The implementation intentionally starts with
/// libavutil-equivalent primitives; codec, format, filter, device, resampling,
/// and scaling modules are added as independently testable Zig libraries.
pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const module = b.addModule("openpeg", .{
        .root_source_file = b.path("zig/openpeg.zig"),
        .target = target,
        .optimize = optimize,
    });

    const tests = b.addTest(.{
        .root_module = module,
    });
    const run_tests = b.addRunArtifact(tests);

    const test_step = b.step("test", "Run the OpenPEG Zig foundation tests");
    test_step.dependOn(&run_tests.step);
}
