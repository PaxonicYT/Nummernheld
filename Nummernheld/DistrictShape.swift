import CoreGraphics
import Foundation

struct DistrictShape: Decodable {
    let id, name: String
    let rings: [[Int]]

    // A bounding-box centre can be in a neighbouring district, a hole or the sea.
    // Pair crossings by the same even-odd rule used to draw and hit-test the map.
    var marker: CGPoint {
        let heights = rings.flatMap { ring in
            stride(from: 1, to: ring.count, by: 2).map { ring[$0] }
        }
        let low = heights.min()!, high = heights.max()!
        var best = CGPoint.zero
        var width = 0.0
        for row in 0..<13 {
            // Half units avoid vertices and horizontal edges on the integer grid.
            let y = Double(low + (high - low) * (2 * row + 1) / 26) + 0.5
            var crossings: [Double] = []
            for ring in rings {
                var j = ring.count - 2
                for i in stride(from: 0, to: ring.count, by: 2) {
                    let a = Double(ring[j + 1]), b = Double(ring[i + 1])
                    if (a > y) != (b > y) {
                        crossings.append(Double(ring[j]) + (y - a) * Double(ring[i] - ring[j]) / (b - a))
                    }
                    j = i
                }
            }
            crossings.sort()
            for i in stride(from: 1, to: crossings.count, by: 2) {
                let span = crossings[i] - crossings[i - 1]
                if span > width {
                    width = span
                    best = CGPoint(x: crossings[i - 1] + span / 2, y: y)
                }
            }
        }
        return best
    }
}
