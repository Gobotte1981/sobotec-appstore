import UIKit
import WebKit
import MapKit
import CoreLocation
import AVFoundation
@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let w = UIWindow(frame: UIScreen.main.bounds)
        w.rootViewController = StoreController()
        w.makeKeyAndVisible()
        window = w
        return true
    }
}
class StoreController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    var drive: DriveController?
    var layoutTimer: Timer?
    var layoutBusy = false
    func layoutDrive() {
        guard !layoutBusy else { return }; layoutBusy = true
        web.evaluateJavaScript("window.nativeDriveBounds ? window.nativeDriveBounds() : null") { [weak self] value, _ in
            guard let self = self else { return }; self.layoutBusy = false
            guard let d = self.drive else { return }
            guard let r = value as? [String: Double], let x = r["x"], let y = r["y"], let w = r["w"], let h = r["h"], w > 0, h > 0 else { d.view.isHidden = true; return }
            let frame = self.web.convert(CGRect(x:x,y:y,width:w,height:h), to:self.view).intersection(self.web.frame)
            if !frame.isNull && d.view.frame != frame { d.view.frame = frame }
            d.view.isHidden = false
        }
    }
    func removeDrive() {
        layoutTimer?.invalidate(); layoutTimer = nil
        if let d = drive { d.gps.stopUpdatingLocation(); d.willMove(toParent:nil); d.view.removeFromSuperview(); d.removeFromParent() }; drive = nil
        web.evaluateJavaScript("window.nativeDriveClosed && window.nativeDriveClosed()", completionHandler:nil)
    }
    lazy var web: WKWebView = {
        let config = WKWebViewConfiguration()
        config.userContentController.add(self, name: "otaInstall")
        config.userContentController.add(self, name: "nativeDrive")
        return WKWebView(frame: .zero, configuration: config)
    }()
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        if message.name == "nativeDrive", message.frameInfo.isMainFrame, message.frameInfo.securityOrigin.host == "shiny-block-f089.sobotec-allround.workers.dev", let command = message.body as? [String:String] {
            if command["action"] == "hide" { drive?.view.isHidden = true } else { layoutDrive() }; return
        }
        if message.name == "nativeDrive", message.frameInfo.isMainFrame, message.frameInfo.securityOrigin.host == "shiny-block-f089.sobotec-allround.workers.dev", let d = message.body as? String, d.count < 500 {
            if let old = drive { old.gps.stopUpdatingLocation(); old.willMove(toParent:nil); old.view.removeFromSuperview(); old.removeFromParent() }; layoutTimer?.invalidate()
            let vc = DriveController(); vc.destination = d; drive = vc; addChild(vc); vc.view.isHidden = true; view.addSubview(vc.view); vc.didMove(toParent:self); layoutDrive()
            layoutTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in self?.layoutDrive() }; return
        }
        guard message.frameInfo.isMainFrame, message.frameInfo.securityOrigin.host == "sobotec-appstore.sobotec-allround.workers.dev", let raw = message.body as? String, let url = URL(string: raw), url.scheme == "itms-services" else { return }
        UIApplication.shared.open(url, options: [:]) { ok in
            if !ok, let safari = URL(string: "https://sobotec-appstore.sobotec-allround.workers.dev") {
                UIApplication.shared.open(safari)
            }
        }
    }
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        web.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(web)
        NSLayoutConstraint.activate([web.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor), web.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor), web.leadingAnchor.constraint(equalTo: view.leadingAnchor), web.trailingAnchor.constraint(equalTo: view.trailingAnchor)])
        web.navigationDelegate = self
        web.uiDelegate = self
        let address = "https://shiny-block-f089.sobotec-allround.workers.dev" + ("Woolworth-Navigator" == "Sobotec-AppStore" ? "/?v=217" : "")
        web.load(URLRequest(url: URL(string: address)!, cachePolicy: .reloadIgnoringLocalCacheData))
    }
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let url = navigationAction.request.url, url.scheme == "maps" || url.host?.lowercased() == "maps.apple.com" {
            decisionHandler(.cancel)
            UIApplication.shared.open(url, options: [:])
            return
        }
        if let url = navigationAction.request.url, ["sidestore", "itms-services"].contains(url.scheme ?? "") {
            decisionHandler(.cancel)
            UIApplication.shared.open(url, options: [:]) { ok in
                if !ok, let safari = URL(string: "https://sobotec-appstore.sobotec-allround.workers.dev") {
                    UIApplication.shared.open(safari)
                }
            }
        } else { decisionHandler(.allow) }
    }
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let alert = UIAlertController(title: "Sobotec", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        present(alert, animated: true)
    }
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url { UIApplication.shared.open(url) }
        return nil
    }
}
class DriveController: UIViewController, CLLocationManagerDelegate, MKMapViewDelegate {
    var destination = ""
    let map = MKMapView()
    let gps = CLLocationManager()
    let info = UILabel()
    let maneuver = UILabel()
    let speech = AVSpeechSynthesizer()
    var muted = false
    var spoken = Set<String>()
    var routeEnd: CLLocationCoordinate2D?
    var lastRoute = Date.distantPast
    var routeBusy = false
    var activeRoute: MKRoute?
    var offRouteSince: Date?
    var lastSpeech = Date.distantPast
    var progress = 0.0
    var steps: [MKRoute.Step] = []
    var stepIndex = 0
    var follow = true
    var three = true
    var requested = false
    var lastCamera = Date.distantPast
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        map.delegate = self
        map.showsUserLocation = true
        map.isPitchEnabled = true
        map.showsCompass = true
        map.showsTraffic = true
        map.showsBuildings = true
        let stack = UIStackView()
        stack.axis = .vertical
        stack.translatesAutoresizingMaskIntoConstraints = false
        let bar = UIStackView()
        bar.distribution = .fillEqually
        for (title, action) in [("Live AN", #selector(toggleFollow(_:))), ("3D AN", #selector(toggleThree(_:))), ("Ton AN", #selector(toggleSound(_:))), ("Beenden", #selector(closeDrive))] {
            let b = UIButton(type: .system)
            b.setTitle(title, for: .normal)
            b.addTarget(self, action: action, for: .touchUpInside)
            bar.addArrangedSubview(b)
        }
        info.textColor = .white
        info.numberOfLines = 0
        info.text = "GPS wird gesucht"
        stack.addArrangedSubview(bar)
        maneuver.textColor = .white
        maneuver.backgroundColor = UIColor(white:0.09,alpha:1)
        maneuver.layer.cornerRadius = 12
        maneuver.clipsToBounds = true
        maneuver.font = .systemFont(ofSize: 26, weight: .bold)
        maneuver.numberOfLines = 0
        maneuver.textAlignment = .center
        maneuver.text = "Abbiegeassistent · Route wird gesucht"
        stack.addArrangedSubview(maneuver)
        stack.addArrangedSubview(map)
        info.backgroundColor = .white
        info.textColor = .black
        info.font = .systemFont(ofSize: 19, weight: .semibold)
        info.textAlignment = .center
        info.layer.cornerRadius = 14
        info.clipsToBounds = true
        stack.addArrangedSubview(info)
        maneuver.heightAnchor.constraint(greaterThanOrEqualToConstant: 80).isActive = true
        info.heightAnchor.constraint(greaterThanOrEqualToConstant: 58).isActive = true
        view.addSubview(stack)
        NSLayoutConstraint.activate([stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor), stack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor), stack.leadingAnchor.constraint(equalTo: view.leadingAnchor), stack.trailingAnchor.constraint(equalTo: view.trailingAnchor), bar.heightAnchor.constraint(equalToConstant: 48)])
        gps.delegate = self
        gps.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        gps.activityType = .automotiveNavigation
        gps.distanceFilter = 3
        gps.requestWhenInUseAuthorization()
        gps.startUpdatingLocation()
    }
    @objc func toggleFollow(_ b: UIButton) { follow.toggle(); b.setTitle(follow ? "Live AN" : "Live AUS", for: .normal) }
    @objc func toggleThree(_ b: UIButton) { three.toggle(); b.setTitle(three ? "3D AN" : "3D AUS", for: .normal); if let l = gps.location { camera(l) } }
    @objc func toggleSound(_ b: UIButton) { muted.toggle(); b.setTitle(muted ? "Ton AUS" : "Ton AN", for:.normal); if muted { speech.stopSpeaking(at:.immediate) } }
    func say(_ text: String) {
        guard !muted, !text.isEmpty, !speech.isSpeaking, Date().timeIntervalSince(lastSpeech) >= 12 else { return }
        lastSpeech = Date()
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode:.voicePrompt, options:[.duckOthers,.interruptSpokenAudioAndMixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        let u = AVSpeechUtterance(string:text)
        u.voice = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == "de-DE" && $0.gender == .female }.sorted { $0.quality.rawValue > $1.quality.rawValue }.first ?? AVSpeechSynthesisVoice(language:"de-DE")
        u.rate = AVSpeechUtteranceDefaultSpeechRate
        speech.speak(u)
    }
    @objc func closeDrive() { speech.stopSpeaking(at:.immediate); try? AVAudioSession.sharedInstance().setActive(false, options:.notifyOthersOnDeactivation); gps.stopUpdatingLocation(); (parent as? StoreController)?.removeDrive() }
    func camera(_ l: CLLocation) {
        let heading = l.course >= 0 ? l.course : map.camera.heading
        let ahead = three ? 100.0 : 0.0
        let radians = heading * .pi / 180
        let center = CLLocationCoordinate2D(latitude:l.coordinate.latitude + cos(radians)*ahead/111320, longitude:l.coordinate.longitude + sin(radians)*ahead/(111320*max(0.2,cos(l.coordinate.latitude * .pi / 180))))
        let cam = MKMapCamera(lookingAtCenter: center, fromDistance: max(350, min(1200, 350 + max(0,l.speed)*20)), pitch: three ? 65 : 0, heading: heading)
        map.setCamera(cam, animated: false)
    }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let l = locations.last else { return }
        if follow && !view.isHidden && Date().timeIntervalSince(lastCamera) >= 1 { lastCamera = Date(); camera(l) }
        if l.horizontalAccuracy > 0 && l.horizontalAccuracy < 40 {
            updateManeuver(l)
            if let end = routeEnd, let route = activeRoute, !routeBusy {
                let match = projection(l, route.polyline)
                if match.0 > 65 {
                    if offRouteSince == nil { offRouteSince = Date() }
                    if Date().timeIntervalSince(offRouteSince ?? Date()) > 12 && Date().timeIntervalSince(lastRoute) > 45 { offRouteSince = nil; routeAgain(l,end) }
                } else { offRouteSince = nil }
            }
        }
        guard !requested else { return }; requested = true
        let parts = destination.split(separator: ",").compactMap { Double($0) }
        if parts.count == 2, CLLocationCoordinate2DIsValid(CLLocationCoordinate2D(latitude: parts[0], longitude: parts[1])) { route(l, CLLocationCoordinate2D(latitude: parts[0], longitude: parts[1])) }
        else { CLGeocoder().geocodeAddressString(destination) { [weak self] marks, error in
            guard let self = self else { return }
            if let c = marks?.first?.location?.coordinate { self.route(l,c) } else { self.info.text = "Ziel nicht gefunden" }
        } }
    }
    func routeAgain(_ l: CLLocation, _ c: CLLocationCoordinate2D) { route(l,c) }
    func projection(_ l: CLLocation, _ line: MKPolyline) -> (Double,Double) {
        guard line.pointCount > 1 else { return (Double.infinity,0) }
        let p = MKMapPoint(l.coordinate), pts = line.points()
        var best = Double.infinity, along = 0.0, total = 0.0
        for i in 1..<line.pointCount {
            let a = pts[i-1], b = pts[i], dx = b.x-a.x, dy = b.y-a.y
            let denom = dx*dx+dy*dy
            let t = denom > 0 ? max(0,min(1,((p.x-a.x)*dx+(p.y-a.y)*dy)/denom)) : 0
            let q = MKMapPoint(x:a.x+t*dx,y:a.y+t*dy)
            let d = p.distance(to:q), len = a.distance(to:b)
            if d < best { best = d; along = total+t*len }
            total += len
        }
        return (best,along)
    }
    func updateManeuver(_ l: CLLocation) {
        guard let route = activeRoute, !steps.isEmpty else { return }
        let match = projection(l,route.polyline)
        guard match.0 < 65 else { return }
        progress = max(progress,match.1)
        while stepIndex < steps.count {
            let p = steps[stepIndex].polyline
            if p.pointCount == 0 { stepIndex += 1; continue }
            let c = p.points()[0].coordinate
            let at = projection(CLLocation(latitude:c.latitude,longitude:c.longitude),route.polyline).1
            if progress > at + 35 { stepIndex += 1; continue }
            let meters = max(0,at-progress)
            let instruction = steps[stepIndex].instructions
            maneuver.text = (meters >= 1000 ? String(format:"%.1f km",meters/1000) : String(format:"%.0f m",meters)) + "\n" + instruction
            let band = meters <= 55 ? 0 : meters <= 350 ? 1 : 2
            let key = String(stepIndex) + ":" + String(band)
            if band < 2 && !spoken.contains(key) && !muted && !speech.isSpeaking && Date().timeIntervalSince(lastSpeech) >= 12 {
                spoken.insert(key)
                if band == 0 { spoken.insert(String(stepIndex)+":1") }
                say(band == 0 ? instruction : "In etwa " + String(max(50,Int(meters/50)*50)) + " Metern. " + instruction)
            }
            break
        }
        if stepIndex >= steps.count { maneuver.text = "Route folgen" }
    }
    func route(_ l: CLLocation, _ c: CLLocationCoordinate2D) {
        routeEnd = c; lastRoute = Date(); routeBusy = true
        let r = MKDirections.Request()
        r.source = MKMapItem(placemark: MKPlacemark(coordinate: l.coordinate))
        r.destination = MKMapItem(placemark: MKPlacemark(coordinate: c))
        r.transportType = .automobile
        MKDirections(request: r).calculate { [weak self] response, error in
            guard let self = self else { return }
            self.routeBusy = false
            guard let route = response?.routes.first else { self.info.text = "Route nicht verfügbar"; return }
            self.map.removeOverlays(self.map.overlays); self.activeRoute = route
            self.map.addOverlay(route.polyline)
            self.steps = route.steps.filter { !$0.instructions.isEmpty }; self.stepIndex = 0; self.progress = 0; self.spoken.removeAll(); self.updateManeuver(l)
            let eta = DateFormatter(); eta.locale = Locale(identifier:"de_DE"); eta.dateFormat = "HH:mm"
            self.info.text = String(format: "%.1f km · %.0f Min. · Ankunft ", route.distance/1000, route.expectedTravelTime/60) + eta.string(from:Date().addingTimeInterval(route.expectedTravelTime))
        }
    }
    func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
        if let line = overlay as? MKPolyline { let r = MKPolylineRenderer(polyline: line); r.strokeColor = .systemBlue; r.lineWidth = 10; return r }
        return MKOverlayRenderer(overlay: overlay)
    }
}
