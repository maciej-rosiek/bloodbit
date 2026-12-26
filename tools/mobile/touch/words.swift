// Prints the words on a picture: `swift words.swift PICTURE`. The system of the Mac reads them, so this is not Blood.
import CoreImage
import Foundation
import Vision

func words(_ image: CIImage) throws -> [String] {
    let request = VNRecognizeTextRequest()
    request.usesLanguageCorrection = false
    try VNImageRequestHandler(ciImage: image).perform([request])
    return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
}

guard let picture = CIImage(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]), options: [.applyOrientationProperty: true]) else { exit(1) }
// The words of a game are small, so the corner with the count and the menu in the middle are read once more, larger.
let all = picture.extent
let corner = picture.cropped(to: CGRect(x: all.minX, y: all.maxY - 110, width: 300, height: 110)).transformed(by: CGAffineTransform(scaleX: 4, y: 4))
let menu = picture.cropped(to: CGRect(x: all.midX - 180, y: all.midY - 200, width: 360, height: 400)).transformed(by: CGAffineTransform(scaleX: 3, y: 3))
print((try words(corner) + words(menu) + words(picture)).joined(separator: " | "))
