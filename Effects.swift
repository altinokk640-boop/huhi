import CoreImage
import UIKit

struct Effect { let name: String; let apply: (CIImage) -> CIImage }

func makeEffects() -> [Effect] {
    var list: [Effect] = []
    func add(_ n: String, _ f: @escaping (CIImage) -> CIImage) { list.append(Effect(name: n, apply: f)) }
    // Basit filtre
    func simple(_ n: String, _ filter: String, _ p: [String: Any] = [:]) {
        add(n) { $0.clampedToExtent().applyingFilter(filter, parameters: p) }
    }
    // Merkezli filtre; boyutlar görüntü yüksekliğine oranlı
    func centered(_ n: String, _ filter: String, _ p: [String: Any] = [:], rel: [String: CGFloat] = [:]) {
        add(n) { img in
            let e = img.extent
            var q = p
            q["inputCenter"] = CIVector(x: e.midX, y: e.midY)
            for (k, v) in rel { q[k] = v * e.height }
            return img.clampedToExtent().applyingFilter(filter, parameters: q)
        }
    }
    func scale(_ n: String, _ sx: CGFloat, _ sy: CGFloat) {
        add(n) { img in
            let c = CGPoint(x: img.extent.midX, y: img.extent.midY)
            let t = CGAffineTransform(translationX: c.x, y: c.y).scaledBy(x: sx, y: sy).translatedBy(x: -c.x, y: -c.y)
            return img.clampedToExtent().transformed(by: t)
        }
    }

    add("Normal") { $0 }
    scale("Her şey 2 kat büyük", 2, 2)
    scale("Her şey 3 kat büyük", 3, 3)
    scale("Dev dünyası 5x", 5, 5)
    scale("Minik dünya", 0.5, 0.5)
    scale("Ters dünya", 1, -1)
    scale("Ayna", -1, 1)
    scale("Baş aşağı ayna", -1, -1)
    scale("Uzun insanlar", 1, 1.8)
    scale("Geniş insanlar", 1.8, 1)

    let channels: [(String, [Int])] = [("RBG",[0,2,1]),("GRB",[1,0,2]),("GBR",[1,2,0]),("BRG",[2,0,1]),("BGR",[2,1,0])]
    for (n, o) in channels {
        func v(_ i: Int) -> CIVector { CIVector(x: i == 0 ? 1 : 0, y: i == 1 ? 1 : 0, z: i == 2 ? 1 : 0, w: 0) }
        simple("Renk takası " + n, "CIColorMatrix", ["inputRVector": v(o[0]), "inputGVector": v(o[1]), "inputBVector": v(o[2])])
    }
    for d in stride(from: 30, through: 330, by: 30) {
        simple("Renk çevir \(d)°", "CIHueAdjust", ["inputAngle": Double(d) * .pi / 180])
    }

    let tints: [(String, UIColor)] = [("Kırmızı",.red),("Yeşil",.green),("Mavi",.blue),("Sarı",.yellow),("Mor",.purple),("Turuncu",.orange),("Camgöbeği",.cyan),("Pembe",.magenta),("Kahve",.brown),("Gri",.gray)]
    for (n, c) in tints {
        simple(n + " dünya", "CIColorMonochrome", ["inputColor": CIColor(color: c), "inputIntensity": 1.0])
    }

    let duo: [(String, UIColor, UIColor)] = [("Gece görüşü",.black,.green),("Lav",.red,.yellow),("Okyanus",.blue,.cyan),("Synthwave",.purple,.orange),("Matrix",.black,.cyan),("Zehir",.purple,.green),("Buz",.blue,.white),("Kan",.black,.red),("Altın",.brown,.yellow),("Şeker",.magenta,.cyan)]
    for (n, a, b) in duo {
        simple(n, "CIFalseColor", ["inputColor0": CIColor(color: a), "inputColor1": CIColor(color: b)])
    }

    for (n, f) in [("Krom","CIPhotoEffectChrome"),("Soluk","CIPhotoEffectFade"),("Anlık","CIPhotoEffectInstant"),("Siyah beyaz","CIPhotoEffectMono"),("Noir","CIPhotoEffectNoir"),("Eski film","CIPhotoEffectProcess"),("Tonal","CIPhotoEffectTonal"),("Nostalji","CIPhotoEffectTransfer"),("Negatif","CIColorInvert"),("Termal","CIThermal"),("Röntgen","CIXRay"),("Çizgi roman","CIComicEffect")] {
        simple(n, f)
    }
    simple("Sepya", "CISepiaTone", ["inputIntensity": 1.0])
    simple("Poster", "CIColorPosterize", ["inputLevels": 4])
    simple("Aşırı canlı", "CIColorControls", ["inputSaturation": 3.0])
    simple("Yüksek kontrast", "CIColorControls", ["inputContrast": 2.0])
    simple("Karanlık", "CIExposureAdjust", ["inputEV": -2.0])
    simple("Aşırı parlak", "CIExposureAdjust", ["inputEV": 1.5])
    simple("Tünel görüşü", "CIVignette", ["inputIntensity": 2.0, "inputRadius": 20.0])

    centered("Balon", "CIBumpDistortion", ["inputScale": 0.6], rel: ["inputRadius": 0.6])
    centered("Çukur", "CIBumpDistortion", ["inputScale": -0.6], rel: ["inputRadius": 0.6])
    centered("Dev balon", "CIBumpDistortion", ["inputScale": 0.8], rel: ["inputRadius": 1.1])
    centered("Silindir", "CIBumpDistortionLinear", ["inputScale": 0.7, "inputAngle": 1.57], rel: ["inputRadius": 0.5])
    centered("Sıkıştır", "CIPinchDistortion", ["inputScale": 0.7], rel: ["inputRadius": 0.7])
    centered("Girdap", "CITwirlDistortion", ["inputAngle": 3.14], rel: ["inputRadius": 0.6])
    centered("Ters girdap", "CITwirlDistortion", ["inputAngle": -3.14], rel: ["inputRadius": 0.6])
    centered("Kasırga", "CIVortexDistortion", ["inputAngle": 30.0], rel: ["inputRadius": 0.6])
    centered("Kara delik", "CIHoleDistortion", rel: ["inputRadius": 0.15])
    centered("Daire sıçrama", "CICircleSplashDistortion", rel: ["inputRadius": 0.25])
    centered("Işık tüneli", "CILightTunnel", ["inputRotation": 1.0], rel: ["inputRadius": 0.3])
    centered("Mercek halkası", "CITorusLensDistortion", ["inputRefraction": 1.7], rel: ["inputRadius": 0.4, "inputWidth": 0.2])
    centered("Gezegen", "CICircularWrap", ["inputAngle": 0.0], rel: ["inputRadius": 0.2])
    for c in [3, 4, 6, 8, 12] {
        centered("Kaleydoskop \(c)", "CIKaleidoscope", ["inputCount": c])
    }
    add("Üçgen kaleydoskop") { img in
        img.applyingFilter("CITriangleKaleidoscope", parameters: ["inputPoint": CIVector(x: img.extent.midX, y: img.extent.midY), "inputSize": img.extent.height / 2])
    }
    for (n, f) in [("4'lü yansıma","CIFourfoldReflectedTile"),("4'lü dönen","CIFourfoldRotatedTile"),("4'lü kaydırma","CIFourfoldTranslatedTile"),("6'lı yansıma","CISixfoldReflectedTile"),("6'lı dönen","CISixfoldRotatedTile"),("8'li yansıma","CIEightfoldReflectedTile"),("12'li yansıma","CITwelvefoldReflectedTile"),("Kayan ayna","CIGlideReflectedTile")] {
        centered(n, f, rel: ["inputWidth": 0.4])
    }
    centered("Optik döşeme", "CIOpTile", ["inputScale": 2.8], rel: ["inputWidth": 0.1])

    for (n, s) in [("Piksel küçük", 0.012), ("Minecraft", 0.03), ("Piksel dev", 0.07)] {
        centered(n, "CIPixellate", rel: ["inputScale": CGFloat(s)])
    }
    for (n, s) in [("Petek", 0.02), ("Büyük petek", 0.05)] {
        centered(n, "CIHexagonalPixellate", rel: ["inputScale": CGFloat(s)])
    }
    for (n, r) in [("Kristal", 0.02), ("Büyük kristal", 0.05)] {
        centered(n, "CICrystallize", rel: ["inputRadius": CGFloat(r)])
    }
    for (n, r) in [("Noktacılık", 0.012), ("Yağlı boya noktalar", 0.03)] {
        centered(n, "CIPointillize", rel: ["inputRadius": CGFloat(r)])
    }
    simple("Neon kenarlar", "CIEdges", ["inputIntensity": 8.0])
    simple("Gravür", "CIEdgeWork", ["inputRadius": 3.0])
    add("Karakalem") { img in
        img.applyingFilter("CILineOverlay").composited(over: CIImage(color: .white).cropped(to: img.extent))
    }
    simple("Rüya", "CIBloom", ["inputRadius": 15.0, "inputIntensity": 1.0])
    simple("Kasvet", "CIGloom", ["inputRadius": 15.0, "inputIntensity": 1.0])
    simple("Bulanık görüş", "CIGaussianBlur", ["inputRadius": 10.0])
    simple("Hız bulanıklığı", "CIMotionBlur", ["inputRadius": 25.0])
    centered("Işınlanma", "CIZoomBlur", ["inputAmount": 25.0])
    centered("Gazete noktası", "CIDotScreen", ["inputWidth": 8.0])
    centered("Çizgi ekran", "CILineScreen", ["inputWidth": 8.0])
    centered("Halka ekran", "CICircularScreen", ["inputWidth": 8.0])
    centered("Tarama", "CIHatchedScreen", ["inputWidth": 8.0])
    centered("Matbaa CMYK", "CICMYKHalftone", ["inputWidth": 8.0])
    simple("Keskin", "CISharpenLuminance", ["inputSharpness": 3.0])
    simple("HDR havası", "CIUnsharpMask", ["inputRadius": 10.0, "inputIntensity": 2.0])
    simple("Şişman ışıklar", "CIMorphologyMaximum", ["inputRadius": 8.0])
    simple("Koyu lekeler", "CIMorphologyMinimum", ["inputRadius": 8.0])
    return list
}
