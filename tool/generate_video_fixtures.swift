// Writes synthetic test videos with macOS AVFoundation. Nothing here ships.
//
//   swiftc -O tool/generate_video_fixtures.swift -o build/generate_video_fixtures
//   build/generate_video_fixtures <output folder>
//
// trim_colors.mp4      6 s, 640x360, 30 fps. Red with a 440 Hz tone, green with
//                      1000 Hz, blue with 3000 Hz, two seconds each. Trim it to
//                      the green part: red, blue or their tones must be gone.
// portrait_silent.mp4  3 s stored as 640x360 and turned 90 degrees, no sound.
// edit_list_trim.mp4   trim_colors cut to green WITHOUT encoding again. The
//                      counterexample tool/check_video_export.dart must refuse.
import AVFoundation

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
let width = 640, height = 360, fps: Int32 = 30, rate = 48000.0

func pixels(_ pool: CVPixelBufferPool, color: (UInt8, UInt8, UInt8), frame: Int) -> CVPixelBuffer {
    var made: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(nil, pool, &made)
    let buffer = made!
    CVPixelBufferLockBaseAddress(buffer, [])
    let row = CVPixelBufferGetBytesPerRow(buffer)
    let base = CVPixelBufferGetBaseAddress(buffer)!.assumingMemoryBound(to: UInt8.self)
    let bar = frame * 7 % width
    for y in 0..<height {
        for x in 0..<width {
            let p = base + y * row + x * 4
            // A moving white bar shows frame order; a black corner shows "up".
            let white = abs(x - bar) < 8, corner = x < 80 && y < 60
            p[0] = corner ? 0 : white ? 255 : color.2
            p[1] = corner ? 0 : white ? 255 : color.1
            p[2] = corner ? 0 : white ? 255 : color.0
            p[3] = 255
        }
    }
    CVPixelBufferUnlockBaseAddress(buffer, [])
    return buffer
}

func tone(second: Int, frequency: Double) -> CMSampleBuffer {
    let count = Int(rate)
    var samples = (0..<count).map { i in
        Int16(8000 * sin(2 * .pi * frequency * Double(i) / rate))
    }
    var asbd = AudioStreamBasicDescription(
        mSampleRate: rate, mFormatID: kAudioFormatLinearPCM,
        mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked,
        mBytesPerPacket: 2, mFramesPerPacket: 1, mBytesPerFrame: 2,
        mChannelsPerFrame: 1, mBitsPerChannel: 16, mReserved: 0)
    var format: CMAudioFormatDescription?
    CMAudioFormatDescriptionCreate(
        allocator: nil, asbd: &asbd, layoutSize: 0, layout: nil, magicCookieSize: 0,
        magicCookie: nil, extensions: nil, formatDescriptionOut: &format)
    var block: CMBlockBuffer?
    CMBlockBufferCreateWithMemoryBlock(
        allocator: nil, memoryBlock: nil, blockLength: count * 2, blockAllocator: nil,
        customBlockSource: nil, offsetToData: 0, dataLength: count * 2, flags: 0,
        blockBufferOut: &block)
    CMBlockBufferReplaceDataBytes(
        with: &samples, blockBuffer: block!, offsetIntoDestination: 0, dataLength: count * 2)
    var sample: CMSampleBuffer?
    CMAudioSampleBufferCreateReadyWithPacketDescriptions(
        allocator: nil, dataBuffer: block!, formatDescription: format!, sampleCount: count,
        presentationTimeStamp: CMTime(value: CMTimeValue(second * count), timescale: Int32(rate)),
        packetDescriptions: nil, sampleBufferOut: &sample)
    return sample!
}

func write(_ name: String, seconds: Int, sound: Bool, turned: Bool) async throws {
    let url = folder.appendingPathComponent(name)
    try? FileManager.default.removeItem(at: url)
    let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
    let video = AVAssetWriterInput(mediaType: .video, outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height,
        // One key frame every four seconds, so a copied trim must keep extra.
        AVVideoCompressionPropertiesKey: [AVVideoMaxKeyFrameIntervalKey: 120],
    ])
    if turned { video.transform = CGAffineTransform(rotationAngle: .pi / 2) }
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(
        assetWriterInput: video,
        sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: width, kCVPixelBufferHeightKey as String: height,
        ])
    writer.add(video)
    let audio = AVAssetWriterInput(mediaType: .audio, outputSettings: [
        AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: rate,
        AVNumberOfChannelsKey: 1, AVEncoderBitRateKey: 96000,
    ])
    if sound { writer.add(audio) }
    writer.startWriting()
    writer.startSession(atSourceTime: .zero)
    let parts: [((UInt8, UInt8, UInt8), Double)] =
        [((220, 30, 30), 440), ((30, 180, 60), 1000), ((30, 60, 220), 3000)]
    for second in 0..<seconds {
        let (color, frequency) = parts[min(second / 2, 2)]
        // Sound first: the writer holds video back until it can interleave both.
        if sound {
            while !audio.isReadyForMoreMediaData { try await Task.sleep(nanoseconds: 1_000_000) }
            audio.append(tone(second: second, frequency: frequency))
        }
        if sound && second == seconds - 1 { audio.markAsFinished() }
        for f in 0..<Int(fps) {
            while !video.isReadyForMoreMediaData { try await Task.sleep(nanoseconds: 1_000_000) }
            let n = second * Int(fps) + f
            adaptor.append(
                pixels(adaptor.pixelBufferPool!, color: color, frame: n),
                withPresentationTime: CMTime(value: CMTimeValue(n), timescale: fps))
        }
    }
    video.markAsFinished()
    await writer.finishWriting()
    guard writer.status == .completed else { throw writer.error! }
    print(url.path)
}

func cutWithoutEncoding() async throws {
    let url = folder.appendingPathComponent("edit_list_trim.mp4")
    try? FileManager.default.removeItem(at: url)
    let source = AVURLAsset(url: folder.appendingPathComponent("trim_colors.mp4"))
    let session = AVAssetExportSession(asset: source, presetName: AVAssetExportPresetPassthrough)!
    session.outputURL = url
    session.outputFileType = .mp4
    session.timeRange = CMTimeRange(
        start: CMTime(value: 2, timescale: 1), duration: CMTime(value: 2, timescale: 1))
    await session.export()
    guard session.status == .completed else { throw session.error! }
    print(url.path)
}

try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
try await write("trim_colors.mp4", seconds: 6, sound: true, turned: false)
try await write("portrait_silent.mp4", seconds: 3, sound: false, turned: true)
try await cutWithoutEncoding()
