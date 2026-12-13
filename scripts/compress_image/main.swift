import Foundation

let args = CommandLine.arguments
let wrote = try PageImageCompressor.compress(
  path: args[1], output: args[2], maxSide: 2000, quality: 0.72, maxBytes: 600_000)
print(wrote ? "sıkıştırıldı" : "gerek yok")
