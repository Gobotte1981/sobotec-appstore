import SwiftUI
import UIKit
import WebKit
import PhotosUI
@main struct Launcher: App { var body: some Scene { WindowGroup { Home() } } }
struct Entry: Identifiable, Codable {
 var id: String { name }
 let name: String
 let icon: String
 let url: String
 let group: String
 let color: Int
}
struct Home: View {
 @State private var search = ""
 @State private var wallpaperItem: PhotosPickerItem?
 @AppStorage("wallpaperDim") private var wallpaperDim = 0.25
 @AppStorage("wallpaperFill") private var wallpaperFill = true
 @State private var wallpaper: UIImage? = nil
 private var wallpaperFile: URL { FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0].appendingPathComponent("launcher-wallpaper.jpg") }
 @AppStorage("widgetBattery") private var widgetBattery = true
 @AppStorage("widgetDate") private var widgetDate = true
 @AppStorage("widgetNotes") private var widgetNotes = false
 @AppStorage("widgetQuickApps") private var widgetQuickApps = true
 @AppStorage("widgetNoteText") private var widgetNoteText = ""
 @State private var webPage: URL? = nil
 @State private var animateBackground = false
 @AppStorage("playfulEffects") private var playfulEffects = false
 @State private var pulse = false
 @Environment(\.accessibilityReduceMotion) private var reduceMotion
 @State private var drawer = false
 @State private var control = false
 @AppStorage("showClock") private var showClock = true
 @AppStorage("columns") private var columns = 4
 @AppStorage("hideNames") private var hideNames = false
 @AppStorage("hiddenApps") private var hiddenApps = ""
 @AppStorage("dockNames") private var dockNames = "Telefon;Nachrichten;Safari;Mail"
 @AppStorage("sortApps") private var sortApps = false
 @State private var brightness = Double(UIScreen.main.brightness)
 var favoriteNames: [String] { favorites.split(separator:";").map(String.init) }
 var hiddenNames: [String] { hiddenApps.split(separator:";").map(String.init) }
 var dockApps: [Entry] { dockNames.split(separator:";").compactMap { name in all.first { $0.name == String(name) } } }
 func toggleFavorite(_ app:Entry) { var names = favoriteNames; if names.contains(app.name) { names.removeAll { $0 == app.name } } else { names.append(app.name) }; favorites = names.joined(separator:";") }
 func toggleDock(_ app:Entry) { var names = dockNames.split(separator:";").map(String.init); if names.contains(app.name) { names.removeAll { $0 == app.name } } else { if names.count >= 4 { names.removeFirst() }; names.append(app.name) }; dockNames = names.joined(separator:";") }
 @State private var folder = ""
 @State private var settings = false
 @State private var systemMode = false
 @State private var guidedStatus = ""
 @Environment(\.scenePhase) private var scenePhase
 @AppStorage("resetOnReturn") private var resetOnReturn = true
 @State private var message = ""
 @State private var newName = ""
 @State private var shortcutApp: Entry? = nil
 @State private var shortcutName = ""
 @AppStorage("systemShortcuts") private var shortcutData = Data()
 var systemShortcuts: [String:String] { (try? JSONDecoder().decode([String:String].self,from:shortcutData)) ?? [:] }
 @State private var newURL = ""
 @AppStorage("customApps") private var customData = Data()
 @AppStorage("accent") private var accent = 0
 @AppStorage("large") private var large = false
 @AppStorage("favorites") private var favorites = ""
 @Environment(\.openURL) private var openURL
 let apps = [
 Entry(name:"Handwerker",icon:"hammer.fill",url:"https://sobotec-fusion-test.sobotec-allround.workers.dev",group:"Sobotec",color:2),
 Entry(name:"Navigator",icon:"location.fill",url:"https://shiny-block-f089.sobotec-allround.workers.dev",group:"Sobotec",color:0),
 Entry(name:"AppStore",icon:"bag.fill",url:"https://sobotec-appstore.sobotec-allround.workers.dev",group:"Sobotec",color:1),
 Entry(name:"Safari",icon:"safari.fill",url:"https://www.apple.com",group:"Internet",color:0),
 Entry(name:"Karten",icon:"map.fill",url:"https://maps.apple.com/",group:"Reisen",color:3),
 Entry(name:"Telefon",icon:"phone.fill",url:"",group:"Kommunikation",color:3),
 Entry(name:"Nachrichten",icon:"message.fill",url:"sms:",group:"Kommunikation",color:3),
 Entry(name:"Mail",icon:"envelope.fill",url:"mailto:",group:"Kommunikation",color:0),
 Entry(name:"FaceTime",icon:"video.fill",url:"",group:"Kommunikation",color:3),
 Entry(name:"Musik",icon:"music.note",url:"https://music.apple.com/",group:"Medien",color:2),
 Entry(name:"Podcasts",icon:"mic.fill",url:"https://podcasts.apple.com/",group:"Medien",color:1),
 Entry(name:"Apple TV",icon:"tv.fill",url:"https://tv.apple.com/",group:"Medien",color:4),
 Entry(name:"Bücher",icon:"book.fill",url:"https://books.apple.com/",group:"Medien",color:5),
 Entry(name:"Fotos",icon:"photo.on.rectangle",url:"",group:"Medien",color:5),
 Entry(name:"Kamera",icon:"camera.fill",url:"",group:"Medien",color:4),
 Entry(name:"Kalender",icon:"calendar",url:"",group:"System",color:2),
 Entry(name:"Uhr",icon:"clock.fill",url:"",group:"System",color:4),
 Entry(name:"Notizen",icon:"note.text",url:"",group:"System",color:5),
 Entry(name:"Erinnerungen",icon:"checklist",url:"",group:"System",color:0),
 Entry(name:"Dateien",icon:"folder.fill",url:"",group:"System",color:0),
 Entry(name:"Rechner",icon:"plus.forwardslash.minus",url:"",group:"System",color:5),
 Entry(name:"Wetter",icon:"cloud.sun.fill",url:"https://weather.apple.com/",group:"System",color:0),
 Entry(name:"Health",icon:"heart.fill",url:"",group:"System",color:2),
 Entry(name:"Wallet",icon:"wallet.pass.fill",url:"",group:"System",color:4),
 Entry(name:"Einstellungen",icon:"gearshape.fill",url:"",group:"System",color:4),
 Entry(name:"Apple App Store",icon:"a.circle.fill",url:"https://apps.apple.com/",group:"Internet",color:0),
 Entry(name:"Kontakte",icon:"person.crop.circle",url:"",group:"Kommunikation",color:3),
 Entry(name:"Kurzbefehle",icon:"square.stack",url:"shortcuts://",group:"System",color:1),
 Entry(name:"Wo ist?",icon:"location.circle",url:"",group:"System",color:3),
 Entry(name:"Sprachmemos",icon:"waveform",url:"",group:"Medien",color:2),
 Entry(name:"Kompass",icon:"location.north.circle",url:"",group:"System",color:4),
 Entry(name:"Maßband",icon:"ruler",url:"",group:"System",color:4),
 Entry(name:"Übersetzen",icon:"character.bubble",url:"",group:"System",color:0),
 Entry(name:"Passwörter",icon:"key.fill",url:"",group:"System",color:4),
 Entry(name:"Home",icon:"house.fill",url:"",group:"System",color:5),
 Entry(name:"Fitness",icon:"figure.run",url:"",group:"System",color:3),
 Entry(name:"Watch",icon:"applewatch",url:"",group:"System",color:4),
 Entry(name:"Freeform",icon:"scribble",url:"",group:"System",color:0),
 Entry(name:"Journal",icon:"book.closed",url:"",group:"System",color:1),
 Entry(name:"Tipps",icon:"lightbulb.fill",url:"",group:"System",color:5),
 Entry(name:"iTunes Store",icon:"star.fill",url:"https://itunes.apple.com/",group:"Medien",color:1)]
 var all: [Entry] { apps + ((try? JSONDecoder().decode([Entry].self,from:customData)) ?? []) }
 let palette: [Color] = [.cyan,.purple,.pink,.green,.gray,.orange]
 var tint: Color { palette[max(0,min(accent,5))] }
 var filtered: [Entry] {
 let items = all.filter { !hiddenNames.contains($0.name) && (search.isEmpty || $0.name.localizedCaseInsensitiveContains(search)) && (folder.isEmpty || (folder == "Favoriten" ? favoriteNames.contains($0.name) : $0.group == folder)) }
 return sortApps || drawer ? items.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending } : items
 }
 var body: some View {
 GeometryReader { geo in
 let compact = geo.size.height < 850
 ZStack {
 ZStack {
 Color(red:0.12,green:0.10,blue:0.32)
 RadialGradient(colors:[Color(red:0.08,green:0.48,blue:0.83),.clear],center:.topLeading,startRadius:0,endRadius:geo.size.width * 0.85)
 RadialGradient(colors:[Color(red:0.53,green:0.20,blue:0.55),.clear],center:.trailing,startRadius:0,endRadius:geo.size.width * 0.65)
 }.ignoresSafeArea()
  if let wallpaper = wallpaper { Image(uiImage:wallpaper).resizable().aspectRatio(contentMode:wallpaperFill ? .fill : .fit).frame(width:geo.size.width,height:geo.size.height).clipped().overlay(Color.black.opacity(wallpaperDim)).ignoresSafeArea() }
 VStack(spacing:compact ? 8 : 12) {
 HStack { VStack(alignment:.leading,spacing:4) { Text("SOBOTEC").font(.system(size:10,weight:.semibold)).tracking(1).foregroundStyle(Color(red:0.72,green:0.77,blue:0.85)); Text("Apps").font(.system(size:compact ? 22 : 28,weight:.bold)).tracking(-0.5) }; Spacer(); Button { systemMode = true } label: { Image(systemName:"house.circle").font(.title2) }; Button { control = true } label: { Image(systemName:"switch.2").font(.title2) }; Button { settings = true } label: { Image(systemName:"slider.horizontal.3").font(.title2) } }
 if !drawer && search.isEmpty && folder.isEmpty {
 if showClock || widgetBattery || widgetDate {
 TimelineView(.periodic(from:Date(),by:15)) { context in
 HStack(spacing:8) {
 if showClock { Text(context.date,style:.time).font(.system(size:16,weight:.semibold,design:.rounded)) }
 if widgetDate { Text(context.date,style:.date).font(.caption).lineLimit(1) }
 Spacer(minLength:0)
 if widgetBattery { Image(systemName:"battery.50percent"); Text(UIDevice.current.batteryLevel < 0 ? "—" : "\(Int(UIDevice.current.batteryLevel * 100))%").font(.caption.monospacedDigit()) }
 }.padding(8).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:12))
 }
 }
 if widgetNotes { HStack { Image(systemName:"note.text"); TextField("Kurze Notiz",text:$widgetNoteText) }.padding(10).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:14)) }
 }
 if !drawer && search.isEmpty && folder.isEmpty && widgetQuickApps {
 HStack(spacing:8) {
 ForEach(Array(apps.prefix(3))) { app in
 Button { launch(app) } label: {
 HStack(spacing:6) { Image(systemName:app.icon).font(.system(size:18,weight:.medium)); Text(app.name).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7); Spacer(minLength:0)
 
 }.padding(9).frame(maxWidth:.infinity).frame(height:44).background(.white.opacity(0.08),in:RoundedRectangle(cornerRadius:14))
 }.buttonStyle(SpringTileStyle(enabled:playfulEffects && !reduceMotion))
 }
 }.padding(.vertical,2)
 }

 ScrollView(.horizontal,showsIndicators:false) { HStack { ForEach(["","Favoriten","Sobotec","Kommunikation","System","Medien","Internet","Reisen","Eigene"],id:\.self) { g in Button(g.isEmpty ? "Alle" : g) { folder = g }.font(.caption.bold()).padding(6).background(folder == g ? Color(red:0.23,green:0.58,blue:0.94) : Color.white.opacity(0.07),in:Capsule()) } } }
 ScrollView {
 LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:8),count:geo.size.width > 1000 ? 8 : geo.size.width > 650 ? 6 : (large ? 2 : max(3,min(columns,4)))),spacing:16) {
 ForEach(filtered) { app in tile(app, iconSize:compact ? 48 : 56) }
 }.padding(.vertical,6)
 }.frame(maxHeight:.infinity).layoutPriority(1)

 HStack(spacing:12) { ForEach(dockApps) { app in tile(app,label:false,iconSize:44) } }.padding(6).frame(maxWidth:360).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:24))
 HStack { Image(systemName:"magnifyingglass"); TextField("Apps suchen",text:$search); Button { drawer.toggle(); folder = "" } label: { Image(systemName:"square.grid.3x3.fill") } }.padding(10).frame(maxWidth:420).background(.ultraThinMaterial,in:Capsule())
 }.padding(.horizontal,geo.size.width > 650 ? 20 : 12).padding(.vertical,8)
 .simultaneousGesture(DragGesture(minimumDistance:45).onEnded { v in if abs(v.translation.width) > abs(v.translation.height) { return }; if v.startLocation.y > geo.size.height * 0.75 && v.translation.height < -65 { drawer = true; folder = "" }; if v.startLocation.y < 85 && v.translation.height > 65 { control = true } })
 }.foregroundStyle(.white)
 }.onAppear { wallpaper = UIImage(contentsOfFile:wallpaperFile.path); UIDevice.current.isBatteryMonitoringEnabled = true; if !reduceMotion && playfulEffects { withAnimation(.easeInOut(duration:8).repeatForever(autoreverses:true)) { animateBackground = true } } }.animation(reduceMotion ? nil : .easeInOut(duration:0.22),value:drawer).animation(reduceMotion ? nil : .easeInOut(duration:0.22),value:folder).fullScreenCover(isPresented:Binding(get:{webPage != nil},set:{if !$0 {webPage = nil}})) { if let url = webPage { LauncherBrowser(url:url,onHome:{webPage = nil}) } }.onChange(of:wallpaperItem) { item in Task { if let data = try? await item?.loadTransferable(type:Data.self), let original = UIImage(data:data) { let ratio = min(1,2400 / max(original.size.width,original.size.height)); let size = CGSize(width:original.size.width * ratio,height:original.size.height * ratio); let resized = UIGraphicsImageRenderer(size:size).image { _ in original.draw(in:CGRect(origin:.zero,size:size)) }; if let jpeg = resized.jpegData(compressionQuality:0.85) { try? jpeg.write(to:wallpaperFile,options:.atomic); wallpaper = resized } } } }.preferredColorScheme(.dark).alert("App öffnen",isPresented:Binding(get:{ !message.isEmpty },set:{ if !$0 { message = "" } })) { Button("OK") { message = "" } } message: { Text(message) }
 .sheet(item:$shortcutApp) { app in NavigationStack { Form {
 Section("System-App verbinden") { Text("Erstelle in Apples Kurzbefehle-App einen Kurzbefehl mit der Aktion App öffnen und wähle " + app.name + ". Gib hier denselben Namen ein."); TextField("Name des Kurzbefehls",text:$shortcutName); Button("Kurzbefehle öffnen") { if let url = URL(string:"shortcuts://") { openURL(url) } }; Button("Verknüpfung speichern") { let name = shortcutName.trimmingCharacters(in:.whitespacesAndNewlines); guard !name.isEmpty else { return }; var links = systemShortcuts; links[app.name] = name; shortcutData = (try? JSONEncoder().encode(links)) ?? Data(); shortcutApp = nil }; Button("Verknüpfung entfernen",role:.destructive) { var links = systemShortcuts; links.removeValue(forKey:app.name); shortcutData = (try? JSONEncoder().encode(links)) ?? Data(); shortcutApp = nil } }
 }.navigationTitle(app.name).toolbar { Button("Schließen") { shortcutApp = nil } } } }
 .sheet(isPresented:$systemMode) { NavigationStack { Form {
 Section("Startoberfläche") { Toggle("Beim Zurückkehren Startseite anzeigen",isOn:$resetOnReturn); Text("iOS erlaubt keinen Ersatz des System-Homescreens. Die Option setzt nur die Ansicht innerhalb des Launchers zurück.") }
 Section("Automatische Rückkehr") { Text("In Kurzbefehle → Automation → App eine App auswählen, Wird geschlossen und Sofort ausführen wählen. Aktion App öffnen hinzufügen und Sobotec Launcher auswählen."); Button("Kurzbefehle öffnen") { if let url = URL(string:"shortcuts://") { openURL(url) } } }
 Section("Geführter Zugriff") { Text("In iOS Einstellungen → Bedienungshilfen → Geführter Zugriff aktivieren. Danach Launcher öffnen und die Seitentaste beziehungsweise Home-Taste dreimal drücken."); Button("App-Einstellungen öffnen") { if let url = URL(string:UIApplication.openSettingsURLString) { openURL(url) } } }
 Section("MDM / Kiosk") { Text("Ein beaufsichtigtes Gerät kann durch seine MDM-Verwaltung im Einzel-App-Modus auf de.sobotec.launcher festgelegt werden. Dies verhindert die normale Nutzung anderer Apps. Keine automatische Aktivierung.") }
 }.navigationTitle("Systemlauncher").toolbar { Button("Fertig") { systemMode = false } } } }
 .sheet(isPresented:$control) { NavigationStack { Form {
 Section("Kontrollzentrum") { Slider(value:$brightness,in:0...1).onChange(of:brightness) { value in UIScreen.main.brightness = CGFloat(value) }; Toggle("Uhr-Widget",isOn:$showClock); Toggle("App-Namen ausblenden",isOn:$hideNames); Button("iOS App-Einstellungen öffnen") { if let url = URL(string:UIApplication.openSettingsURLString) { openURL(url) } } }
 }.navigationTitle("Kontrollzentrum").toolbar { Button("Fertig") { control = false } } }.presentationDetents([.medium,.large]) }
 .onChange(of:scenePhase) { phase in if phase == .active && resetOnReturn && webPage == nil && shortcutApp == nil && !settings && !systemMode { drawer = false; folder = ""; search = "" } }
 .sheet(isPresented:$settings) { NavigationStack { Form {
 Section("Systemlauncher") { Toggle("Beim Zurückkehren Startseite anzeigen",isOn:$resetOnReturn) }
 Section("Hintergrundbild") { PhotosPicker(selection:$wallpaperItem,matching:.images) { Label("Foto aus Mediathek auswählen",systemImage:"photo") }; Toggle("Bildschirm ausfüllen",isOn:$wallpaperFill); Slider(value:$wallpaperDim,in:0...0.75) { Text("Abdunklung") }; Button("Standardhintergrund wiederherstellen",role:.destructive) { try? FileManager.default.removeItem(at:wallpaperFile); wallpaper = nil; wallpaperItem = nil } }
 Section("Widgets") { Toggle("Uhrzeit",isOn:$showClock); Toggle("Akku",isOn:$widgetBattery); Toggle("Datum",isOn:$widgetDate); Toggle("Notiz",isOn:$widgetNotes); Toggle("Sobotec Schnellstart",isOn:$widgetQuickApps); Text("Widgets werden innerhalb des Launchers angezeigt. iOS-Systemwidgets anderer Apps können hier nicht direkt eingebettet werden.") }
 Section("Design") { Picker("Akzentfarbe",selection:$accent) { Text("Cyan").tag(0); Text("Violett").tag(1); Text("Pink").tag(2); Text("Grün").tag(3); Text("Grau").tag(4); Text("Orange").tag(5) }; Toggle("Große Symbole",isOn:$large); Toggle("Spielerische Effekte",isOn:$playfulEffects); Picker("Raster",selection:$columns) { Text("3 Spalten").tag(3); Text("4 Spalten").tag(4); Text("5 Spalten").tag(5) }; Toggle("App-Namen ausblenden",isOn:$hideNames); Toggle("Uhr-Widget",isOn:$showClock); Toggle("Alphabetisch sortieren",isOn:$sortApps) }
 Section("Ausgeblendete Apps") { ForEach(hiddenNames,id:\.self) { name in Button("Einblenden: " + name) { hiddenApps = hiddenNames.filter { $0 != name }.joined(separator:";") } } }
 Section("App hinzufügen") { TextField("App-Name",text:$newName); TextField("URL oder App-Link",text:$newURL).textInputAutocapitalization(.never).autocorrectionDisabled(); Button("Speichern") { if !newName.isEmpty, let u = URL(string:newURL), u.scheme != nil, !all.contains(where:{$0.name == newName}) { var list = (try? JSONDecoder().decode([Entry].self,from:customData)) ?? []; list.append(Entry(name:newName,icon:"app.fill",url:newURL,group:"Eigene",color:1)); customData = (try? JSONEncoder().encode(list)) ?? Data(); newName = ""; newURL = "" } } }
 Section { Text("iOS erlaubt keine automatische Liste installierter Apps. System-Apps ohne direkten Link können über einen selbst eingerichteten Apple-Kurzbefehl geöffnet werden.") }
 }.navigationTitle("Launcher").toolbar { Button("Fertig") { settings = false } } } }
 }
 func tile(_ app:Entry,label:Bool = true,iconSize:CGFloat = 58) -> some View {
 Button { launch(app) } label: { VStack(spacing:5) {
 ZStack {
 RoundedRectangle(cornerRadius:iconSize * 0.19).fill(iconColors(app).last ?? .gray)
 Image(systemName:app.icon).symbolRenderingMode(.monochrome).font(.system(size:iconSize * 0.48,weight:.medium)).foregroundStyle(app.name == "Notizen" || app.name == "Kalender" ? Color.black.opacity(0.8) : Color.white)
 }.frame(width:iconSize,height:iconSize)
 if label && !hideNames { Text(app.name).font(.system(size:11)).lineLimit(1); if app.url.isEmpty && systemShortcuts[app.name] == nil { Text("Einrichten").font(.system(size:8)).foregroundStyle(.secondary) } }
 }.padding(.vertical,5).frame(maxWidth:.infinity) }.buttonStyle(SpringTileStyle(enabled:playfulEffects && !reduceMotion)).contextMenu { Button(favoriteNames.contains(app.name) ? "Favorit entfernen" : "Zu Favoriten") { toggleFavorite(app) }; Button("Dock umschalten") { toggleDock(app) }; if app.group != "Sobotec" && app.group != "Eigene" { Button("System-App verknüpfen") { shortcutName = systemShortcuts[app.name] ?? "Öffne " + app.name; shortcutApp = app } }; Button("Ausblenden") { hiddenApps = (hiddenNames + [app.name]).joined(separator:";") } }
 }
 func iconColors(_ app:Entry) -> [Color] {
 switch app.name {
 case "Telefon","Nachrichten","FaceTime": return [Color(red:0.38,green:0.88,blue:0.30),Color(red:0.02,green:0.63,blue:0.32)]
 case "Safari","Mail","Apple App Store","Dateien","Wetter": return [.cyan,.blue]
 case "Musik","Kalender": return app.name == "Kalender" ? [.white,Color(red:0.88,green:0.90,blue:0.94)] : [.pink,.red]
 case "Notizen": return [.white,.yellow]
 case "Kamera","Einstellungen","Uhr","Wallet","Apple TV": return [.gray,.black]
 case "Fotos": return [.orange,.pink,.purple]
 case "Karten","Navigator": return [.mint,.blue]
 case "Rechner","Bücher": return [.yellow,.orange]
 default: return [palette[app.color],palette[app.color].opacity(0.55)]
 }
 }
 func launch(_ app:Entry) { if let name = systemShortcuts[app.name] { var parts = URLComponents(); parts.scheme = "shortcuts"; parts.host = "run-shortcut"; parts.queryItems = [URLQueryItem(name:"name",value:name)]; if let url = parts.url { openURL(url) { ok in if !ok { message = "Kurzbefehle konnte nicht geöffnet werden." } }; return } }; if app.name == "Einstellungen" || app.url.isEmpty { shortcutName = "Öffne " + app.name; shortcutApp = app; return }; guard let url = URL(string:app.url) else { message = "Ungültiger App-Link."; return }; if app.group == "Sobotec" { webPage = url; return }; openURL(url) { ok in if !ok { message = "Dieser App-Link wird auf dem Gerät nicht unterstützt." } } }
}

