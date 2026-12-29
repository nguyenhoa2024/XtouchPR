import Foundation

/// What the licence page shows about the phone, as /deviceinfo tells it. The licence server gets only what tells one phone from another in the list of the administrator (`sent`); the page says so.
/// The names are those of license-server src/license/deviceInfo.ts; a fact the system does not give away is left out.
enum PhoneFacts {
    /// Name for the server, question for MobileGestalt.
    static let questions: KeyValuePairs<String, String> = [
        "marketingName": "marketing-name", "regulatoryModel": "RegulatoryModelNumber", "board": "HWModelStr", "build": "BuildVersion",
        "serial": "SerialNumber", "udid": "UniqueDeviceID", "ecid": "UniqueChipID", "chipId": "ChipID",
        "wifiMac": "WifiAddress", "bluetoothMac": "BluetoothAddress", "ethernetMac": "EthernetMacAddress",
    ]
    static let sent: Set<String> = ["name", "model", "marketingName", "modelNumber", "build", "serial", "udid", "screen"]
    /// Not on the main thread: the first answers of the system take some milliseconds each.
    static func collect(name: String, model: String, screen: String, ask: (String) -> String) -> [String: String] {
        var facts = ["name": name, "model": model, "screen": screen, "modelNumber": ask("ModelNumber")]
        if let number = facts["modelNumber"], !number.isEmpty { facts["modelNumber"] = number + ask("RegionInfo") }
        for (fact, question) in questions { facts[fact] = ask(question) }
        return facts.mapValues { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.value.isEmpty }
    }
}
