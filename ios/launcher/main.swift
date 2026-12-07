import SwiftUI
import UIKit
@main struct Launcher: App {
 var body: some Scene { WindowGroup { Home() } }
}
struct Entry: Identifiable {
 var id: String { name }
 let name: String
 let icon: String
 let url: String
}
struct Home: View {
 @State private var search = ""
 @AppStorage("accent") private var accent = 0
 @AppStorage("large") private var large = false
 @AppStorage("favorites") private var favorites = ""
 @State private var settings = false
 @Environment(\.openURL) private var openURL
 let apps = [
 Entry(name:"Handwerker",icon:"hammer.fill",url:"https://sobotec-fusion-test.sobotec-allround.workers.dev"),
 Entry(name:"Navigator",icon:"location.fill",url:"https://shiny-block-f089.sobotec-allround.workers.dev"),
 Entry(name:"AppStore",icon:"bag.fill",url:"https://sobotec-appstore.sobotec-allround.workers.dev"),
 Entry(name:"Karten",icon:"map.fill",url:"https://maps.apple.com/"),
 Entry(name:"Telefon",icon:"phone.fill",url:"tel:"),
 Entry(name:"Mail",icon:"envelope.fill",url:"mailto:")]
 var tint: Color { [Color.cyan,.purple,.red,.green][max(0,min(accent,3))] }
 var body: some View {
 ZStack {
 LinearGradient(colors:[.black,tint.opacity(0.35),.black],startPoint:.topLeading,endPoint:.bottomTrailing).ignoresSafeArea()
 VStack(spacing:20) {
 HStack { Text("SOBOTEC").font(.title2.bold()); Spacer(); Button { settings = true } label: { Image(systemName:"gearshape.fill").font(.title2) } }
 VStack(alignment:.leading) {
 Text(Date(),style:.time).font(.system(size:64,weight:.light,design:.rounded))
 Text(Date(),style:.date).font(.headline)
 }.frame(maxWidth:.infinity,alignment:.leading).padding().background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:28))
 TextField("Apps suchen",text:$search).padding().background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:20))
 ScrollView {
 LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:large ? 2 : 3),spacing:24) {
 ForEach(apps.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) }.sorted { (favorites.contains($0.name) ? 0 : 1) < (favorites.contains($1.name) ? 0 : 1) }) { app in
 Button { launch(app) } label: { VStack { Image(systemName:app.icon).font(.system(size:large ? 40 : 30)).frame(width:large ? 88 : 66,height:large ? 88 : 66).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:22)).overlay(RoundedRectangle(cornerRadius:22).stroke(tint.opacity(0.7))); Text(app.name).font(.caption) } }.contextMenu { Button("Favorit umschalten") { if favorites.contains(app.name) { favorites = favorites.replacingOccurrences(of:app.name+";",with:"") } else { favorites += app.name+";" } } }
 }
 }
 }
 HStack { ForEach(Array(apps.prefix(3))) { app in Button { launch(app) } label: { Image(systemName:app.icon).font(.title2).frame(maxWidth:.infinity) } } }.padding(24).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:30))
 }.padding(24)
 }.foregroundStyle(.white).preferredColorScheme(.dark).sheet(isPresented:$settings) { NavigationStack { Form { Picker("Akzentfarbe",selection:$accent) { Text("Cyan").tag(0); Text("Violett").tag(1); Text("Rot").tag(2); Text("Grün").tag(3) }; Toggle("Große Symbole",isOn:$large) }.navigationTitle("Launcher").toolbar { Button("Fertig") { settings = false } } } }
 }
 func launch(_ app:Entry) { if let url = URL(string:app.url) { openURL(url) } }
}
