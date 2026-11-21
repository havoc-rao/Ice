import CoreGraphics

struct IceBarGlyphLayout {
    let slotSize: CGSize
    let glyphFrame: CGRect

    init?(pixelSize: CGSize, scale: CGFloat) {
        guard [pixelSize.width, pixelSize.height, scale].allSatisfy(\.isFinite),
              pixelSize.width > 0, pixelSize.height > 0, scale > 0 else { return nil }
        let glyphSize = CGSize(width: pixelSize.width / scale, height: pixelSize.height / scale)
        guard [glyphSize.width, glyphSize.height].allSatisfy(\.isFinite) else { return nil }
        slotSize = CGSize(width: max(32, glyphSize.width + 14), height: max(22, glyphSize.height))
        guard [slotSize.width * scale, slotSize.height * scale].allSatisfy(\.isFinite) else { return nil }
        glyphFrame = CGRect(
            x: (((slotSize.width - glyphSize.width) / 2) * scale).rounded() / scale,
            y: (((slotSize.height - glyphSize.height) / 2) * scale).rounded() / scale,
            width: glyphSize.width,
            height: glyphSize.height
        )
    }
}
