import SwiftUI
import UIKit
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
 @State private var drawer = false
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
 var filtered: [Entry] { all.filter { (search.isEmpty || $0.name.localizedCaseInsensitiveContains(search)) && (folder.isEmpty || $0.group == folder) } }
 var body: some View {
 GeometryReader { geo in
 ZStack {
 LinearGradient(colors:[.black,tint.opacity(0.55),.indigo.opacity(0.65),.black],startPoint:.topLeading,endPoint:.bottomTrailing).ignoresSafeArea()
 Circle().fill(tint.opacity(0.45)).frame(width:300).blur(radius:65).offset(x:130,y:-200)
 Circle().fill(Color.purple.opacity(0.35)).frame(width:260).blur(radius:75).offset(x:-130,y:220)
 VStack(spacing:14) {
 HStack { Text("SOBOTEC • HYPER GLASS").font(.caption.weight(.semibold)); Spacer(); Button { settings = true } label: { Image(systemName:"slider.horizontal.3").font(.title2) } }
 if !drawer && search.isEmpty {
 VStack(alignment:.leading,spacing:4) {
 TimelineView(.periodic(from:Date(),by:30)) { context in Text(context.date,style:.time).font(.system(size:65,weight:.light,design:.rounded)) }
 Text(Date(),style:.date).font(.headline)
 }.frame(maxWidth:.infinity,alignment:.leading).padding(18).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:30)).overlay(RoundedRectangle(cornerRadius:30).strokeBorder(LinearGradient(colors:[.white.opacity(0.65),.clear,tint.opacity(0.6)],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:1.2))
 }
 HStack { Image(systemName:"magnifyingglass"); TextField("Apps suchen",text:$search); Button { drawer.toggle(); folder = "" } label: { Image(systemName:"square.grid.3x3.fill") } }.padding(12).background(.ultraThinMaterial,in:Capsule())
 ScrollView(.horizontal,showsIndicators:false) { HStack { ForEach(["","Sobotec","Kommunikation","System","Medien","Internet","Reisen","Eigene"],id:\.self) { g in Button(g.isEmpty ? "Alle" : g) { folder = g }.font(.caption.bold()).padding(9).background(folder == g ? tint.opacity(0.5) : Color.white.opacity(0.12),in:Capsule()) } } }
 ScrollView {
 LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:8),count:geo.size.width > 650 ? 6 : (large ? 3 : 4)),spacing:20) {
 ForEach(filtered) { app in tile(app) }
 }.padding(.vertical,8)
 }
 HStack { ForEach([apps[5],apps[6],apps[3],apps[7]]) { app in tile(app, label:false) } }.padding(12).frame(maxWidth:.infinity).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:30)).overlay(RoundedRectangle(cornerRadius:30).strokeBorder(LinearGradient(colors:[.white.opacity(0.65),.clear,tint.opacity(0.7)],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:1.2))
 }.padding(.horizontal,16).padding(.vertical,8)
 }.foregroundStyle(.white)
 }.preferredColorScheme(.dark).alert("App öffnen",isPresented:Binding(get:{ !message.isEmpty },set:{ if !$0 { message = "" } })) { Button("OK") { message = "" } } message: { Text(message) }
 .sheet(isPresented:$settings) { NavigationStack { Form {
 Section("Design") { Picker("Akzentfarbe",selection:$accent) { Text("Cyan").tag(0); Text("Violett").tag(1); Text("Pink").tag(2); Text("Grün").tag(3); Text("Grau").tag(4); Text("Orange").tag(5) }; Toggle("Große Symbole",isOn:$large) }
 Section("App hinzufügen") { TextField("App-Name",text:$newName); TextField("URL oder App-Link",text:$newURL).textInputAutocapitalization(.never).autocorrectionDisabled(); Button("Speichern") { if !newName.isEmpty, let u = URL(string:newURL), u.scheme != nil, !all.contains(where:{$0.name == newName}) { var list = (try? JSONDecoder().decode([Entry].self,from:customData)) ?? []; list.append(Entry(name:newName,icon:"app.fill",url:newURL,group:"Eigene",color:1)); customData = (try? JSONEncoder().encode(list)) ?? Data(); newName = ""; newURL = "" } } }
 Section { Text("iOS erlaubt keine automatische Liste installierter Apps. Symbole ohne unterstützten Link sind Platzhalter.") }
 }.navigationTitle("Launcher").toolbar { Button("Fertig") { settings = false } } } }
 }
 func tile(_ app:Entry,label:Bool = true) -> some View {
 Button { launch(app) } label: { VStack(spacing:5) {
 ZStack {
 RoundedRectangle(cornerRadius:19).fill(LinearGradient(colors:iconColors(app).map { $0.opacity(0.82) },startPoint:.topLeading,endPoint:.bottomTrailing))
 RoundedRectangle(cornerRadius:19).fill(.ultraThinMaterial).opacity(0.22)
 RoundedRectangle(cornerRadius:19).strokeBorder(LinearGradient(colors:[.white.opacity(0.95),.white.opacity(0.08),palette[app.color].opacity(0.9)],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:1.5)
 Ellipse().fill(.white.opacity(0.36)).frame(width:40,height:12).blur(radius:5).offset(y:-19)
 RoundedRectangle(cornerRadius:19).fill(LinearGradient(colors:[.white.opacity(0.28),.clear,.black.opacity(0.12)],startPoint:.top,endPoint:.bottom))
 Image(systemName:app.icon).font(.system(size:29,weight:.semibold)).foregroundStyle(app.name == "Notizen" || app.name == "Kalender" ? Color.black.opacity(0.8) : Color.white).shadow(color:.black.opacity(0.15),radius:1,y:1)
 }.frame(width:58,height:58).overlay(RoundedRectangle(cornerRadius:19).strokeBorder(.white.opacity(0.28),lineWidth:1)).shadow(color:palette[app.color].opacity(0.45),radius:9,y:3).shadow(color:.black.opacity(0.6),radius:5,y:7)
 if label { Text(app.name).font(.system(size:11)).lineLimit(1); if app.url.isEmpty { Text("iOS").font(.system(size:8)).foregroundStyle(.secondary) } }
 }.frame(maxWidth:.infinity) }.buttonStyle(.plain)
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
 func launch(_ app:Entry) { if app.name == "Einstellungen" { settings = true; return }; guard !app.url.isEmpty, let url = URL(string:app.url) else { message = "Diese System-App kann iOS nicht direkt aus dem Launcher öffnen."; return }; openURL(url) { ok in if !ok { message = "Dieser App-Link wird auf dem Gerät nicht unterstützt." } } }
}
