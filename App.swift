import UIKit
import AVFoundation
import CoreImage

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window?.rootViewController = VRController()
        window?.makeKeyAndVisible()
        a.isIdleTimerDisabled = true
        return true
    }
}

class VRController: UIViewController, AVCaptureVideoDataOutputSampleBufferDelegate, UITableViewDataSource, UITableViewDelegate {
    let session = AVCaptureSession()
    let queue = DispatchQueue(label: "cam")
    let context = CIContext()
    let effects = makeEffects()
    var index = 0
    let eyes = [UIImageView(), UIImageView()]
    let labels = [UILabel(), UILabel()]
    let table = UITableView()
    var timer: Timer?

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscapeRight }
    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        for (e, l) in zip(eyes, labels) {
            e.contentMode = .scaleAspectFill
            e.clipsToBounds = true
            view.addSubview(e)
            l.textColor = .white
            l.textAlignment = .center
            l.font = .boldSystemFont(ofSize: 16)
            l.shadowColor = .black
            view.addSubview(l)
        }
        table.dataSource = self
        table.delegate = self
        table.isHidden = true
        view.addSubview(table)
        for d in [UISwipeGestureRecognizer.Direction.left, .right] {
            let s = UISwipeGestureRecognizer(target: self, action: #selector(swiped))
            s.direction = d
            view.addGestureRecognizer(s)
        }
        let tap = UITapGestureRecognizer(target: self, action: #selector(toggleList))
        tap.cancelsTouchesInView = false
        tap.delegate = self
        view.addGestureRecognizer(tap)
        view.addGestureRecognizer(UILongPressGestureRecognizer(target: self, action: #selector(autoMode)))
        show(0)
        AVCaptureDevice.requestAccess(for: .video) { ok in
            if ok { self.queue.async { self.startCamera() } }
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let w = view.bounds.width / 2, h = view.bounds.height
        for i in 0..<2 {
            eyes[i].frame = CGRect(x: CGFloat(i) * w, y: 0, width: w - 1, height: h)
            labels[i].frame = CGRect(x: CGFloat(i) * w, y: h - 50, width: w, height: 24)
        }
        table.frame = view.bounds.insetBy(dx: 100, dy: 20)
    }

    func startCamera() {
        session.sessionPreset = .hd1280x720
        guard let cam = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: cam), session.canAddInput(input) else { return }
        session.addInput(input)
        let out = AVCaptureVideoDataOutput()
        out.alwaysDiscardsLateVideoFrames = true
        out.setSampleBufferDelegate(self, queue: queue)
        session.addOutput(out)
        out.connection(with: .video)?.videoOrientation = .landscapeRight
        session.startRunning()
    }

    func captureOutput(_ o: AVCaptureOutput, didOutput buffer: CMSampleBuffer, from c: AVCaptureConnection) {
        guard let pixels = CMSampleBufferGetImageBuffer(buffer) else { return }
        let input = CIImage(cvPixelBuffer: pixels)
        var i = 0
        DispatchQueue.main.sync { i = self.index }
        let result = effects[i].apply(input)
        guard let cg = context.createCGImage(result, from: input.extent) else { return }
        let image = UIImage(cgImage: cg)
        DispatchQueue.main.async { self.eyes.forEach { $0.image = image } }
    }

    func show(_ i: Int) {
        index = (i + effects.count) % effects.count
        labels.forEach { l in
            l.text = "\(index + 1)/\(effects.count)  \(effects[index].name)"
            l.alpha = 1
            UIView.animate(withDuration: 0.5, delay: 2, options: [], animations: { l.alpha = 0 })
        }
    }

    @objc func swiped(_ s: UISwipeGestureRecognizer) { show(index + (s.direction == .left ? 1 : -1)) }
    @objc func toggleList() { table.isHidden.toggle() }
    @objc func autoMode(_ g: UILongPressGestureRecognizer) {
        guard g.state == .began else { return }
        if timer == nil {
            timer = Timer.scheduledTimer(withTimeInterval: 4, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                self.show(self.index + 1)
            }
            show(index + 1)
        } else {
            timer?.invalidate()
            timer = nil
        }
    }

    func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { effects.count }
    func tableView(_ t: UITableView, cellForRowAt p: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell()
        cell.textLabel?.text = "\(p.row + 1). \(effects[p.row].name)"
        return cell
    }
    func tableView(_ t: UITableView, didSelectRowAt p: IndexPath) {
        show(p.row)
        t.isHidden = true
    }
}

extension VRController: UIGestureRecognizerDelegate {
    // Liste açıkken listeye dokunmak listeyi kapatmasın
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        !(touch.view?.isDescendant(of: table) ?? false)
    }
}
