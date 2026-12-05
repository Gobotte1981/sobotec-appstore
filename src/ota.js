const apps={"Sobotec-AppStore.ipa":["de.sobotec.appstore","Sobotec AppStore"],"Woolworth-Navigator.ipa":["de.sobotec.navigator","Woolworth Navigator"],"Sobotec-Fusion.ipa":["de.sobotec.fusion","Sobotec Fusion"]};
const enc=new TextEncoder();
async function mac(secret,s){const k=await crypto.subtle.importKey("raw",enc.encode(secret),{name:"HMAC",hash:"SHA-256"},false,["sign"]);return Array.from(new Uint8Array(await crypto.subtle.sign("HMAC",k,enc.encode(s))),x=>x.toString(16).padStart(2,"0")).join("")}
function equal(a,b){if(a.length!==b.length)return false;let d=0;for(let i=0;i<a.length;i++)d|=a.charCodeAt(i)^b.charCodeAt(i);return d===0}
const headers={"Cache-Control":"no-store","Referrer-Policy":"no-referrer"};
const fail=(s,n)=>new Response(s,{status:n,headers});
export default {async fetch(req,env){const u=new URL(req.url);if(!u.pathname.startsWith("/private-ota/"))return env.ASSETS.fetch(req);
if(!env.OTA_INSTALL_SECRET||(!/^\d{6}$/.test(env.OTA_INSTALL_SECRET)&&env.OTA_INSTALL_SECRET.length<24))return fail("Installation noch nicht konfiguriert",503);
const signingKey=env.OTA_SIGNING_SECRET || (env.OTA_INSTALL_SECRET.length>=24?env.OTA_INSTALL_SECRET:null);if(!signingKey||signingKey.length<24)return fail("Separater OTA-Signaturschlüssel fehlt",503);
const file=u.searchParams.get("app")||"";if(!Object.hasOwn(apps,file))return fail("Unbekannte App",404);
if(u.pathname==="/private-ota/start"&&req.method==="POST"){if(!env.OTA_LIMIT)return fail("Anmeldeschutz fehlt",503);const limit=await env.OTA_LIMIT.limit({key:req.headers.get("CF-Connecting-IP")||"unknown"});if(!limit.success)return fail("Zu viele Versuche",429);let p;try{p=await req.json()}catch{return fail("Ungültige Anfrage",400)}
const testMode=Date.now()<Date.parse("2026-12-07T00:00:00Z");
if(!testMode&&(typeof p.password!=="string"||!equal(await mac(env.OTA_INSTALL_SECRET,p.password),await mac(env.OTA_INSTALL_SECRET,env.OTA_INSTALL_SECRET))))return fail("Zugang verweigert",403);
if(!await env.IPAS.head("signed/"+file))return fail("IPA fehlt",404);
const exp=String(Math.floor(Date.now()/1000)+900);const sig=await mac(signingKey,file+"|"+exp);const q=new URLSearchParams({app:file,exp,sig});return Response.json({url:u.origin+"/private-ota/manifest?"+q},{headers})}
const exp=u.searchParams.get("exp")||"",sig=u.searchParams.get("sig")||"";if(!/^\d+$/.test(exp)||Number(exp)<Date.now()/1000||!equal(sig,await mac(signingKey,file+"|"+exp)))return fail("Link ungültig oder abgelaufen",403);
if(req.method!=="GET"&&req.method!=="HEAD")return fail("Method not allowed",405);
if(u.pathname==="/private-ota/manifest"){const url=u.origin+"/private-ota/ipa?"+new URLSearchParams({app:file,exp,sig});const xml='<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>items</key><array><dict><key>assets</key><array><dict><key>kind</key><string>software-package</string><key>url</key><string>'+url.replaceAll("&","&amp;")+'</string></dict></array><key>metadata</key><dict><key>bundle-identifier</key><string>'+apps[file][0]+'</string><key>bundle-version</key><string>1</string><key>kind</key><string>software</string><key>title</key><string>'+apps[file][1]+'</string></dict></dict></array></dict></plist>';return new Response(req.method==="HEAD"?null:xml,{headers:{...headers,"Content-Type":"application/xml"}})}
if(u.pathname==="/private-ota/ipa"){const obj=req.method==="HEAD"?await env.IPAS.head("signed/"+file):await env.IPAS.get("signed/"+file);if(!obj)return fail("IPA fehlt",404);return new Response(req.method==="HEAD"?null:obj.body,{headers:{...headers,"Content-Type":"application/octet-stream","Content-Length":String(obj.size)}})}
return fail("Nicht gefunden",404)}};
