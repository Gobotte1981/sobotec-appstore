import SwiftUI
import UIKit
import WebKit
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
 @State private var webPage: URL? = nil
 @State private var animateBackground = false
 @AppStorage("playfulEffects") private var playfulEffects = true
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
 @State private var message = ""
 @State private var newName = ""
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
 Entry(name:"Apple App Store",icon:"a.circle.fill",url:"https://apps.apple.com/",group:"Internet",color:0)]
 var all: [Entry] { apps + ((try? JSONDecoder().decode([Entry].self,from:customData)) ?? []) }
 let palette: [Color] = [.cyan,.purple,.pink,.green,.gray,.orange]
 var tint: Color { palette[max(0,min(accent,5))] }
 var filtered: [Entry] {
 let items = all.filter { !hiddenNames.contains($0.name) && (search.isEmpty || $0.name.localizedCaseInsensitiveContains(search)) && (folder.isEmpty || (folder == "Favoriten" ? favoriteNames.contains($0.name) : $0.group == folder)) }
 return sortApps || drawer ? items.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending } : items
 }
 var body: some View {
 GeometryReader { geo in
 ZStack {
 LinearGradient(colors:[.black,tint.opacity(0.55),.indigo.opacity(0.65),.black],startPoint:.topLeading,endPoint:.bottomTrailing).ignoresSafeArea()
 Circle().fill(tint.opacity(0.45)).frame(width:360).blur(radius:85).offset(x:animateBackground ? 170 : 70,y:animateBackground ? -150 : -240)
 Circle().fill(Color.purple.opacity(0.35)).frame(width:320).blur(radius:85).offset(x:animateBackground ? -70 : -180,y:animateBackground ? 160 : 280)
 VStack(spacing:geo.size.width > 650 ? 22 : 14) {
 HStack { Text("SOBOTEC • HYPER GLASS").font(.caption.weight(.semibold)); Spacer(); Button { control = true } label: { Image(systemName:"switch.2").font(.title2) }; Button { settings = true } label: { Image(systemName:"slider.horizontal.3").font(.title2) } }
 if showClock && !drawer && search.isEmpty {
 VStack(alignment:.leading,spacing:4) {
 TimelineView(.periodic(from:Date(),by:30)) { context in Text(context.date,style:.time).font(.system(size:65,weight:.light,design:.rounded)) }
 Text(Date(),style:.date).font(.headline)
 }.frame(maxWidth:.infinity,alignment:.leading).padding(18).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:30)).overlay(RoundedRectangle(cornerRadius:30).strokeBorder(LinearGradient(colors:[.white.opacity(0.65),.clear,tint.opacity(0.6)],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:1.2))
 }
 if !drawer && search.isEmpty && folder.isEmpty {
 ScrollView(.horizontal,showsIndicators:false) {
 HStack(spacing:12) {
 ForEach(Array(apps.prefix(3))) { app in
 Button { launch(app) } label: {
 VStack(alignment:.leading,spacing:10) {
 HStack { Image(systemName:app.icon).font(.system(size:iconSize * 0.48,weight:.medium)); Spacer(); Image(systemName:"arrow.up.right").font(.caption.bold()) }
 Spacer(minLength:0)
 Text(app.name).font(.headline)
 Text("Direkt starten").font(.caption2).opacity(0.8)
 }.padding(15).frame(width:geo.size.width > 650 ? 210 : 146,height:110).background(LinearGradient(colors:iconColors(app).map{$0.opacity(0.55)},startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:25)).overlay(RoundedRectangle(cornerRadius:25).strokeBorder(.white.opacity(0.35),lineWidth:1))
 }.buttonStyle(SpringTileStyle(enabled:playfulEffects && !reduceMotion))
 }
 }
 }.padding(.vertical,3)
 }
 HStack { Image(systemName:"magnifyingglass"); TextField("Apps suchen",text:$search); Button { drawer.toggle(); folder = "" } label: { Image(systemName:"square.grid.3x3.fill") } }.padding(12).background(.ultraThinMaterial,in:Capsule())
 ScrollView(.horizontal,showsIndicators:false) { HStack { ForEach(["","Favoriten","Sobotec","Kommunikation","System","Medien","Internet","Reisen","Eigene"],id:\.self) { g in Button(g.isEmpty ? "Alle" : g) { folder = g }.font(.caption.bold()).padding(9).background(folder == g ? tint.opacity(0.5) : Color.white.opacity(0.12),in:Capsule()) } } }
 ScrollView {
 LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:8),count:geo.size.width > 1000 ? 9 : geo.size.width > 650 ? 7 : (large ? 3 : max(3,min(columns,5)))),spacing:20) {
 ForEach(filtered) { app in tile(app) }
 }.padding(.vertical,8)
 }
 HStack(spacing: max(8,min(28,geo.size.width * 0.035))) { ForEach(dockApps) { app in tile(app, label:false, iconSize:max(36,min(76,(geo.size.width - 80) / CGFloat(max(4,dockApps.count)) * 0.68))) } }.padding(.horizontal,max(12,min(32,geo.size.width * 0.035))).padding(.vertical,max(8,min(16,geo.size.height * 0.018))).frame(maxWidth:min(geo.size.width * 0.94,620)).frame(maxWidth:.infinity).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:30)).overlay(RoundedRectangle(cornerRadius:30).strokeBorder(LinearGradient(colors:[.white.opacity(0.65),.clear,tint.opacity(0.7)],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:1.2))
 }.padding(.horizontal,geo.size.width > 650 ? 42 : 16).padding(.vertical,geo.size.width > 650 ? 24 : 8)
 .simultaneousGesture(DragGesture(minimumDistance:45).onEnded { v in if abs(v.translation.width) > abs(v.translation.height) { return }; if v.startLocation.y > geo.size.height * 0.75 && v.translation.height < -65 { drawer = true; folder = "" }; if v.startLocation.y < 85 && v.translation.height > 65 { control = true } })
 }.foregroundStyle(.white)
 }.onAppear { if !reduceMotion && playfulEffects { withAnimation(.easeInOut(duration:8).repeatForever(autoreverses:true)) { animateBackground = true } } }.animation(reduceMotion ? nil : .easeInOut(duration:0.22),value:drawer).animation(reduceMotion ? nil : .easeInOut(duration:0.22),value:folder).fullScreenCover(isPresented:Binding(get:{webPage != nil},set:{if !$0 {webPage = nil}})) { if let url = webPage { LauncherBrowser(url:url,onHome:{webPage = nil}) } }.preferredColorScheme(.dark).alert("App öffnen",isPresented:Binding(get:{ !message.isEmpty },set:{ if !$0 { message = "" } })) { Button("OK") { message = "" } } message: { Text(message) }
 .sheet(isPresented:$control) { NavigationStack { Form {
 Section("Kontrollzentrum") { Slider(value:$brightness,in:0...1).onChange(of:brightness) { value in UIScreen.main.brightness = CGFloat(value) }; Toggle("Uhr-Widget",isOn:$showClock); Toggle("App-Namen ausblenden",isOn:$hideNames); Button("iOS App-Einstellungen öffnen") { if let url = URL(string:UIApplication.openSettingsURLString) { openURL(url) } } }
 }.navigationTitle("Kontrollzentrum").toolbar { Button("Fertig") { control = false } } }.presentationDetents([.medium,.large]) }
 .sheet(isPresented:$settings) { NavigationStack { Form {
 Section("Design") { Picker("Akzentfarbe",selection:$accent) { Text("Cyan").tag(0); Text("Violett").tag(1); Text("Pink").tag(2); Text("Grün").tag(3); Text("Grau").tag(4); Text("Orange").tag(5) }; Toggle("Große Symbole",isOn:$large); Toggle("Spielerische Effekte",isOn:$playfulEffects); Picker("Raster",selection:$columns) { Text("3 Spalten").tag(3); Text("4 Spalten").tag(4); Text("5 Spalten").tag(5) }; Toggle("App-Namen ausblenden",isOn:$hideNames); Toggle("Uhr-Widget",isOn:$showClock); Toggle("Alphabetisch sortieren",isOn:$sortApps) }
 Section("Ausgeblendete Apps") { ForEach(hiddenNames,id:\.self) { name in Button("Einblenden: " + name) { hiddenApps = hiddenNames.filter { $0 != name }.joined(separator:";") } } }
 Section("App hinzufügen") { TextField("App-Name",text:$newName); TextField("URL oder App-Link",text:$newURL).textInputAutocapitalization(.never).autocorrectionDisabled(); Button("Speichern") { if !newName.isEmpty, let u = URL(string:newURL), u.scheme != nil, !all.contains(where:{$0.name == newName}) { var list = (try? JSONDecoder().decode([Entry].self,from:customData)) ?? []; list.append(Entry(name:newName,icon:"app.fill",url:newURL,group:"Eigene",color:1)); customData = (try? JSONEncoder().encode(list)) ?? Data(); newName = ""; newURL = "" } } }
 Section { Text("iOS erlaubt keine automatische Liste installierter Apps. Symbole ohne unterstützten Link sind Platzhalter.") }
 }.navigationTitle("Launcher").toolbar { Button("Fertig") { settings = false } } } }
 }
 func tile(_ app:Entry,label:Bool = true,iconSize:CGFloat = 58) -> some View {
 Button { launch(app) } label: { VStack(spacing:5) {
 ZStack {
 RoundedRectangle(cornerRadius:15).fill(LinearGradient(colors:iconColors(app),startPoint:.topLeading,endPoint:.bottomTrailing))
 Image(systemName:app.icon).symbolRenderingMode(.monochrome).font(.system(size:28,weight:.medium)).foregroundStyle(app.name == "Notizen" || app.name == "Kalender" ? Color.black.opacity(0.8) : Color.white)
 }.frame(width:iconSize,height:iconSize).overlay(RoundedRectangle(cornerRadius:15).strokeBorder(.white.opacity(0.16),lineWidth:0.5)).shadow(color:.black.opacity(0.22),radius:3,y:2)
 if label && !hideNames { Text(app.name).font(.system(size:11)).lineLimit(1); if app.url.isEmpty { Text("iOS").font(.system(size:8)).foregroundStyle(.secondary) } }
 }.frame(maxWidth:.infinity) }.buttonStyle(SpringTileStyle(enabled:playfulEffects && !reduceMotion)).contextMenu { Button(favoriteNames.contains(app.name) ? "Favorit entfernen" : "Zu Favoriten") { toggleFavorite(app) }; Button("Dock umschalten") { toggleDock(app) }; Button("Ausblenden") { hiddenApps = (hiddenNames + [app.name]).joined(separator:";") } }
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
 func launch(_ app:Entry) { if app.name == "Einstellungen" { settings = true; return }; guard !app.url.isEmpty, let url = URL(string:app.url) else { message = "Diese System-App kann iOS nicht direkt aus dem Launcher öffnen."; return }; if app.group == "Sobotec" { webPage = url; return }; openURL(url) { ok in if !ok { message = "Dieser App-Link wird auf dem Gerät nicht unterstützt." } } }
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
 configuration.label.scaleEffect(configuration.isPressed && enabled ? 0.88 : 1)
 .rotationEffect(.degrees(configuration.isPressed && enabled ? -3 : 0))
 .opacity(configuration.isPressed ? 0.85 : 1)
 .animation(enabled ? .spring(response:0.32,dampingFraction:0.48) : nil,value:configuration.isPressed)
 }
}
