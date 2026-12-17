import SwiftUI
import CoreImage
import CoreImage.CIFilterBuiltins

struct BarcodeItem: Identifiable {
    let id = UUID()
    let code: String
}

/// Full-screen display of a single barcode.
struct BarcodeView: View {
    let code: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("BARCODE")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundColor(.black)
                    .padding(.leading, 20)
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 52, height: 52)
                        .background(Theme.red)
                }
                .buttonStyle(.plain)
                .padding(.trailing, 12)
                .padding(.vertical, 8)
            }

            Rectangle().fill(Theme.red).frame(height: 4)

            Spacer()

            BarcodeImage(code: code)
                .padding(.horizontal, 24)

            Text(code)
                .font(.system(size: 22, weight: .bold, design: .monospaced))
                .foregroundColor(.black)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
                .padding(.top, 24)

            Spacer()
        }
        .background(Color.white.ignoresSafeArea())
    }
}

struct BarcodeImage: View {
    let code: String

    var body: some View {
        if let modules = BarcodeEncoder.eanModules(for: code) {
            EANBars(modules: modules)
                .frame(height: 200)
        } else if let image = BarcodeEncoder.coreImage(for: code) {
            Image(uiImage: image)
                .interpolation(.none)
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 320)
        } else {
            Text("This code can't be drawn.")
                .foregroundColor(.black)
        }
    }
}

/// Draws EAN/UPC bars crisply from a module pattern.
struct EANBars: View {
    let modules: [Bool]

    var body: some View {
        Canvas { context, size in
            let quiet: CGFloat = 9
            let total = CGFloat(modules.count) + quiet * 2
            let w = size.width / total

            var i = 0
            while i < modules.count {
                if modules[i] {
                    var j = i
                    while j < modules.count && modules[j] { j += 1 }
                    let rect = CGRect(x: (quiet + CGFloat(i)) * w,
                                      y: 0,
                                      width: CGFloat(j - i) * w,
                                      height: size.height)
                    context.fill(Path(rect), with: .color(.black))
                    i = j
                } else {
                    i += 1
                }
            }
        }
    }
}

enum BarcodeEncoder {
    private static let L = ["0001101", "0011001", "0010011", "0111101", "0100011",
                            "0110001", "0101111", "0111011", "0110111", "0001011"]
    private static let G = ["0100111", "0110011", "0011011", "0100001", "0011101",
                            "0111001", "0000101", "0010001", "0001001", "0010111"]
    private static let R = ["1110010", "1100110", "1101100", "1000010", "1011100",
                            "1001110", "1010000", "1000100", "1001000", "1110100"]
    private static let parity = ["LLLLLL", "LLGLGG", "LLGGLG", "LLGGGL", "LGLLGG",
                                 "LGGLLG", "LGGGLL", "LGLGLG", "LGLGGL", "LGGLGL"]

    /// EAN-13, UPC-A (12 digits) and EAN-8 with a valid check digit.
    /// Anything else returns nil and is drawn another way.
    static func eanModules(for code: String) -> [Bool]? {
        guard !code.isEmpty, code.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        let digits = code.compactMap { $0.wholeNumberValue }

        switch digits.count {
        case 13: return ean13(digits)
        case 12: return ean13([0] + digits)   // UPC-A is EAN-13 with a leading 0
        case 8:  return ean8(digits)
        default: return nil
        }
    }

    private static func validCheckDigit(_ d: [Int]) -> Bool {
        guard let check = d.last else { return false }
        var sum = 0
        for (i, v) in d.dropLast().reversed().enumerated() {
            sum += v * (i % 2 == 0 ? 3 : 1)
        }
        return (10 - sum % 10) % 10 == check
    }

    private static func ean13(_ d: [Int]) -> [Bool]? {
        guard d.count == 13, validCheckDigit(d) else { return nil }
        let pattern = Array(parity[d[0]])
        var bits = "101"
        for i in 0..<6 {
            let digit = d[i + 1]
            bits += pattern[i] == "L" ? L[digit] : G[digit]
        }
        bits += "01010"
        for i in 7..<13 { bits += R[d[i]] }
        bits += "101"
        return bits.map { $0 == "1" }
    }

    private static func ean8(_ d: [Int]) -> [Bool]? {
        guard d.count == 8, validCheckDigit(d) else { return nil }
        var bits = "101"
        for i in 0..<4 { bits += L[d[i]] }
        bits += "01010"
        for i in 4..<8 { bits += R[d[i]] }
        bits += "101"
        return bits.map { $0 == "1" }
    }

    /// Code 128 for ordinary text; QR for long or non-ASCII values.
    static func coreImage(for code: String) -> UIImage? {
        let output: CIImage?
        if let ascii = code.data(using: .ascii), code.count <= 40 {
            let filter = CIFilter.code128BarcodeGenerator()
            filter.message = ascii
            filter.quietSpace = 7
            output = filter.outputImage
        } else {
            let filter = CIFilter.qrCodeGenerator()
            filter.message = Data(code.utf8)
            filter.correctionLevel = "M"
            output = filter.outputImage
        }

        guard let image = output?.transformed(by: CGAffineTransform(scaleX: 8, y: 8)),
              let cgImage = CIContext().createCGImage(image, from: image.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
