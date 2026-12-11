import UIKit
import WebKit
import UniformTypeIdentifiers
@main
class AppDelegate: UIResponder, UIApplicationDelegate {
 var window: UIWindow?
 func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
  let w=UIWindow(frame:UIScreen.main.bounds); w.rootViewController=FinanceController(); w.makeKeyAndVisible(); window=w; return true
 }
}
final class FinanceController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
 private let home=URL(string:"https://sobotec-finance-pro-production.up.railway.app")!
 private lazy var web: WKWebView = {
  let config=WKWebViewConfiguration(); config.websiteDataStore = .default()
  let w=WKWebView(frame:.zero,configuration:config); w.navigationDelegate=self; w.uiDelegate=self; w.allowsBackForwardNavigationGestures=true; return w
 }()
 override func viewDidLoad(){
  super.viewDidLoad(); view.backgroundColor=UIColor(red:0.043,green:0.051,blue:0.071,alpha:1)
  web.translatesAutoresizingMaskIntoConstraints=false; view.addSubview(web)
  NSLayoutConstraint.activate([web.topAnchor.constraint(equalTo:view.safeAreaLayoutGuide.topAnchor),web.bottomAnchor.constraint(equalTo:view.safeAreaLayoutGuide.bottomAnchor),web.leadingAnchor.constraint(equalTo:view.leadingAnchor),web.trailingAnchor.constraint(equalTo:view.trailingAnchor)])
  web.load(URLRequest(url:home))
 }
 func webView(_ webView:WKWebView, decidePolicyFor action:WKNavigationAction,decisionHandler:@escaping(WKNavigationActionPolicy)->Void){
  if action.shouldPerformDownload {decisionHandler(.download);return}
  guard let url=action.request.url else{decisionHandler(.cancel);return}
  if ["https","blob","about"].contains(url.scheme ?? "") {decisionHandler(.allow)}
  else{decisionHandler(.cancel);if ["mailto","tel"].contains(url.scheme ?? ""){UIApplication.shared.open(url)}}
 }
 func webView(_ webView:WKWebView, decidePolicyFor response:WKNavigationResponse,decisionHandler:@escaping(WKNavigationResponsePolicy)->Void){
  let attachment=(response.response as? HTTPURLResponse)?.value(forHTTPHeaderField:"Content-Disposition")?.lowercased().contains("attachment") ?? false
  decisionHandler(attachment || !response.canShowMIMEType ? .download : .allow)
 }
 func webView(_ webView:WKWebView,navigationAction:WKNavigationAction,didBecome download:WKDownload){download.delegate=self}
 func webView(_ webView:WKWebView,navigationResponse:WKNavigationResponse,didBecome download:WKDownload){download.delegate=self}
 private var downloads:[ObjectIdentifier:URL]=[:]
 func download(_ download:WKDownload,decideDestinationUsing response:URLResponse,suggestedFilename:String,completionHandler:@escaping(URL?)->Void){
  let folder=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString,isDirectory:true)
  do{try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)}catch{completionHandler(nil);return}
  let name=(suggestedFilename as NSString).lastPathComponent
  let url=folder.appendingPathComponent(name.isEmpty || name=="." || name==".." ? "Dokument":name);downloads[ObjectIdentifier(download)]=url;completionHandler(url)
 }
 func downloadDidFinish(_ download:WKDownload){
  guard let url=downloads.removeValue(forKey:ObjectIdentifier(download)) else{return}
  let vc=UIActivityViewController(activityItems:[url],applicationActivities:nil)
  vc.popoverPresentationController?.sourceView=view;vc.popoverPresentationController?.sourceRect=CGRect(x:view.bounds.midX,y:view.bounds.midY,width:1,height:1)
  vc.completionWithItemsHandler={_,_,_,_ in try? FileManager.default.removeItem(at:url.deletingLastPathComponent())}
  present(vc,animated:true)
 }
 func download(_ download:WKDownload,didFailWithError error:Error,resumeData:Data?){if let url=downloads.removeValue(forKey:ObjectIdentifier(download)){try? FileManager.default.removeItem(at:url.deletingLastPathComponent())};showError("Download fehlgeschlagen",message:error.localizedDescription)}
 func webView(_ webView:WKWebView,createWebViewWith configuration:WKWebViewConfiguration,for action:WKNavigationAction,windowFeatures:WKWindowFeatures)->WKWebView?{
  if action.targetFrame==nil,let url=action.request.url {if url.host==home.host {webView.load(action.request)}else if url.scheme=="https"{UIApplication.shared.open(url)}};return nil
 }
 private func showError(_ title:String,message:String){let a=UIAlertController(title:title,message:message,preferredStyle:.alert);a.addAction(UIAlertAction(title:"OK",style:.default));present(a,animated:true)}
 func webView(_ webView:WKWebView,didFailProvisionalNavigation navigation:WKNavigation!,withError error:Error){if (error as NSError).code == NSURLErrorCancelled{return};let a=UIAlertController(title:"Verbindung fehlgeschlagen",message:"Finance PRO benötigt eine Internetverbindung.",preferredStyle:.alert);a.addAction(UIAlertAction(title:"Erneut versuchen",style:.default){[weak self] _ in guard let self=self else{return};self.web.load(URLRequest(url:self.home))});a.addAction(UIAlertAction(title:"Abbrechen",style:.cancel));present(a,animated:true)}
 func webView(_ webView:WKWebView,runJavaScriptAlertPanelWithMessage message:String,initiatedByFrame frame:WKFrameInfo,completionHandler:@escaping()->Void){let a=UIAlertController(title:"Finance PRO",message:message,preferredStyle:.alert);a.addAction(UIAlertAction(title:"OK",style:.default){_ in completionHandler()});present(a,animated:true)}
 func webView(_ webView:WKWebView,runJavaScriptConfirmPanelWithMessage message:String,initiatedByFrame frame:WKFrameInfo,completionHandler:@escaping(Bool)->Void){let a=UIAlertController(title:"Finance PRO",message:message,preferredStyle:.alert);a.addAction(UIAlertAction(title:"Abbrechen",style:.cancel){_ in completionHandler(false)});a.addAction(UIAlertAction(title:"OK",style:.default){_ in completionHandler(true)});present(a,animated:true)}
}
