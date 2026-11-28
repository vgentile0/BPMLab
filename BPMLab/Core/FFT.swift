import Foundation

/// FFT radix-2 iterativa (Cooley–Tukey) in-place su parte reale e immaginaria.
///
/// Scritta in Swift puro, senza Accelerate, così il core resta compilabile e
/// testabile anche fuori da iOS (`swift test`). Per 1024 punti a ~190 frame/s
/// il costo su iPhone è trascurabile.
struct FFT {
    let size: Int
    private let cosTable: [Float]
    private let sinTable: [Float]
    private let bitReversed: [Int]

    init(size: Int) {
        precondition(size >= 2 && size & (size - 1) == 0, "La dimensione della FFT deve essere una potenza di 2")
        self.size = size
        let levels = size.trailingZeroBitCount

        var c = [Float](repeating: 0, count: size / 2)
        var s = [Float](repeating: 0, count: size / 2)
        for k in 0..<(size / 2) {
            let angle = -2.0 * Double.pi * Double(k) / Double(size)
            c[k] = Float(cos(angle))
            s[k] = Float(sin(angle))
        }

        var rev = [Int](repeating: 0, count: size)
        for i in 0..<size {
            var x = i
            var r = 0
            for _ in 0..<levels {
                r = (r << 1) | (x & 1)
                x >>= 1
            }
            rev[i] = r
        }

        cosTable = c
        sinTable = s
        bitReversed = rev
    }

    /// Trasformata diretta: X[k] = Σ x[n]·e^(−2πi·kn/N), calcolata sul posto.
    func forward(real: inout [Float], imag: inout [Float]) {
        precondition(real.count == size && imag.count == size)
        let n = size
        real.withUnsafeMutableBufferPointer { re in
            imag.withUnsafeMutableBufferPointer { im in
                cosTable.withUnsafeBufferPointer { ct in
                    sinTable.withUnsafeBufferPointer { st in
                        bitReversed.withUnsafeBufferPointer { br in
                            for i in 0..<n {
                                let j = br[i]
                                if j > i {
                                    re.swapAt(i, j)
                                    im.swapAt(i, j)
                                }
                            }
                            var length = 2
                            while length <= n {
                                let half = length / 2
                                let step = n / length
                                var start = 0
                                while start < n {
                                    for k in 0..<half {
                                        let wr = ct[k * step]
                                        let wi = st[k * step]
                                        let a = start + k
                                        let b = a + half
                                        let xr = re[b] * wr - im[b] * wi
                                        let xi = re[b] * wi + im[b] * wr
                                        re[b] = re[a] - xr
                                        im[b] = im[a] - xi
                                        re[a] += xr
                                        im[a] += xi
                                    }
                                    start += length
                                }
                                length <<= 1
                            }
                        }
                    }
                }
            }
        }
    }
}
