import UIKit
import UniformTypeIdentifiers
import Security
class Controller: UIViewController, UIDocumentPickerDelegate {
 let status = UILabel()
 var kind = 0
 var cert: Data?
 override func viewDidLoad() {
 super.viewDidLoad()
 view.backgroundColor = .systemBackground
 let stack = UIStackView()
 stack.axis = .vertical; stack.spacing = 20; stack.translatesAutoresizingMaskIntoConstraints = false
 view.addSubview(stack)
 NSLayoutConstraint.activate([stack.leadingAnchor.constraint(equalTo:view.safeAreaLayoutGuide.leadingAnchor,constant:24),stack.trailingAnchor.constraint(equalTo:view.safeAreaLayoutGuide.trailingAnchor,constant:-24),stack.topAnchor.constraint(equalTo:view.safeAreaLayoutGuide.topAnchor,constant:30)])
 let title = UILabel(); title.text = "Sobotec Signer Test 0.1"; title.font = .boldSystemFont(ofSize:26); title.numberOfLines = 0; stack.addArrangedSubview(title)
 for (i,name) in ["IPA auswählen","P12 importieren","Provisioning-Profil auswählen"].enumerated() {
 let b = UIButton(type:.system); b.setTitle(name,for:.normal); b.tag=i; b.addTarget(self,action:#selector(pick(_:)),for:.touchUpInside); stack.addArrangedSubview(b)
 }
 status.numberOfLines=0; status.text="Lokaler Importtest. Signierungsengine noch nicht integriert."; stack.addArrangedSubview(status)
 }
 @objc func pick(_ b:UIButton) { kind=b.tag; let p=UIDocumentPickerViewController(forOpeningContentTypes:[.data],asCopy:true); p.delegate=self; present(p,animated:true) }
 func documentPicker(_ controller:UIDocumentPickerViewController,didPickDocumentsAt urls:[URL]) {
 guard let url=urls.first else{return}
 do {
 if kind == 0 { let h=try FileHandle(forReadingFrom:url); defer{try? h.close()}; let bytes=try h.read(upToCount:4); guard url.pathExtension.lowercased()=="ipa",bytes==Data([80,75,3,4]) else {status.text="Keine gültige IPA-Datei";return}; status.text="IPA erkannt: "+url.lastPathComponent }
 else if kind == 1 { cert=try Data(contentsOf:url); let a=UIAlertController(title:"P12-Passwort",message:"Nur lokale Prüfung",preferredStyle:.alert); a.addTextField{$0.isSecureTextEntry=true}; a.addAction(UIAlertAction(title:"Prüfen",style:.default){[weak self,weak a] _ in guard let self=self,let data=self.cert else{return}; var items:CFArray?; let result=SecPKCS12Import(data as CFData,[kSecImportExportPassphrase as String:a?.textFields?.first?.text ?? ""] as CFDictionary,&items); self.status.text=result==errSecSuccess ? "P12 erfolgreich geöffnet" : "P12-Fehler: "+String(result);self.cert=nil });a.addAction(UIAlertAction(title:"Abbrechen",style:.cancel){[weak self] _ in self?.cert=nil});present(a,animated:true) }
 else { status.text=url.pathExtension.lowercased()=="mobileprovision" ? "Profil ausgewählt: "+url.lastPathComponent+" (noch nicht validiert)" : "Bitte mobileprovision auswählen" }
 }catch{status.text=error.localizedDescription}
 }
}
@main class App: UIResponder, UIApplicationDelegate {
 var window:UIWindow?
 func application(_ application:UIApplication,didFinishLaunchingWithOptions options:[UIApplication.LaunchOptionsKey:Any]?)->Bool {let w=UIWindow(frame:UIScreen.main.bounds);w.rootViewController=Controller();w.makeKeyAndVisible();window=w;return true}
}
