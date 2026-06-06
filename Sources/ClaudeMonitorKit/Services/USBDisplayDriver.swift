import Foundation
import CoreGraphics
import Darwin

// Protocol reverse-engineered from:
// https://github.com/mathoudebine/turing-smart-screen-python
// Communicates with UsbMonitor / Turing Smart Screen Rev A via CDC-ACM serial.

public enum USBDisplayOrientation: UInt8 {
    case portrait         = 0
    case landscape        = 1
    case portraitFlipped  = 2
    case landscapeFlipped = 3
}

private enum Command: UInt8 {
    case reset          = 101
    case clear          = 102
    case screenOff      = 108
    case screenOn       = 109
    case setBrightness  = 110
    case setOrientation = 121
    case displayBitmap  = 197
    case hello          = 69
}

public class USBDisplayDriver {
    public static let portPath = "/dev/cu.usbmodemUSB35INCHIPSV21"

    public private(set) var width       = 320
    public private(set) var height      = 480
    public private(set) var orientation = USBDisplayOrientation.portrait
    public private(set) var isOpen      = false

    private var fd: Int32 = -1

    public init() {}

    deinit { close() }

    // MARK: - Lifecycle

    public func open() -> Bool {
        fd = Darwin.open(Self.portPath, O_RDWR | O_NOCTTY | O_NONBLOCK)
        guard fd >= 0 else {
            print("USBDisplay: cannot open \(Self.portPath): \(String(cString: strerror(errno)))")
            return false
        }
        guard fcntl(fd, F_SETFL, 0) == 0, configureTTY() else {
            Darwin.close(fd); fd = -1
            return false
        }
        isOpen = true
        hello()
        return true
    }

    public func close() {
        guard fd >= 0 else { return }
        Darwin.close(fd)
        fd = -1
        isOpen = false
    }

    // MARK: - Public commands

    public func screenOn()  { send(.screenOn) }
    public func screenOff() { send(.screenOff) }
    public func clear()     { send(.clear) }

    public func setBrightness(_ percent: Int) {
        let level = Int(255 - (Double(percent.clamped(0, 100)) / 100.0 * 255))
        send(.setBrightness, x: level)
    }

    public func setOrientation(_ o: USBDisplayOrientation) {
        orientation = o
        var buf = [UInt8](repeating: 0, count: 16)
        buf[5] = Command.setOrientation.rawValue
        buf[6] = o.rawValue + 100
        buf[7] = UInt8(width >> 8)
        buf[8] = UInt8(width & 0xFF)
        buf[9] = UInt8(height >> 8)
        buf[10] = UInt8(height & 0xFF)
        writeBytes(buf)
    }

    // Sends a CGImage to the display at position (x, y).
    // Image must already be sized to fit within the display bounds.
    public func displayBitmap(x: Int, y: Int, cgImage: CGImage) {
        let w = cgImage.width, h = cgImage.height
        send(.displayBitmap, x: x, y: y, ex: x + w - 1, ey: y + h - 1)

        let rgb565 = toRGB565(cgImage)
        let chunkSize = w * 8  // use image width so chunks align to full rows
        var offset = 0
        while offset < rgb565.count {
            let end = min(offset + chunkSize, rgb565.count)
            writeBytes(Array(rgb565[offset..<end]))
            offset = end
        }
    }

    // MARK: - Private

    private func configureTTY() -> Bool {
        var tty = termios()
        guard tcgetattr(fd, &tty) == 0 else { return false }

        cfsetispeed(&tty, speed_t(B115200))
        cfsetospeed(&tty, speed_t(B115200))

        tty.c_cflag &= ~tcflag_t(CSIZE);   tty.c_cflag |= tcflag_t(CS8)
        tty.c_cflag &= ~tcflag_t(PARENB)
        tty.c_cflag &= ~tcflag_t(CSTOPB)
        tty.c_cflag |= tcflag_t(CREAD | CLOCAL)
        tty.c_cflag |= tcflag_t(CRTSCTS)   // = CCTS_OFLOW | CRTS_IFLOW on macOS

        tty.c_lflag &= ~tcflag_t(ICANON | ECHO | ECHOE | ISIG | IEXTEN)
        tty.c_iflag &= ~tcflag_t(IXON | IXOFF | IXANY | ICRNL | INLCR | IGNCR | INPCK | ISTRIP)
        tty.c_oflag &= ~tcflag_t(OPOST | ONLCR)

        withUnsafeMutableBytes(of: &tty.c_cc) { ptr in
            ptr[Int(VMIN)]  = 1
            ptr[Int(VTIME)] = 10  // 1-second timeout
        }

        return tcsetattr(fd, TCSANOW, &tty) == 0
    }

    private func hello() {
        let helloBytes = [UInt8](repeating: Command.hello.rawValue, count: 6)
        writeBytes(helloBytes)

        var response = [UInt8](repeating: 0, count: 6)
        let n = Darwin.read(fd, &response, 6)

        if n == 6 {
            switch response {
            case [0x01, 0x01, 0x01, 0x01, 0x01, 0x01]: width = 320;  height = 480;  print("USBDisplay: 3.5\" (320×480)")
            case [0x02, 0x02, 0x02, 0x02, 0x02, 0x02]: width = 480;  height = 800;  print("USBDisplay: 5\" (480×800)")
            case [0x03, 0x03, 0x03, 0x03, 0x03, 0x03]: width = 600;  height = 1024; print("USBDisplay: 7\" (600×1024)")
            default: print("USBDisplay: unknown response \(response), defaulting to 320×480")
            }
        } else {
            print("USBDisplay: no HELLO response, defaulting to 320×480")
        }
    }

    private func send(_ cmd: Command, x: Int = 0, y: Int = 0, ex: Int = 0, ey: Int = 0) {
        let buf: [UInt8] = [
            UInt8(x >> 2),
            UInt8(((x & 3) << 6) + (y >> 4)),
            UInt8(((y & 15) << 4) + (ex >> 6)),
            UInt8(((ex & 63) << 2) + (ey >> 8)),
            UInt8(ey & 255),
            cmd.rawValue
        ]
        writeBytes(buf)
    }

    @discardableResult
    private func writeBytes(_ bytes: [UInt8]) -> Int {
        guard fd >= 0 else { return -1 }
        return Darwin.write(fd, bytes, bytes.count)
    }

    private func toRGB565(_ image: CGImage) -> [UInt8] {
        let w = image.width, h = image.height
        var rgba = [UInt8](repeating: 0, count: w * h * 4)
        let ctx = CGContext(
            data: &rgba, width: w, height: h,
            bitsPerComponent: 8, bytesPerRow: w * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        )
        ctx?.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))

        var out = [UInt8](repeating: 0, count: w * h * 2)
        for i in 0..<(w * h) {
            let r = UInt16(rgba[i * 4]), g = UInt16(rgba[i * 4 + 1]), b = UInt16(rgba[i * 4 + 2])
            let px = ((r >> 3) << 11) | ((g >> 2) << 5) | (b >> 3)
            out[i * 2]     = UInt8(px & 0xFF)        // little-endian
            out[i * 2 + 1] = UInt8((px >> 8) & 0xFF)
        }
        return out
    }
}

private extension Comparable {
    func clamped(_ lo: Self, _ hi: Self) -> Self { min(max(self, lo), hi) }
}