struct LauncherBrowser: View {
 let url: URL
 let onHome: () -> Void
 var body: some View {
 VStack(spacing:0) {
 HStack { Button(action:onHome) { Label("Launcher",systemImage:"house.fill").font(.headline) }; Spacer(); Text(url.host ?? "").font(.caption).lineLimit(1); Spacer(); Button(action:onHome) { Image(systemName:"xmark.circle.fill").font(.title2) } }.padding(14).background(.ultraThinMaterial)
 EmbeddedWeb(url:url)
 }.preferredColorScheme(.dark)
 }
}
struct EmbeddedWeb: UIViewRepresentable {
 let url: URL
 func makeUIView(context:Context) -> WKWebView { let view = WKWebView(); view.allowsBackForwardNavigationGestures = true; view.load(URLRequest(url:url)); return view }
 func updateUIView(_ uiView:WKWebView,context:Context) {}
}

struct SpringTileStyle: ButtonStyle {
 let enabled: Bool
 func makeBody(configuration: Configuration) -> some View {
 configuration.label.scaleEffect(configuration.isPressed && enabled ? 0.96 : 1)
 
 .opacity(configuration.isPressed ? 0.85 : 1)
 .animation(enabled ? .spring(response:0.32,dampingFraction:0.85) : nil,value:configuration.isPressed)
 }
}

struct StoreGlass: ViewModifier {
 let radius: CGFloat
 func body(content: Content) -> some View {
 content.background(LinearGradient(colors:[Color(red:0.15,green:0.23,blue:0.34),Color(red:0.09,green:0.15,blue:0.24)],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:radius))
 .overlay(RoundedRectangle(cornerRadius:radius).strokeBorder(.white.opacity(0.19),lineWidth:1))
 .shadow(color:.black.opacity(0.28),radius:0,x:0,y:3)
 .shadow(color:.black.opacity(0.24),radius:8,x:0,y:5)
 }
}
