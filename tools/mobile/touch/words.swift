// Prints the words on a picture: `swift words.swift PICTURE`. The system of the Mac reads them, so this is not Blood.
import Foundation
import Vision

let request = VNRecognizeTextRequest()
request.usesLanguageCorrection = false
request.minimumTextHeight = 0.004
try VNImageRequestHandler(url: URL(fileURLWithPath: CommandLine.arguments[1])).perform([request])
print((request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: " | "))
