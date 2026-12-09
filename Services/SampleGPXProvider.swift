import Foundation

enum SampleGPXProvider {
    static func sampleGPXData() -> Data {
        let gpx = """
        <?xml version="1.0" encoding="UTF-8"?>
        <gpx version="1.1" creator="GPXVietorSample">
          <trk>
            <name>Okruh Hron a Pohronie (15 km)</name>
            <trkseg>
              <trkpt lat="48.2156" lon="18.6412"><ele>162.0</ele></trkpt>
              <trkpt lat="48.2230" lon="18.6580"><ele>174.0</ele></trkpt>
              <trkpt lat="48.2345" lon="18.6790"><ele>195.0</ele></trkpt>
              <trkpt lat="48.2480" lon="18.6950"><ele>228.0</ele></trkpt>
              <trkpt lat="48.2590" lon="18.7120"><ele>245.0</ele></trkpt>
              <trkpt lat="48.2510" lon="18.7310"><ele>218.0</ele></trkpt>
              <trkpt lat="48.2360" lon="18.7200"><ele>186.0</ele></trkpt>
              <trkpt lat="48.2210" lon="18.6920"><ele>170.0</ele></trkpt>
              <trkpt lat="48.2156" lon="18.6412"><ele>162.0</ele></trkpt>
            </trkseg>
          </trk>
        </gpx>
        """
        return Data(gpx.utf8)
    }
}