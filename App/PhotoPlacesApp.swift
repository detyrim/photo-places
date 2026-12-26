import Photos
import SwiftUI

// Reads only the capture time and location of the photos and videos in the library,
// and writes them to one CSV file inside this app on this iPhone.
// It never asks for image data (no PHImageManager, no PHAssetResource),
// has no networking code, and never changes the library.
// The idea of scanning PHAsset metadata comes from ClayGlobe (MIT): github.com/haplollc/ClayGlobe

private let korean = Locale.preferredLanguages.first?.hasPrefix("ko") ?? false
private func say(_ en: String, _ ko: String) -> String { korean ? ko : en }

struct ScanResult: Sendable {
    var total = 0
    var located = 0
}

enum Reader {
    static let fileName = "places.csv"

    static func run(from: Date, to: Date) throws -> ScanResult {
        let calendar = Calendar.current
        // One extra day on each side, so photos taken in another time zone are not lost.
        guard let start = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: from)),
              let end = calendar.date(byAdding: .day, value: 2, to: calendar.startOfDay(for: to)) else {
            throw CocoaError(.formatting)
        }
        let options = PHFetchOptions()
        options.predicate = NSPredicate(format: "creationDate >= %@ AND creationDate < %@", start as NSDate, end as NSDate)
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
        options.includeAssetSourceTypes = [.typeUserLibrary]   // skip albums shared by other people
        let assets = PHAsset.fetchAssets(with: options)

        let stamp = ISO8601DateFormatter()                     // UTC
        var result = ScanResult(total: assets.count)
        var lines = ["taken_at,lat,lon,file"]
        assets.enumerateObjects { asset, _, _ in
            guard let place = asset.location?.coordinate, let date = asset.creationDate,
                  CLLocationCoordinate2DIsValid(place) else { return }
            result.located += 1
            let kind = asset.mediaType == .video ? "video" : "photo"
            lines.append("\(stamp.string(from: date)),\(place.latitude),\(place.longitude),\(kind)-\(result.located)")
        }

        // Exclude the folder from backups first. If that fails, nothing is written.
        var folder = try FileManager.default
            .url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            .appendingPathComponent("list", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
        try Data((lines.joined(separator: "\n") + "\n").utf8)
            .write(to: folder.appendingPathComponent(fileName), options: [.atomic, .completeFileProtection])
        return result
    }
}

struct ContentView: View {
    @State private var from = Calendar.current.date(byAdding: .month, value: -1, to: .now) ?? .now
    @State private var to = Date.now
    @State private var busy = false
    @State private var message = say(
        "Your photos are never opened.\nOnly the time and place are read, and the list stays on this iPhone.",
        "사진은 열지 않습니다.\n찍은 시각과 위치만 읽고, 목록은 이 아이폰 안에만 둡니다.")

    var body: some View {
        VStack(spacing: 24) {
            Text(say("Photo Places", "사진 위치")).font(.largeTitle.bold())
            Text(message).multilineTextAlignment(.center)
            VStack {
                DatePicker(say("From", "처음"), selection: $from, in: ...to, displayedComponents: .date)
                DatePicker(say("To", "끝"), selection: $to, in: from..., displayedComponents: .date)
            }
            Button(say("Make the list", "목록 만들기")) { start() }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        }
        .disabled(busy)
        .padding(24)
        #if DEBUG
        .task { startFromArguments() }
        #endif
    }

    private func start() {
        busy = true
        let (from, to) = (from, to)
        Task {
            defer { busy = false }
            // Photos has no read-only permission, so this has to ask for .readWrite.
            let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
            guard status == .authorized || status == .limited else {
                message = say("Photo access is off. You can turn it on in Settings.",
                              "사진 접근이 꺼져 있습니다. 설정에서 켤 수 있습니다.")
                return
            }
            do {
                let r = try await Task.detached { try Reader.run(from: from, to: to) }.value
                message = say("\(r.located) of \(r.total) photos and videos have a place.\nThe list is ready.",
                              "사진과 영상 \(r.total)개 가운데\n위치가 있는 것 \(r.located)개를 적었습니다.")
                if status == .limited {
                    message += say("\nOnly the photos you picked were read.", "\n고르신 사진만 읽었습니다.")
                }
            } catch {
                message = say("Could not write the list: ", "적지 못했습니다: ") + error.localizedDescription
            }
        }
    }

    #if DEBUG
    /// For test.sh: -from 2025-03-01 -to 2025-03-31
    private func startFromArguments() {
        let given = UserDefaults.standard
        let day = DateFormatter()
        day.locale = Locale(identifier: "en_US_POSIX")
        day.dateFormat = "yyyy-MM-dd"
        guard let a = given.string(forKey: "from").flatMap(day.date(from:)),
              let b = given.string(forKey: "to").flatMap(day.date(from:)) else { return }
        (from, to) = (a, b)
        start()
    }
    #endif
}

@main
struct PhotoPlacesApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}
