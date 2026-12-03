import AudioToolbox
import CoreAudio
import Foundation

/// Listens to everything this Mac is playing (Spotify, Apple Music, YouTube...).
///
/// It uses a Core Audio "process tap", added in macOS 14.2. The first time it
/// starts, macOS asks the person for permission. Nothing is recorded: the sound
/// only passes through a small rolling buffer that the visuals read from.
final class SystemAudioTap {
    struct Failure: LocalizedError {
        let step: String
        let status: OSStatus
        var errorDescription: String? { "\(step) failed (code \(status))" }
    }

    private(set) var sampleRate: Double = 48_000
    private(set) var isRunning = false

    private var tapID = AudioObjectID(kAudioObjectUnknown)
    private var deviceID = AudioObjectID(kAudioObjectUnknown)
    private var procID: AudioDeviceIOProcID?
    private let ring = SampleRing(capacity: 16_384)
    private let queue = DispatchQueue(label: "mewsic.audio", qos: .userInteractive)

    func start() throws {
        guard !isRunning else { return }
        do {
            try createTap()
            try createListeningDevice()
            try startDevice()
            isRunning = true
        } catch {
            stop()
            throw error
        }
    }

    func stop() {
        if deviceID != kAudioObjectUnknown {
            if let procID {
                _ = AudioDeviceStop(deviceID, procID)
                _ = AudioDeviceDestroyIOProcID(deviceID, procID)
            }
            _ = AudioHardwareDestroyAggregateDevice(deviceID)
        }
        if tapID != kAudioObjectUnknown {
            _ = AudioHardwareDestroyProcessTap(tapID)
        }
        procID = nil
        deviceID = AudioObjectID(kAudioObjectUnknown)
        tapID = AudioObjectID(kAudioObjectUnknown)
        isRunning = false
    }

    /// The most recent `count` samples, mixed down to one channel.
    func latest(_ count: Int) -> [Float] { ring.latest(count) }

    deinit { stop() }

    // MARK: - Steps

    private var tapUUID = UUID()

    /// 1. A tap on every app's sound, left playing normally (not muted).
    private func createTap() throws {
        let description = CATapDescription(stereoGlobalTapButExcludeProcesses: [])
        description.uuid = tapUUID
        description.name = "Mewsic"
        description.isPrivate = true
        description.muteBehavior = .unmuted

        var tap = AudioObjectID(kAudioObjectUnknown)
        try check(AudioHardwareCreateProcessTap(description, &tap), "Creating the audio tap")
        tapID = tap

        var format = AudioStreamBasicDescription()
        var size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioTapPropertyFormat,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        if AudioObjectGetPropertyData(tapID, &address, 0, nil, &size, &format) == noErr, format.mSampleRate > 0 {
            sampleRate = format.mSampleRate
        }
    }

    /// 2. A private, invisible audio device that reads from the tap.
    private func createListeningDevice() throws {
        let outputUID = try defaultOutputUID()
        let settings: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Mewsic Listener",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceMainSubDeviceKey: outputUID,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: outputUID]],
            kAudioAggregateDeviceTapListKey: [[
                kAudioSubTapDriftCompensationKey: true,
                kAudioSubTapUIDKey: tapUUID.uuidString,
            ]],
        ]
        var device = AudioObjectID(kAudioObjectUnknown)
        try check(AudioHardwareCreateAggregateDevice(settings as CFDictionary, &device), "Creating the listening device")
        deviceID = device
    }

    /// 3. Start it. Each time sound arrives, add it to the rolling buffer.
    private func startDevice() throws {
        let ring = self.ring
        try check(AudioDeviceCreateIOProcIDWithBlock(&procID, deviceID, queue) { _, input, _, _, _ in
            ring.write(UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input)))
        }, "Connecting to the sound")
        try check(AudioDeviceStart(deviceID, procID), "Starting to listen")
    }

    private func defaultOutputUID() throws -> String {
        var output = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultSystemOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        try check(AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &output),
                  "Finding the speakers")

        var uid: Unmanaged<CFString>?
        size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        address.mSelector = kAudioDevicePropertyDeviceUID
        try check(AudioObjectGetPropertyData(output, &address, 0, nil, &size, &uid), "Reading the speakers' name")
        guard let name = uid?.takeRetainedValue() else { throw Failure(step: "Reading the speakers' name", status: -1) }
        return name as String
    }

    private func check(_ status: OSStatus, _ step: String) throws {
        if status != noErr { throw Failure(step: step, status: status) }
    }
}

/// A fixed-size loop of recent samples. The audio thread writes, the screen reads.
final class SampleRing: @unchecked Sendable {
    private var buffer: [Float]
    private var head = 0
    private let lock = NSLock()

    init(capacity: Int) { buffer = [Float](repeating: 0, count: capacity) }

    func write(_ list: UnsafeMutableAudioBufferListPointer) {
        guard let first = list.first, first.mNumberChannels > 0 else { return }
        let frames = Int(first.mDataByteSize) / (MemoryLayout<Float>.size * Int(first.mNumberChannels))
        guard frames > 0 else { return }
        let channels = list.reduce(0) { $0 + Int($1.mNumberChannels) }

        lock.lock()
        defer { lock.unlock() }
        for frame in 0..<frames {
            var sum: Float = 0
            for buf in list {
                guard let data = buf.mData?.assumingMemoryBound(to: Float.self) else { continue }
                let count = Int(buf.mNumberChannels)
                let bufFrames = Int(buf.mDataByteSize) / (MemoryLayout<Float>.size * max(1, count))
                guard frame < bufFrames else { continue }
                for c in 0..<count { sum += data[frame * count + c] }
            }
            buffer[head] = sum / Float(max(1, channels))
            head = (head + 1) % buffer.count
        }
    }

    func latest(_ count: Int) -> [Float] {
        lock.lock()
        defer { lock.unlock() }
        let n = min(count, buffer.count)
        var out = [Float](repeating: 0, count: n)
        var i = (head - n + buffer.count) % buffer.count
        for k in 0..<n {
            out[k] = buffer[i]
            i = (i + 1) % buffer.count
        }
        return out
    }
}
