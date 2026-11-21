import CoreGraphics

@main
enum IceBarGlyphLayoutTests {
    static func main() {
        var assertions = 0
        func check(_ condition: Bool, _ description: String) {
            precondition(condition, description)
            assertions += 1
            print("PASS: \(description)")
        }
        let standard = IceBarGlyphLayout(pixelSize: CGSize(width: 32, height: 32), scale: 2)!
        let narrow = IceBarGlyphLayout(pixelSize: CGSize(width: 20, height: 28), scale: 2)!
        let wider = IceBarGlyphLayout(pixelSize: CGSize(width: 36, height: 36), scale: 2)!
        check(standard.slotSize == CGSize(width: 32, height: 22), "the captured 16-point Raycast glyph gets a standard slot")
        check(narrow.slotSize == standard.slotSize && wider.slotSize == standard.slotSize,
              "common icons with different visible widths have equally spaced centers")
        check(standard.glyphFrame.center == CGPoint(x: 16, y: 11), "the regular glyph is centered on both axes")
        check(narrow.glyphFrame.center == standard.glyphFrame.center, "a narrow chevron shares the same center as a square glyph")
        let wideText = IceBarGlyphLayout(pixelSize: CGSize(width: 160, height: 32), scale: 2)!
        check(wideText.slotSize.width == 94, "wide status text is not clipped or squeezed into an icon slot")
        check(wideText.glyphFrame.width == 80 && wideText.glyphFrame.height == 16,
              "layout preserves the glyph's native point size")
        let tall = IceBarGlyphLayout(pixelSize: CGSize(width: 24, height: 60), scale: 2)!
        check(tall.slotSize.height == 30, "an unusually tall source retains enough vertical space")
        let odd = IceBarGlyphLayout(pixelSize: CGSize(width: 31, height: 29), scale: 2)!
        check(abs(odd.glyphFrame.midX - odd.slotSize.width / 2) <= 0.25 &&
              abs(odd.glyphFrame.midY - odd.slotSize.height / 2) <= 0.25,
              "odd-pixel glyphs stay within half a device pixel of the center")
        check(odd.glyphFrame.minX * 2 == (odd.glyphFrame.minX * 2).rounded() &&
              odd.glyphFrame.minY * 2 == (odd.glyphFrame.minY * 2).rounded(),
              "Retina glyph origins use the device pixel grid instead of whole-point rounding")
        check(IceBarGlyphLayout(pixelSize: .zero, scale: 2) == nil, "empty crops cannot create a display slot")
        check(IceBarGlyphLayout(pixelSize: CGSize(width: 32, height: 32), scale: 0) == nil,
              "invalid capture scales are rejected")
        check(IceBarGlyphLayout(pixelSize: CGSize(width: CGFloat.nan, height: 32), scale: 2) == nil,
              "non-finite crop geometry cannot enter layout")
        print("\(assertions) Ice Bar glyph-layout assertions passed")
    }
}

private extension CGRect {
    var center: CGPoint { CGPoint(x: midX, y: midY) }
}
