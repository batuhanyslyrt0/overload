import CoreBluetooth
import Foundation
import Observation

/// Listens to the Bluetooth advertisements of Xiaomi Mi Smart Scale 2 (service 0x181D)
/// and Mi Body Composition Scale 2 (service 0x181B). It never connects to the scale.
///
/// The scales are not documented by Xiaomi; the byte layout below is the one that
/// open-source projects have observed for years and may change with new firmware.
@Observable
final class ScaleScanner: NSObject {
    enum State: Equatable {
        case idle, unavailable(String), scanning, measuring(Double), done(Double)
    }

    nonisolated struct Reading: Equatable, Sendable {
        let kg: Double
        let stable: Bool
        let impedance: Int?
    }

    /// Readings this close together belong to the same weighing.
    nonisolated static let sessionWindow: TimeInterval = 120

    private(set) var state: State = .idle
    /// Set after a stable reading; the view saves it and clears it.
    var finished: Reading?

    private var central: CBCentralManager?
    private var wantsScan = false
    private var lastStable: (kg: Double, at: Date)?

    func start() {
        wantsScan = true
        if central == nil {
            central = CBCentralManager(delegate: self, queue: nil)
        } else {
            beginScanIfReady()
        }
    }

    func stop() {
        wantsScan = false
        central?.stopScan()
        if case .scanning = state { state = .idle }
        if case .measuring = state { state = .idle }
    }

    private func beginScanIfReady() {
        guard let central, wantsScan else { return }
        switch central.state {
        case .poweredOn:
            // Service-data UUIDs are not always listed as advertised services,
            // so scan without a filter and pick the scale out by its service data.
            central.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
            if case .measuring = state {} else { state = .scanning }
        case .unauthorized:
            state = .unavailable("Bluetooth izni yok. Ayarlar > Overload'dan Bluetooth'u aç.")
        case .poweredOff:
            state = .unavailable("Bluetooth kapalı.")
        case .unsupported:
            state = .unavailable("Bu cihaz Bluetooth LE desteklemiyor.")
        default:
            break
        }
    }

    private func handle(_ reading: Reading) {
        guard (5...300).contains(reading.kg) else { return }
        if reading.stable {
            // One weighing sends several stable packets that can differ by 50 g.
            // Only pass on a value that changes what is shown (0.1 kg steps);
            // the view folds readings of one weighing into a single entry.
            let shown = (reading.kg * 10).rounded() / 10
            if let last = lastStable, last.kg == shown, Date.now.timeIntervalSince(last.at) < Self.sessionWindow {
                lastStable = (shown, .now)
                return
            }
            lastStable = (shown, .now)
            state = .done(reading.kg)
            finished = reading
        } else {
            state = .measuring(reading.kg)
        }
    }

    nonisolated static var weightService: CBUUID { CBUUID(string: "181D") }
    nonisolated static var bodyService: CBUUID { CBUUID(string: "181B") }

    nonisolated static func parse(_ serviceData: [CBUUID: Data]) -> Reading? {
        if let data = serviceData[weightService] { return parseWeightScale(data) }
        if let data = serviceData[bodyService] { return parseBodyScale(data) }
        return nil
    }

    /// Mi Smart Scale 2: [control, weight LE (2 bytes), timestamp…]
    nonisolated static func parseWeightScale(_ data: Data) -> Reading? {
        let bytes = [UInt8](data)
        guard bytes.count >= 3 else { return nil }
        let control = bytes[0]
        let raw = Double(UInt16(bytes[1]) | UInt16(bytes[2]) << 8)
        let kg: Double
        if control & 0x01 != 0 {
            kg = raw / 100 * 0.45359237      // pounds
        } else if control & 0x10 != 0 {
            kg = raw / 100 * 0.5             // jin
        } else {
            kg = raw / 200
        }
        return Reading(kg: kg, stable: control & 0x20 != 0, impedance: nil)
    }

    /// Mi Body Composition Scale 2: [unit, control, timestamp (7), impedance LE, weight LE]
    nonisolated static func parseBodyScale(_ data: Data) -> Reading? {
        let bytes = [UInt8](data)
        guard bytes.count >= 13 else { return nil }
        let unit = bytes[0], control = bytes[1]
        let raw = Double(UInt16(bytes[11]) | UInt16(bytes[12]) << 8)
        let kg: Double
        if unit & 0x01 != 0 {
            kg = raw / 100 * 0.45359237
        } else if control & 0x40 != 0 {
            kg = raw / 100 * 0.5
        } else {
            kg = raw / 200
        }
        let impedance = Int(UInt16(bytes[9]) | UInt16(bytes[10]) << 8)
        let hasImpedance = control & 0x02 != 0 && impedance > 0 && impedance < 3000
        return Reading(kg: kg, stable: control & 0x20 != 0, impedance: hasImpedance ? impedance : nil)
    }
}

extension ScaleScanner: CBCentralManagerDelegate {
    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        MainActor.assumeIsolated { beginScanIfReady() }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                                    advertisementData: [String: Any], rssi RSSI: NSNumber) {
        guard let serviceData = advertisementData[CBAdvertisementDataServiceDataKey] as? [CBUUID: Data] else { return }
        #if DEBUG
        for (uuid, data) in serviceData where uuid == Self.weightService || uuid == Self.bodyService {
            print("[scale] \(uuid.uuidString) \(data.map { String(format: "%02x", $0) }.joined(separator: " "))")
        }
        #endif
        guard let reading = Self.parse(serviceData) else { return }
        MainActor.assumeIsolated { handle(reading) }
    }
}
